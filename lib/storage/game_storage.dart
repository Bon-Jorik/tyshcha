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
      lastRules: rawRules == null
          ? const RulesConfig()
          : RulesConfig.fromJson(rawRules),
    );
  }
}

abstract class GameStorage {
  Future<List<GameSession>> loadSessions();
  Future<void> saveSessions(List<GameSession> sessions);

  Future<AppPreferences> loadPreferences();
  Future<void> savePreferences(AppPreferences preferences);
}

class JsonFileGameStorage implements GameStorage {
  static const _gamesFileName = 'games_v2.json';
  static const _legacyActiveGameFileName = 'active_game.json';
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
  Future<List<GameSession>> loadSessions() async {
    try {
      final file = await _getFile(_gamesFileName);
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final rawList = decoded['sessions'] as List<dynamic>? ?? const [];
        return rawList
            .map((e) => GameSession.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      // One-time migration from v1 single-game storage
      final legacy = await _getFile(_legacyActiveGameFileName);
      if (await legacy.exists()) {
        final raw = await legacy.readAsString();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final migrated = [GameSession.fromJson(decoded)];
        await saveSessions(migrated);
        return migrated;
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveSessions(List<GameSession> sessions) async {
    final file = await _getFile(_gamesFileName);
    final payload = {
      'version': 2,
      'sessions': sessions.map((s) => s.toJson()).toList(),
    };
    await _writeAtomic(file, jsonEncode(payload));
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
    await _writeAtomic(file, jsonEncode(preferences.toJson()));
  }
}

class InMemoryGameStorage implements GameStorage {
  List<GameSession> _sessions = const [];
  AppPreferences _preferences = const AppPreferences();

  @override
  Future<List<GameSession>> loadSessions() async => List.of(_sessions);

  @override
  Future<void> saveSessions(List<GameSession> sessions) async {
    _sessions = List.of(sessions);
  }

  @override
  Future<AppPreferences> loadPreferences() async => _preferences;

  @override
  Future<void> savePreferences(AppPreferences preferences) async {
    _preferences = preferences;
  }
}
