import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../engine/models.dart';

class AppPreferences {
  const AppPreferences({
    this.isDarkMode = true,
    this.keepScreenOn = true,
    this.lastRoster = const [],
    this.lastRules = const RulesConfig(),
  });

  final bool isDarkMode;
  final bool keepScreenOn;
  final List<PlayerConfig> lastRoster;
  final RulesConfig lastRules;

  AppPreferences copyWith({
    bool? isDarkMode,
    bool? keepScreenOn,
    List<PlayerConfig>? lastRoster,
    RulesConfig? lastRules,
  }) {
    return AppPreferences(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      lastRoster: lastRoster ?? this.lastRoster,
      lastRules: lastRules ?? this.lastRules,
    );
  }

  Map<String, dynamic> toJson() => {
        'isDarkMode': isDarkMode,
        'keepScreenOn': keepScreenOn,
        'lastRoster': lastRoster.map((p) => p.toJson()).toList(),
        'lastRules': lastRules.toJson(),
      };

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    final rawRoster = json['lastRoster'] as List<dynamic>? ?? const [];
    final rawRules = json['lastRules'] as Map<String, dynamic>?;
    return AppPreferences(
      isDarkMode: json['isDarkMode'] as bool? ?? true,
      keepScreenOn: json['keepScreenOn'] as bool? ?? true,
      lastRoster: rawRoster
          .map((e) => PlayerConfig.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastRules:
          rawRules == null ? const RulesConfig() : RulesConfig.fromJson(rawRules),
    );
  }
}

abstract class GameStorage {
  Future<GameSession?> loadActiveGame();
  Future<void> saveActiveGame(GameSession session);
  Future<void> clearActiveGame();

  Future<AppPreferences> loadPreferences();
  Future<void> savePreferences(AppPreferences preferences);
}

class JsonFileGameStorage implements GameStorage {
  static const _activeGameFileName = 'active_game.json';
  static const _prefsFileName = 'preferences.json';

  Future<File> _getFile(String name) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$name');
  }

  Future<void> _writeAtomic(File target, String content) async {
    final temp = File('${target.path}.tmp');
    await temp.writeAsString(content, flush: true);
    try {
      await temp.rename(target.path);
    } on FileSystemException {
      await target.writeAsString(content, flush: true);
      if (await temp.exists()) {
        await temp.delete();
      }
    }
  }

  @override
  Future<GameSession?> loadActiveGame() async {
    try {
      final file = await _getFile(_activeGameFileName);
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return GameSession.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveActiveGame(GameSession session) async {
    final file = await _getFile(_activeGameFileName);
    final encoded = jsonEncode(session.toJson());
    await _writeAtomic(file, encoded);
  }

  @override
  Future<void> clearActiveGame() async {
    try {
      final file = await _getFile(_activeGameFileName);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors
    }
  }

  @override
  Future<AppPreferences> loadPreferences() async {
    try {
      final file = await _getFile(_prefsFileName);
      if (!await file.exists()) return const AppPreferences();
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AppPreferences.fromJson(decoded);
    } catch (_) {
      return const AppPreferences();
    }
  }

  @override
  Future<void> savePreferences(AppPreferences preferences) async {
    final file = await _getFile(_prefsFileName);
    final encoded = jsonEncode(preferences.toJson());
    await _writeAtomic(file, encoded);
  }
}

class InMemoryGameStorage implements GameStorage {
  GameSession? _activeGame;
  AppPreferences _preferences = const AppPreferences();

  @override
  Future<GameSession?> loadActiveGame() async => _activeGame;

  @override
  Future<void> saveActiveGame(GameSession session) async {
    _activeGame = session;
  }

  @override
  Future<void> clearActiveGame() async {
    _activeGame = null;
  }

  @override
  Future<AppPreferences> loadPreferences() async => _preferences;

  @override
  Future<void> savePreferences(AppPreferences preferences) async {
    _preferences = preferences;
  }
}
