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
  List<GameSession> _sessions = [];
  final Map<String, GameState> _statesById = {};
  String? _currentSessionId;
  final List<GameEvent> _redoStack = [];
  String? _selectedPlayerId;
  String? _lastBannerText;
  bool _isGameScreenActive = false;

  bool get isInitialized => _initialized;
  AppPreferences get preferences => _preferences;
  bool get isDarkMode => _preferences.isDarkMode;
  bool get keepScreenOn => _preferences.keepScreenOn;

  List<GameSession> get allSessions => List.unmodifiable(_sessions);

  List<GameSession> get activeSessions => _sessions
      .where((s) => !(_statesById[s.id]?.isFinished ?? false))
      .toList(growable: false);

  List<GameSession> get archivedSessions => _sessions
      .where((s) => _statesById[s.id]?.isFinished ?? false)
      .toList(growable: false);

  GameSession? get latestActiveSession {
    final active = activeSessions;
    return active.isEmpty ? null : active.first;
  }

  bool get hasAnySessions => _sessions.isNotEmpty;
  bool get hasActiveGame => activeSessions.isNotEmpty;

  GameSession? get session {
    if (_currentSessionId == null) return null;
    for (final s in _sessions) {
      if (s.id == _currentSessionId) return s;
    }
    return null;
  }

  GameState? get gameState =>
      _currentSessionId == null ? null : _statesById[_currentSessionId!];

  GameState? stateForSession(String sessionId) => _statesById[sessionId];

  bool get canUndo => session != null && session!.events.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  String? get lastBannerText => _lastBannerText;

  PlayerState? get selectedPlayer {
    final state = gameState;
    if (state == null) return null;
    if (_selectedPlayerId != null) {
      final found = state.playerById(_selectedPlayerId!);
      if (found != null) return found;
    }
    return state.currentPlayer;
  }

  List<PlayerWinStat> get archiveWinLeaderboard {
    final winsMap = <String, int>{};
    final gamesMap = <String, int>{};
    final displayMap = <String, String>{};

    for (final s in archivedSessions) {
      final st = _statesById[s.id];
      if (st == null || !st.isFinished) continue;

      final seenInThisGame = <String>{};
      for (final p in st.players) {
        final key = p.name.trim().toLowerCase();
        if (key.isEmpty) continue;
        displayMap.putIfAbsent(key, () => p.name.trim());
        if (seenInThisGame.add(key)) {
          gamesMap[key] = (gamesMap[key] ?? 0) + 1;
        }
      }

      final winner = st.winner;
      if (winner != null) {
        final key = winner.name.trim().toLowerCase();
        if (key.isNotEmpty) {
          displayMap[key] = winner.name.trim();
          winsMap[key] = (winsMap[key] ?? 0) + 1;
        }
      }
    }

    final result = <PlayerWinStat>[];
    for (final entry in winsMap.entries) {
      result.add(
        PlayerWinStat(
          displayName: displayMap[entry.key] ?? entry.key,
          wins: entry.value,
          gamesPlayed: gamesMap[entry.key] ?? entry.value,
        ),
      );
    }

    result.sort((a, b) {
      final byWins = b.wins.compareTo(a.wins);
      if (byWins != 0) return byWins;
      final byGames = b.gamesPlayed.compareTo(a.gamesPlayed);
      if (byGames != 0) return byGames;
      return a.displayName.compareTo(b.displayName);
    });
    return List.unmodifiable(result);
  }

  Future<void> init() async {
    if (_initialized) return;
    _preferences = await _storage.loadPreferences();
    final loaded = await _storage.loadSessions();
    _sessions = List<GameSession>.from(loaded)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    _statesById.clear();
    for (final s in _sessions) {
      _statesById[s.id] = RulesEngine.replay(
        initialPlayers: s.initialPlayers,
        rules: s.rules,
        events: s.events,
      );
    }

    final defaultSession =
        latestActiveSession ?? (_sessions.isNotEmpty ? _sessions.first : null);
    if (defaultSession != null) {
      _bindCurrentSession(defaultSession.id);
    }

    _initialized = true;
    notifyListeners();
  }

  void _bindCurrentSession(String sessionId) {
    _currentSessionId = sessionId;
    _redoStack.clear();
    final state = _statesById[sessionId];
    if (state != null) {
      _selectedPlayerId = state.currentPlayer.id;
      _lastBannerText = state.history.isEmpty
          ? 'Партия началась! Ходит ${state.currentPlayer.name}.'
          : TurnFormatter.formatBanner(state.history.last);
    } else {
      _selectedPlayerId = null;
      _lastBannerText = null;
    }
  }

  void openSession(String sessionId) {
    if (!_statesById.containsKey(sessionId)) return;
    _bindCurrentSession(sessionId);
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
    String? title,
    required List<PlayerConfig> players,
    required RulesConfig rules,
  }) async {
    final now = DateTime.now();
    final trimmedTitle = title?.trim() ?? '';
    final resolvedTitle =
        trimmedTitle.isEmpty ? defaultTableTitle(now) : trimmedTitle;

    final newSession = GameSession(
      id: '${now.microsecondsSinceEpoch}_${_sessions.length}',
      title: resolvedTitle,
      createdAt: now,
      updatedAt: now,
      initialPlayers: List.unmodifiable(players),
      rules: rules,
      events: const [],
    );

    final initial = RulesEngine.initialState(players: players, rules: rules);
    _sessions.insert(0, newSession);
    _statesById[newSession.id] = initial;
    _bindCurrentSession(newSession.id);

    _preferences = _preferences.copyWith(
      lastRoster: List.unmodifiable(players),
      lastRules: rules,
    );

    await _storage.savePreferences(_preferences);
    await _storage.saveSessions(_sessions);
    notifyListeners();
  }

  Future<void> startRematch({
    String? fromSessionId,
    String? newTitle,
    bool rotateStarter = true,
  }) async {
    final targetId = fromSessionId ?? _currentSessionId;
    if (targetId == null) return;

    GameSession? source;
    for (final s in _sessions) {
      if (s.id == targetId) {
        source = s;
        break;
      }
    }
    final state = _statesById[targetId];
    if (source == null || state == null) return;

    var roster = state.players
        .map((p) => PlayerConfig(id: p.id, name: p.name))
        .toList();
    if (rotateStarter && roster.length > 1) {
      roster = [...roster.sublist(1), roster.first];
    }

    final baseTitle = source.title.startsWith('Реванш: ')
        ? source.title.substring('Реванш: '.length)
        : source.title;
    final resolvedTitle =
        (newTitle != null && newTitle.trim().isNotEmpty)
            ? newTitle.trim()
            : 'Реванш: $baseTitle';

    await startNewGame(
      title: resolvedTitle,
      players: roster,
      rules: source.rules,
    );
  }

  Future<void> renameSession(String sessionId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;

    final idx = _sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;

    _sessions[idx] = _sessions[idx].copyWith(
      title: trimmed,
      updatedAt: DateTime.now(),
    );
    _sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _storage.saveSessions(_sessions);
    notifyListeners();
  }

  Future<void> deleteSession(String sessionId) async {
    _sessions.removeWhere((s) => s.id == sessionId);
    _statesById.remove(sessionId);

    if (_currentSessionId == sessionId) {
      final fallback =
          latestActiveSession ?? (_sessions.isNotEmpty ? _sessions.first : null);
      if (fallback != null) {
        _bindCurrentSession(fallback.id);
      } else {
        _currentSessionId = null;
        _selectedPlayerId = null;
        _lastBannerText = null;
        _redoStack.clear();
      }
    }

    await _storage.saveSessions(_sessions);
    notifyListeners();
  }

  void selectPlayer(String playerId) {
    final state = gameState;
    if (state == null || state.playerById(playerId) == null) return;
    _selectedPlayerId = playerId;
    notifyListeners();
  }

  TurnValidationResult previewScore(int inputPoints) {
    final state = gameState;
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
    final state = gameState;
    final currentSession = session;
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
    final state = gameState;
    final currentSession = session;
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
    final state = gameState;
    final currentSession = session;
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
    final currentSession = session!;
    final updatedSession = currentSession.copyWith(
      updatedAt: DateTime.now(),
      events: [...currentSession.events, event],
    );

    _replaceSession(updatedSession, nextState);
    _redoStack.clear();
    if (!keepSelectedPlayer) {
      _selectedPlayerId = nextState.currentPlayer.id;
    }
    _lastBannerText = TurnFormatter.formatBanner(outcome);

    await _storage.saveSessions(_sessions);
    notifyListeners();
  }

  void _replaceSession(GameSession updated, GameState computedState) {
    final idx = _sessions.indexWhere((s) => s.id == updated.id);
    if (idx >= 0) {
      _sessions[idx] = updated;
    } else {
      _sessions.insert(0, updated);
    }
    _sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _statesById[updated.id] = computedState;
  }

  Future<void> undo() async {
    final currentSession = session;
    if (currentSession == null || currentSession.events.isEmpty) return;

    final removed = currentSession.events.last;
    final remaining =
        currentSession.events.sublist(0, currentSession.events.length - 1);
    final updatedSession = currentSession.copyWith(
      updatedAt: DateTime.now(),
      events: remaining,
    );

    final recomputed = RulesEngine.replay(
      initialPlayers: updatedSession.initialPlayers,
      rules: updatedSession.rules,
      events: updatedSession.events,
    );

    _redoStack.add(removed);
    _replaceSession(updatedSession, recomputed);
    _selectedPlayerId = recomputed.currentPlayer.id;
    _lastBannerText = recomputed.history.isEmpty
        ? 'Последнее действие отменено.'
        : 'Отменено · ${TurnFormatter.formatHeadline(recomputed.history.last)}';

    await _storage.saveSessions(_sessions);
    notifyListeners();
  }

  Future<void> redo() async {
    final currentSession = session;
    if (currentSession == null || _redoStack.isEmpty) return;

    final restored = _redoStack.removeLast();
    final updatedSession = currentSession.copyWith(
      updatedAt: DateTime.now(),
      events: [...currentSession.events, restored],
    );

    final recomputed = RulesEngine.replay(
      initialPlayers: updatedSession.initialPlayers,
      rules: updatedSession.rules,
      events: updatedSession.events,
    );

    _replaceSession(updatedSession, recomputed);
    _selectedPlayerId = recomputed.currentPlayer.id;
    if (recomputed.history.isNotEmpty) {
      _lastBannerText = TurnFormatter.formatBanner(recomputed.history.last);
    }

    await _storage.saveSessions(_sessions);
    notifyListeners();
  }
}
