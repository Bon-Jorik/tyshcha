import 'models.dart';

class TurnFormatter {
  const TurnFormatter._();

  static String formatHeadline(TurnOutcome outcome) {
    if (outcome.wasSkip) {
      return '${outcome.playerName} — пропуск хода (${outcome.newScore})';
    }

    if (outcome.wasManualEdit) {
      return '${outcome.playerName}: правка вручную (${outcome.oldScore} → ${outcome.newScore})';
    }

    final input = switch (outcome.event) {
      TurnScoreEvent(:final inputPoints) => inputPoints,
      _ => 0,
    };

    if (outcome.wasWin) {
      return '🏆 ${outcome.playerName} +$input → 1000 · ПОБЕДА!';
    }

    if (outcome.wasEntry) {
      final base = '${outcome.playerName} вошёл в игру ($input → ${outcome.newScore})';
      if (outcome.wasSamosval) {
        return '$base · Самосвал 555 → 0!';
      }
      return base;
    }

    if (outcome.wasOverjump) {
      return '${outcome.playerName} перелёт (+$input) → ${outcome.newScore}';
    }

    if (outcome.wasSamosval) {
      return '${outcome.playerName} +$input → 555 · Самосвал → 0!';
    }

    return '${outcome.playerName} +$input → ${outcome.newScore}';
  }

  static List<String> formatDetails(TurnOutcome outcome) {
    final details = <String>[];

    if (outcome.enteredProtectedBarrel) {
      details.add('Зашёл в бочку (${outcome.newScore}) — защита активна');
    } else if (outcome.exitedBarrel && !outcome.wasWin) {
      details.add('Вышел из бочки');
    }

    if (outcome.overtakePenalty != null && outcome.overtakenNames.isNotEmpty) {
      final penalty = outcome.overtakePenalty!;
      final overtakenList = outcome.overtakenNames.join(', ');
      details.add('Обгон ($overtakenList), штраф −$penalty');

      for (final victim in outcome.affectedOthers) {
        if (victim.samosvalTriggered) {
          details.add(
            '${victim.playerName}: ${victim.oldScore} → 555 · Самосвал → 0!',
          );
        } else if (victim.droppedIntoUnprotectedBarrel) {
          details.add(
            '${victim.playerName}: ${victim.oldScore} → ${victim.newScore} (в бочке без защиты)',
          );
        } else {
          details.add(
            '${victim.playerName}: ${victim.oldScore} → ${victim.newScore}',
          );
        }
      }

      if (outcome.protectedOthers.isNotEmpty) {
        details.add(
          'Защита бочки: ${outcome.protectedOthers.join(', ')}',
        );
      }
    }

    return details;
  }

  static String formatBanner(TurnOutcome outcome) {
    final headline = formatHeadline(outcome);
    final details = formatDetails(outcome);
    if (details.isEmpty) return headline;
    return '$headline\n${details.join(' · ')}';
  }
}
