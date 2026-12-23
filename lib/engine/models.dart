const List<String> _ruMonthsShort = [
  'янв',
  'фев',
  'мар',
  'апр',
  'май',
  'июн',
  'июл',
  'авг',
  'сен',
  'окт',
  'ноя',
  'дек',
];

String formatShortDateRu(DateTime dt) {
  final m = _ruMonthsShort[(dt.month - 1).clamp(0, 11)];
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} $m, $hh:$mm';
}

String defaultTableTitle(DateTime dt) {
  final m = _ruMonthsShort[(dt.month - 1).clamp(0, 11)];
  return 'Стол · ${dt.day} $m';
}

class RulesConfig {
  const RulesConfig({
    this.samosvalEnabled = false,
    this.requireMultipleOf5 = true,
  });

  final bool samosvalEnabled;
  final bool requireMultipleOf5;

  RulesConfig copyWith({
    bool? samosvalEnabled,
    bool? requireMultipleOf5,
  }) {
    return RulesConfig(
      samosvalEnabled: samosvalEnabled ?? this.samosvalEnabled,
      requireMultipleOf5: requireMultipleOf5 ?? this.requireMultipleOf5,
    );
  }

  Map<String, dynamic> toJson() => {
        'samosvalEnabled': samosvalEnabled,
        'requireMultipleOf5': requireMultipleOf5,
      };

  factory RulesConfig.fromJson(Map<String, dynamic> json) {
    return RulesConfig(
      samosvalEnabled: json['samosvalEnabled'] as bool? ?? false,
      requireMultipleOf5: json['requireMultipleOf5'] as bool? ?? true,
    );
  }
}

class PlayerConfig {
  const PlayerConfig({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  PlayerConfig copyWith({String? id, String? name}) {
    return PlayerConfig(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };

  factory PlayerConfig.fromJson(Map<String, dynamic> json) {
    return PlayerConfig(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }
}

class PlayerState {
  const PlayerState({
    required this.id,
    required this.name,
    required this.score,
    required this.entered,
    required this.barrelProtected,
  });

  final String id;
  final String name;
  final int score;
  final bool entered;
  final bool barrelProtected;

  static bool isScoreInLowerBarrel(int score) => score >= 200 && score < 300;
  static bool isScoreInUpperBarrel(int score) => score >= 700 && score < 800;
  static bool isScoreInBarrelZone(int score) =>
      isScoreInLowerBarrel(score) || isScoreInUpperBarrel(score);

  bool get inLowerBarrel => entered && isScoreInLowerBarrel(score);
  bool get inUpperBarrel => entered && isScoreInUpperBarrel(score);
  bool get inBarrelZone => entered && isScoreInBarrelZone(score);

  int? get barrelExitThreshold {
    if (inLowerBarrel) return 300;
    if (inUpperBarrel) return 800;
    return null;
  }

  int? get minPointsToExitBarrel {
    final threshold = barrelExitThreshold;
    if (threshold == null) return null;
    return threshold - score;
  }

  PlayerState copyWith({
    String? id,
    String? name,
    int? score,
    bool? entered,
    bool? barrelProtected,
  }) {
    return PlayerState(
      id: id ?? this.id,
      name: name ?? this.name,
      score: score ?? this.score,
      entered: entered ?? this.entered,
      barrelProtected: barrelProtected ?? this.barrelProtected,
    );
  }
}

sealed class GameEvent {
  const GameEvent({
    required this.playerId,
    required this.timestamp,
  });

  final String playerId;
  final DateTime timestamp;

  Map<String, dynamic> toJson();

  factory GameEvent.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;
    final playerId = json['playerId'] as String;
    final timestamp = DateTime.parse(json['timestamp'] as String);
    switch (type) {
      case 'turn_score':
        return TurnScoreEvent(
          playerId: playerId,
          inputPoints: (json['inputPoints'] as num).toInt(),
          timestamp: timestamp,
        );
      case 'skip_turn':
        return SkipTurnEvent(
          playerId: playerId,
          timestamp: timestamp,
        );
      case 'manual_edit':
        return ManualEditEvent(
          playerId: playerId,
          newName: json['newName'] as String,
          newScore: (json['newScore'] as num).toInt(),
          newEntered: json['newEntered'] as bool,
          newBarrelProtected: json['newBarrelProtected'] as bool,
          timestamp: timestamp,
        );
      default:
        throw FormatException('Unknown GameEvent type: $type');
    }
  }
}

final class TurnScoreEvent extends GameEvent {
  const TurnScoreEvent({
    required super.playerId,
    required this.inputPoints,
    required super.timestamp,
  });

  final int inputPoints;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'turn_score',
        'playerId': playerId,
        'inputPoints': inputPoints,
        'timestamp': timestamp.toIso8601String(),
      };
}

final class SkipTurnEvent extends GameEvent {
  const SkipTurnEvent({
    required super.playerId,
    required super.timestamp,
  });

  @override
  Map<String, dynamic> toJson() => {
        'type': 'skip_turn',
        'playerId': playerId,
        'timestamp': timestamp.toIso8601String(),
      };
}

final class ManualEditEvent extends GameEvent {
  const ManualEditEvent({
    required super.playerId,
    required this.newName,
    required this.newScore,
    required this.newEntered,
    required this.newBarrelProtected,
    required super.timestamp,
  });

  final String newName;
  final int newScore;
  final bool newEntered;
  final bool newBarrelProtected;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'manual_edit',
        'playerId': playerId,
        'newName': newName,
        'newScore': newScore,
        'newEntered': newEntered,
        'newBarrelProtected': newBarrelProtected,
        'timestamp': timestamp.toIso8601String(),
      };
}

enum TurnRejectionReason {
  gameFinished,
  playerNotFound,
  invalidInput,
  notMultipleOf5,
  tooLarge,
  entryTooLow,
  barrelNotExited,
  equalScoreBlocked,
}

class OvertakeVictimResult {
  const OvertakeVictimResult({
    required this.playerId,
    required this.playerName,
    required this.oldScore,
    required this.newScore,
    required this.samosvalTriggered,
    required this.droppedIntoUnprotectedBarrel,
  });

  final String playerId;
  final String playerName;
  final int oldScore;
  final int newScore;
  final bool samosvalTriggered;
  final bool droppedIntoUnprotectedBarrel;
}

class TurnOutcome {
  const TurnOutcome({
    required this.event,
    required this.turnNumber,
    required this.playerId,
    required this.playerName,
    required this.oldScore,
    required this.newScore,
    required this.oldEntered,
    required this.newEntered,
    this.wasSkip = false,
    this.wasManualEdit = false,
    this.wasEntry = false,
    this.wasOverjump = false,
    this.wasWin = false,
    this.wasSamosval = false,
    this.enteredProtectedBarrel = false,
    this.exitedBarrel = false,
    this.overtakenNames = const [],
    this.highestOvertakenScore,
    this.overtakePenalty,
    this.affectedOthers = const [],
    this.protectedOthers = const [],
  });

  final GameEvent event;
  final int turnNumber;
  final String playerId;
  final String playerName;
  final int oldScore;
  final int newScore;
  final bool oldEntered;
  final bool newEntered;
  final bool wasSkip;
  final bool wasManualEdit;
  final bool wasEntry;
  final bool wasOverjump;
  final bool wasWin;
  final bool wasSamosval;
  final bool enteredProtectedBarrel;
  final bool exitedBarrel;
  final List<String> overtakenNames;
  final int? highestOvertakenScore;
  final int? overtakePenalty;
  final List<OvertakeVictimResult> affectedOthers;
  final List<String> protectedOthers;
}

class TurnValidationResult {
  const TurnValidationResult.accepted({
    required this.nextState,
    required this.outcome,
  })  : isValid = true,
        rejectionReason = null,
        errorMessage = null,
        blockingPlayerName = null,
        blockingScore = null;

  const TurnValidationResult.rejected({
    required this.rejectionReason,
    required this.errorMessage,
    this.blockingPlayerName,
    this.blockingScore,
  })  : isValid = false,
        nextState = null,
        outcome = null;

  final bool isValid;
  final TurnRejectionReason? rejectionReason;
  final String? errorMessage;
  final String? blockingPlayerName;
  final int? blockingScore;
  final GameState? nextState;
  final TurnOutcome? outcome;
}

class GameState {
  const GameState({
    required this.players,
    required this.currentPlayerIndex,
    required this.rules,
    required this.history,
    this.winnerId,
  });

  final List<PlayerState> players;
  final int currentPlayerIndex;
  final RulesConfig rules;
  final List<TurnOutcome> history;
  final String? winnerId;

  bool get isFinished => winnerId != null;

  PlayerState get currentPlayer => players[currentPlayerIndex];

  PlayerState? get winner => winnerId == null ? null : playerById(winnerId!);

  PlayerState? get leader {
    PlayerState? best;
    for (final p in players) {
      if (!p.entered) continue;
      if (best == null || p.score > best.score) {
        best = p;
      }
    }
    return best;
  }

  PlayerState? playerById(String id) {
    for (final player in players) {
      if (player.id == id) return player;
    }
    return null;
  }

  int indexOfPlayer(String id) {
    for (var i = 0; i < players.length; i++) {
      if (players[i].id == id) return i;
    }
    return -1;
  }
}

class GameSession {
  const GameSession({
    required this.id,
    this.title = 'Стол',
    required this.createdAt,
    required this.updatedAt,
    required this.initialPlayers,
    required this.rules,
    required this.events,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PlayerConfig> initialPlayers;
  final RulesConfig rules;
  final List<GameEvent> events;

  GameSession copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<PlayerConfig>? initialPlayers,
    RulesConfig? rules,
    List<GameEvent>? events,
  }) {
    return GameSession(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      initialPlayers: initialPlayers ?? this.initialPlayers,
      rules: rules ?? this.rules,
      events: events ?? this.events,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': 2,
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'initialPlayers': initialPlayers.map((p) => p.toJson()).toList(),
        'rules': rules.toJson(),
        'events': events.map((e) => e.toJson()).toList(),
      };

  factory GameSession.fromJson(Map<String, dynamic> json) {
    final rawPlayers = json['initialPlayers'] as List<dynamic>;
    final rawEvents = json['events'] as List<dynamic>? ?? const [];
    final createdAt = DateTime.parse(json['createdAt'] as String);
    final rawTitle = (json['title'] as String?)?.trim();
    return GameSession(
      id: json['id'] as String,
      title: (rawTitle == null || rawTitle.isEmpty)
          ? defaultTableTitle(createdAt)
          : rawTitle,
      createdAt: createdAt,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      initialPlayers: rawPlayers
          .map((e) => PlayerConfig.fromJson(e as Map<String, dynamic>))
          .toList(),
      rules: RulesConfig.fromJson(json['rules'] as Map<String, dynamic>),
      events: rawEvents
          .map((e) => GameEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PlayerWinStat {
  const PlayerWinStat({
    required this.displayName,
    required this.wins,
    required this.gamesPlayed,
  });

  final String displayName;
  final int wins;
  final int gamesPlayed;
}
