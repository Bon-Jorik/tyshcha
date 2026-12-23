import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../engine/formatter.dart';
import '../engine/models.dart';
import '../engine/rules_engine.dart';
import '../storage/game_storage.dart';

typedef WakelockHandler = Future<void> Function(bool enabled);

Future<void> _defaultWakelockHandler(bool enabled) async {
  try {
    await WakelockPlus.toggle(enable: enabled);
  } catch (_) {
    // Platform channel may be unavailable in tests or unsupported platforms.
  }
}

class GameController extends ChangeNotifier {
  GameController({
    required GameStorage storage,
    WakelockHandler? wakelockHandler,
  })  : _storage = storage,
        _wakelockHandler = wakelockHandler ?? _defaultWakelockHandler;

  final GameStorage _storage;
  final WakelockHandler _wakelockHandler;

  bool _initialized = false;
  AppPreferences _preferences = const AppPreferences();
  GameSession? _session;
  GameState? _gameState;
  final List<GameEvent> _redoStack = [];
  String? _selectedPlayerId;
  String? _lastBannerText;
  bool _isGameScreenActive = false;

  bool get isInitialized => _initialized;
  AppPreferences get preferences => _preferences;
  bool get isDarkMode => _preferences.isDarkMode;
  bool get keepScreenOn => _preferences.keepScreenOn;
  bool get hasActiveGame => _session != null && _gameState != null;
  GameSession? get session => _session;
  GameState? get gameState => _gameState;
  bool get canUndo => _session != null && _session!.events.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  String? get lastBannerText => _lastBannerText;

  PlayerState? get selectedPlayer {
    final state = _gameState;
    if (state == null) return null;
    if (_selectedPlayerId != null) {
      final found = state.playerById(_selectedPlayerId!);
      if (found != null) return found;
    }
    return state.currentPlayer;
  }

  Future<void> init() async {
    if (_initialized) return;
    _preferences = await _storage.loadPreferences();
    final saved = await _storage.loadActiveGame();
    if (saved != null) {
      _session = saved;
      _gameState = RulesEngine.replay(
        initialPlayers: saved.initialPlayers,
        rules: saved.rules,
        events: saved.events,
      );
      _selectedPlayerId = _gameState!.currentPlayer.id;
      if (_gameState!.history.isNotEmpty) {
        _lastBannerText = TurnFormatter.formatBanner(_gameState!.history.last);
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> setGameScreenActive(bool active) async {
    _isGameScreenActive = active;
    await _syncWakelock();
  }

  Future<void> _syncWakelock() async {
    await _wakelockHandler(_isGameScreenActive && _preferences.keepScreenOn);
  }

  Future<void> toggleTheme() async {
    _preferences = _preferences.copyWith(isDarkMode: !_preferences.isDarkMode);
    await _storage.savePreferences(_preferences);
    notifyListeners();
  }

  Future<void> toggleKeepScreenOn() async {
    _preferences =
        _preferences.copyWith(keepScreenOn: !_preferences.keepScreenOn);
    await _storage.savePreferences(_preferences);
    await _syncWakelock();
    notifyListeners();
  }

  Future<void> startNewGame({
    required List<PlayerConfig> players,
    required RulesConfig rules,
  }) async {
    final now = DateTime.now();
    final newSession = GameSession(
      id: now.microsecondsSinceEpoch.toString(),
      createdAt: now,
      updatedAt: now,
      initialPlayers: List.unmodifiable(players),
      rules: rules,
      events: const [],
    );

    _session = newSession;
    _redoStack.clear();
    _gameState = RulesEngine.initialState(players: players, rules: rules);
    _selectedPlayerId = _gameState!.currentPlayer.id;
    _lastBannerText = 'Партия началась! Ходит ${_gameState!.currentPlayer.name}.';

    _preferences = _preferences.copyWith(
      lastRoster: List.unmodifiable(players),
      lastRules: rules,
    );

    await _storage.savePreferences(_preferences);
    await _storage.saveActiveGame(newSession);
    notifyListeners();
  }

  Future<void> startRematch({bool rotateStarter = true}) async {
    final current = _session;
    final state = _gameState;
    if (current == null || state == null) return;

    var roster = state.players
        .map((p) => PlayerConfig(id: p.id, name: p.name))
        .toList();
    if (rotateStarter && roster.length > 1) {
      roster = [...roster.sublist(1), roster.first];
    }

    await startNewGame(players: roster, rules: current.rules);
  }

  void selectPlayer(String playerId) {
    final state = _gameState;
    if (state == null || state.playerById(playerId) == null) return;
    _selectedPlayerId = playerId;
    notifyListeners();
  }

  TurnValidationResult previewScore(int inputPoints) {
    final state = _gameState;
    final player = selectedPlayer;
    if (state == null || player == null) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.playerNotFound,
        errorMessage: 'Нет активной партии.',
      );
    }
    return RulesEngine.applyTurnScore(
      state,
      playerId: player.id,
      inputPoints: inputPoints,
    );
  }

  Future<TurnValidationResult> submitScore(int inputPoints) async {
    final state = _gameState;
    final currentSession = _session;
    final player = selectedPlayer;
    if (state == null || currentSession == null || player == null) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.playerNotFound,
        errorMessage: 'Нет активной партии.',
      );
    }

    final result = RulesEngine.applyTurnScore(
      state,
      playerId: player.id,
      inputPoints: inputPoints,
    );

    if (!result.isValid || result.nextState == null || result.outcome == null) {
      return result;
    }

    await _commitEvent(result.outcome!.event, result.nextState!, result.outcome!);
    return result;
  }

  Future<TurnValidationResult> submitSkip() async {
    final state = _gameState;
    final currentSession = _session;
    final player = selectedPlayer;
    if (state == null || currentSession == null || player == null) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.playerNotFound,
        errorMessage: 'Нет активной партии.',
      );
    }

    final result = RulesEngine.applySkip(state, playerId: player.id);
    if (!result.isValid || result.nextState == null || result.outcome == null) {
      return result;
    }

    await _commitEvent(result.outcome!.event, result.nextState!, result.outcome!);
    return result;
  }

  Future<TurnValidationResult> submitManualEdit({
    required String playerId,
    required String newName,
    required int newScore,
    required bool newEntered,
    required bool newBarrelProtected,
  }) async {
    final state = _gameState;
    final currentSession = _session;
    if (state == null || currentSession == null) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.playerNotFound,
        errorMessage: 'Нет активной партии.',
      );
    }

    final event = ManualEditEvent(
      playerId: playerId,
      newName: newName,
      newScore: newScore,
      newEntered: newEntered,
      newBarrelProtected: newBarrelProtected,
      timestamp: DateTime.now(),
    );

    final result = RulesEngine.applyManualEdit(state, event: event);
    if (!result.isValid || result.nextState == null || result.outcome == null) {
      return result;
    }

    await _commitEvent(
      event,
      result.nextState!,
      result.outcome!,
      keepSelectedPlayer: true,
    );
    return result;
  }

  Future<void> _commitEvent(
    GameEvent event,
    GameState nextState,
    TurnOutcome outcome, {
    bool keepSelectedPlayer = false,
  }) async {
    final currentSession = _session!;
    final updatedSession = currentSession.copyWith(
      updatedAt: DateTime.now(),
      events: [...currentSession.events, event],
    );

    _session = updatedSession;
    _gameState = nextState;
    _redoStack.clear();
    if (!keepSelectedPlayer) {
      _selectedPlayerId = nextState.currentPlayer.id;
    }
    _lastBannerText = TurnFormatter.formatBanner(outcome);

    await _storage.saveActiveGame(updatedSession);
    notifyListeners();
  }

  Future<void> undo() async {
    final currentSession = _session;
    if (currentSession == null || currentSession.events.isEmpty) return;

    final removed = currentSession.events.last;
    final remaining =
        currentSession.events.sublist(0, currentSession.events.length - 1);
    final updatedSession = currentSession.copyWith(
      updatedAt: DateTime.now(),
      events: remaining,
    );

    _redoStack.add(removed);
    _session = updatedSession;
    _gameState = RulesEngine.replay(
      initialPlayers: updatedSession.initialPlayers,
      rules: updatedSession.rules,
      events: updatedSession.events,
    );
    _selectedPlayerId = _gameState!.currentPlayer.id;
    _lastBannerText = _gameState!.history.isEmpty
        ? 'Последнее действие отменено.'
        : 'Отменено · ${TurnFormatter.formatHeadline(_gameState!.history.last)}';

    await _storage.saveActiveGame(updatedSession);
    notifyListeners();
  }

  Future<void> redo() async {
    final currentSession = _session;
    if (currentSession == null || _redoStack.isEmpty) return;

    final restored = _redoStack.removeLast();
    final updatedSession = currentSession.copyWith(
      updatedAt: DateTime.now(),
      events: [...currentSession.events, restored],
    );

    _session = updatedSession;
    _gameState = RulesEngine.replay(
      initialPlayers: updatedSession.initialPlayers,
      rules: updatedSession.rules,
      events: updatedSession.events,
    );
    _selectedPlayerId = _gameState!.currentPlayer.id;
    if (_gameState!.history.isNotEmpty) {
      _lastBannerText = TurnFormatter.formatBanner(_gameState!.history.last);
    }

    await _storage.saveActiveGame(updatedSession);
    notifyListeners();
  }
}
