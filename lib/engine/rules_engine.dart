import 'models.dart';

class RulesEngine {
  const RulesEngine._();

  static const int minPlayers = 2;
  static const int maxPlayers = 9;
  static const int entryThreshold = 100;
  static const int targetScore = 1000;
  static const int samosvalScore = 555;
  static const int maxSingleInput = 2000;

  static GameState initialState({
    required List<PlayerConfig> players,
    RulesConfig rules = const RulesConfig(),
  }) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError(
        'Количество игроков должно быть от $minPlayers до $maxPlayers.',
      );
    }

    return GameState(
      players: players
          .map(
            (p) => PlayerState(
              id: p.id,
              name: p.name,
              score: 0,
              entered: false,
              barrelProtected: false,
            ),
          )
          .toList(growable: false),
      currentPlayerIndex: 0,
      rules: rules,
      history: const [],
    );
  }

  static GameState replay({
    required List<PlayerConfig> initialPlayers,
    required RulesConfig rules,
    required List<GameEvent> events,
  }) {
    var state = initialState(players: initialPlayers, rules: rules);
    for (final event in events) {
      final result = applyEvent(state, event);
      if (result.isValid && result.nextState != null) {
        state = result.nextState!;
      }
    }
    return state;
  }

  static TurnValidationResult applyEvent(GameState state, GameEvent event) {
    switch (event) {
      case TurnScoreEvent():
        return applyTurnScore(
          state,
          playerId: event.playerId,
          inputPoints: event.inputPoints,
          timestamp: event.timestamp,
        );
      case SkipTurnEvent():
        return applySkip(
          state,
          playerId: event.playerId,
          timestamp: event.timestamp,
        );
      case ManualEditEvent():
        return applyManualEdit(
          state,
          event: event,
        );
    }
  }

  static TurnValidationResult applySkip(
    GameState state, {
    required String playerId,
    DateTime? timestamp,
  }) {
    if (state.isFinished) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.gameFinished,
        errorMessage: 'Партия уже завершена. Отмените последний ход, чтобы продолжить.',
      );
    }

    final idx = state.indexOfPlayer(playerId);
    if (idx < 0) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.playerNotFound,
        errorMessage: 'Игрок не найден.',
      );
    }

    final player = state.players[idx];
    final event = SkipTurnEvent(
      playerId: playerId,
      timestamp: timestamp ?? DateTime.now(),
    );
    final outcome = TurnOutcome(
      event: event,
      turnNumber: state.history.length + 1,
      playerId: player.id,
      playerName: player.name,
      oldScore: player.score,
      newScore: player.score,
      oldEntered: player.entered,
      newEntered: player.entered,
      wasSkip: true,
    );

    final nextIndex = (idx + 1) % state.players.length;
    return TurnValidationResult.accepted(
      nextState: GameState(
        players: state.players,
        currentPlayerIndex: nextIndex,
        rules: state.rules,
        history: [...state.history, outcome],
      ),
      outcome: outcome,
    );
  }

  static TurnValidationResult applyManualEdit(
    GameState state, {
    required ManualEditEvent event,
  }) {
    final idx = state.indexOfPlayer(event.playerId);
    if (idx < 0) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.playerNotFound,
        errorMessage: 'Игрок не найден.',
      );
    }

    final oldPlayer = state.players[idx];
    final trimmedName = event.newName.trim().isEmpty
        ? oldPlayer.name
        : event.newName.trim();
    final canHaveBarrelProtection = event.newEntered &&
        PlayerState.isScoreInBarrelZone(event.newScore);
    final resolvedBarrelProtected =
        canHaveBarrelProtection && event.newBarrelProtected;

    final updatedPlayer = oldPlayer.copyWith(
      name: trimmedName,
      score: event.newScore,
      entered: event.newEntered,
      barrelProtected: resolvedBarrelProtected,
    );

    final updatedPlayers = List<PlayerState>.from(state.players);
    updatedPlayers[idx] = updatedPlayer;

    final winnerId =
        updatedPlayer.entered && updatedPlayer.score == targetScore
            ? updatedPlayer.id
            : (state.winnerId == updatedPlayer.id ? null : state.winnerId);

    final outcome = TurnOutcome(
      event: event,
      turnNumber: state.history.length + 1,
      playerId: updatedPlayer.id,
      playerName: updatedPlayer.name,
      oldScore: oldPlayer.score,
      newScore: updatedPlayer.score,
      oldEntered: oldPlayer.entered,
      newEntered: updatedPlayer.entered,
      wasManualEdit: true,
      wasWin: winnerId == updatedPlayer.id && state.winnerId != updatedPlayer.id,
      enteredProtectedBarrel:
          !oldPlayer.barrelProtected && updatedPlayer.barrelProtected,
    );

    return TurnValidationResult.accepted(
      nextState: GameState(
        players: List.unmodifiable(updatedPlayers),
        currentPlayerIndex: state.currentPlayerIndex,
        rules: state.rules,
        history: [...state.history, outcome],
        winnerId: winnerId,
      ),
      outcome: outcome,
    );
  }

  static TurnValidationResult applyTurnScore(
    GameState state, {
    required String playerId,
    required int inputPoints,
    DateTime? timestamp,
  }) {
    // 0. Basic validation
    if (state.isFinished) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.gameFinished,
        errorMessage: 'Партия уже завершена. Отмените последний ход, чтобы продолжить.',
      );
    }

    final idx = state.indexOfPlayer(playerId);
    if (idx < 0) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.playerNotFound,
        errorMessage: 'Игрок не найден.',
      );
    }

    if (inputPoints < 0) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.invalidInput,
        errorMessage: 'Введите неотрицательное число очков.',
      );
    }

    if (inputPoints == 0) {
      return applySkip(state, playerId: playerId, timestamp: timestamp);
    }

    if (inputPoints > maxSingleInput) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.tooLarge,
        errorMessage: 'Слишком большое число (максимум $maxSingleInput за ход).',
      );
    }

    if (state.rules.requireMultipleOf5 && inputPoints % 5 != 0) {
      return const TurnValidationResult.rejected(
        rejectionReason: TurnRejectionReason.notMultipleOf5,
        errorMessage: 'Очки должны быть кратны 5.',
      );
    }

    final player = state.players[idx];
    final wasInBarrel = player.inBarrelZone;
    final wasEntry = !player.entered;

    // 1. Entry & barrel exit checks -> candidateScore
    late final int effectivePoints;
    late int candidateScore;

    if (!player.entered) {
      if (inputPoints < entryThreshold) {
        return const TurnValidationResult.rejected(
          rejectionReason: TurnRejectionReason.entryTooLow,
          errorMessage: 'Для входа в игру нужно минимум $entryThreshold очков.',
        );
      }
      effectivePoints = inputPoints - entryThreshold;
      candidateScore = effectivePoints;
    } else if (player.inBarrelZone) {
      final exitThreshold = player.barrelExitThreshold!;
      final minNeeded = exitThreshold - player.score;
      if (player.score + inputPoints < exitThreshold) {
        return TurnValidationResult.rejected(
          rejectionReason: TurnRejectionReason.barrelNotExited,
          errorMessage:
              'В бочке (${player.score}): для выхода нужно минимум $minNeeded очков (до $exitThreshold).',
        );
      }
      effectivePoints = inputPoints;
      candidateScore = player.score + inputPoints;
    } else {
      effectivePoints = inputPoints;
      candidateScore = player.score + inputPoints;
    }

    final event = TurnScoreEvent(
      playerId: playerId,
      inputPoints: inputPoints,
      timestamp: timestamp ?? DateTime.now(),
    );

    // 2. Exact win check (1000) or overjump (> 1000)
    if (candidateScore == targetScore) {
      final updatedPlayers = List<PlayerState>.from(state.players);
      updatedPlayers[idx] = player.copyWith(
        score: targetScore,
        entered: true,
        barrelProtected: false,
      );

      final outcome = TurnOutcome(
        event: event,
        turnNumber: state.history.length + 1,
        playerId: player.id,
        playerName: player.name,
        oldScore: player.score,
        newScore: targetScore,
        oldEntered: player.entered,
        newEntered: true,
        wasEntry: wasEntry,
        wasWin: true,
        exitedBarrel: wasInBarrel,
      );

      return TurnValidationResult.accepted(
        nextState: GameState(
          players: List.unmodifiable(updatedPlayers),
          currentPlayerIndex: idx,
          rules: state.rules,
          history: [...state.history, outcome],
          winnerId: player.id,
        ),
        outcome: outcome,
      );
    }

    var wasOverjump = false;
    if (candidateScore > targetScore) {
      wasOverjump = true;
      candidateScore = targetScore - effectivePoints;
    }

    // 3. Equal-score prohibition in own turn (against entered players)
    for (var i = 0; i < state.players.length; i++) {
      if (i == idx) continue;
      final other = state.players[i];
      if (other.entered && other.score == candidateScore) {
        return TurnValidationResult.rejected(
          rejectionReason: TurnRejectionReason.equalScoreBlocked,
          errorMessage:
              'Нельзя встать на равный счёт с ${other.name} ($candidateScore) — доберите ещё или пропустите ход.',
          blockingPlayerName: other.name,
          blockingScore: candidateScore,
        );
      }
    }

    // 4. Overtake calculation
    final overtaken = <PlayerState>[];
    for (var i = 0; i < state.players.length; i++) {
      if (i == idx) continue;
      final other = state.players[i];
      if (!other.entered) continue;

      final didOvertake = player.entered
          ? (player.score < other.score && candidateScore > other.score)
          : (candidateScore > other.score);
      if (didOvertake) {
        overtaken.add(other);
      }
    }

    int? highestOvertakenScore;
    int? overtakePenalty;
    final affectedOthers = <OvertakeVictimResult>[];
    final protectedOthers = <String>[];
    final updatedPlayers = List<PlayerState>.from(state.players);

    if (overtaken.isNotEmpty) {
      highestOvertakenScore = overtaken
          .map((p) => p.score)
          .reduce((a, b) => a > b ? a : b);
      overtakePenalty = candidateScore - highestOvertakenScore;

      for (var i = 0; i < updatedPlayers.length; i++) {
        if (i == idx) continue;
        final other = updatedPlayers[i];
        if (!other.entered) continue;

        if (other.barrelProtected) {
          protectedOthers.add(other.name);
          continue;
        }

        final oldOtherScore = other.score;
        var newOtherScore = oldOtherScore - overtakePenalty;
        var otherSamosval = false;

        if (state.rules.samosvalEnabled && newOtherScore == samosvalScore) {
          otherSamosval = true;
          newOtherScore = 0;
        }

        final droppedIntoBarrel = !PlayerState.isScoreInBarrelZone(oldOtherScore) &&
            PlayerState.isScoreInBarrelZone(newOtherScore);

        updatedPlayers[i] = other.copyWith(
          score: newOtherScore,
          barrelProtected: false,
        );

        affectedOthers.add(
          OvertakeVictimResult(
            playerId: other.id,
            playerName: other.name,
            oldScore: oldOtherScore,
            newScore: newOtherScore,
            samosvalTriggered: otherSamosval,
            droppedIntoUnprotectedBarrel: droppedIntoBarrel,
          ),
        );
      }
    }

    // 5. Commit active player's new score, Samosval, and barrel protection
    var finalScore = candidateScore;
    var wasSamosval = false;
    if (state.rules.samosvalEnabled && finalScore == samosvalScore) {
      wasSamosval = true;
      finalScore = 0;
    }

    final newBarrelProtected = PlayerState.isScoreInBarrelZone(finalScore);
    updatedPlayers[idx] = player.copyWith(
      score: finalScore,
      entered: true,
      barrelProtected: newBarrelProtected,
    );

    final outcome = TurnOutcome(
      event: event,
      turnNumber: state.history.length + 1,
      playerId: player.id,
      playerName: player.name,
      oldScore: player.score,
      newScore: finalScore,
      oldEntered: player.entered,
      newEntered: true,
      wasEntry: wasEntry,
      wasOverjump: wasOverjump,
      wasSamosval: wasSamosval,
      enteredProtectedBarrel: newBarrelProtected,
      exitedBarrel: wasInBarrel && !newBarrelProtected,
      overtakenNames: overtaken.map((p) => p.name).toList(growable: false),
      highestOvertakenScore: highestOvertakenScore,
      overtakePenalty: overtakePenalty,
      affectedOthers: List.unmodifiable(affectedOthers),
      protectedOthers: List.unmodifiable(protectedOthers),
    );

    final nextIndex = (idx + 1) % updatedPlayers.length;
    return TurnValidationResult.accepted(
      nextState: GameState(
        players: List.unmodifiable(updatedPlayers),
        currentPlayerIndex: nextIndex,
        rules: state.rules,
        history: [...state.history, outcome],
      ),
      outcome: outcome,
    );
  }
}
