import 'package:flutter_test/flutter_test.dart';
import 'package:tyshcha/engine/formatter.dart';
import 'package:tyshcha/engine/models.dart';
import 'package:tyshcha/engine/rules_engine.dart';

GameState _makeCustomState(
  List<PlayerState> players, {
  int currentPlayerIndex = 0,
  RulesConfig rules = const RulesConfig(),
  String? winnerId,
}) {
  return GameState(
    players: players,
    currentPlayerIndex: currentPlayerIndex,
    rules: rules,
    history: const [],
    winnerId: winnerId,
  );
}

PlayerState _p(
  String id,
  String name, {
  int score = 0,
  bool entered = true,
  bool barrelProtected = false,
}) {
  return PlayerState(
    id: id,
    name: name,
    score: score,
    entered: entered,
    barrelProtected: barrelProtected,
  );
}

void main() {
  group('RulesEngine — 14 контрольных сценариев из ТЗ', () {
    test('1. Неудачный вход (< 100)', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 0, entered: false),
        _p('b', 'Боря', score: 0, entered: false),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 95);
      expect(res.isValid, isFalse);
      expect(res.rejectionReason, TurnRejectionReason.entryTooLow);
    });

    test('2. Вход ровно со 100 → 0 в игре без обгона', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 0, entered: false),
        _p('b', 'Боря', score: 50, entered: true),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 100);
      expect(res.isValid, isTrue);
      expect(res.nextState!.playerById('a')!.entered, isTrue);
      expect(res.nextState!.playerById('a')!.score, 0);
      expect(res.nextState!.playerById('b')!.score, 50);
      expect(res.nextState!.currentPlayerIndex, 1);
    });

    test('3. Вход со сверхсотней и обгоном', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 0, entered: false),
        _p('b', 'Боря', score: 50, entered: true),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 170);
      expect(res.isValid, isTrue);
      expect(res.nextState!.playerById('a')!.score, 70);
      expect(res.nextState!.playerById('a')!.entered, isTrue);
      expect(res.nextState!.playerById('b')!.score, 30);
      expect(res.outcome!.overtakePenalty, 20);
    });

    test('4. Обгон нескольких игроков берёт минимальный отрыв', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 350),
        _p('b', 'Боря', score: 360),
        _p('c', 'Вера', score: 420),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 100);
      expect(res.isValid, isTrue);
      expect(res.outcome!.overtakePenalty, 30);
      expect(res.nextState!.playerById('a')!.score, 450);
      expect(res.nextState!.playerById('b')!.score, 330);
      expect(res.nextState!.playerById('c')!.score, 390);
    });

    test('5. Обгон защищённого в бочке: он не теряет, остальные теряют', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 180),
        _p('b', 'Боря', score: 240, barrelProtected: true),
        _p('c', 'Вера', score: 500),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 140);
      expect(res.isValid, isTrue);
      expect(res.outcome!.overtakePenalty, 80);
      expect(res.nextState!.playerById('a')!.score, 320);
      expect(res.nextState!.playerById('b')!.score, 240);
      expect(res.nextState!.playerById('b')!.barrelProtected, isTrue);
      expect(res.nextState!.playerById('c')!.score, 420);
      expect(res.outcome!.protectedOthers, ['Боря']);
    });

    test('6 и 7. Скидывание в бочку НЕ даёт защиты; повторный обгон скидывает дальше', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 350),
        _p('b', 'Боря', score: 360),
        _p('c', 'Вера', score: 300),
        _p('d', 'Дима', score: 400),
      ]);

      final res1 = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 100);
      expect(res1.isValid, isTrue);
      final s1 = res1.nextState!;
      expect(res1.outcome!.overtakePenalty, 50); // обогнала Б(360) и Д(400), макс=400, отрыв=50
      expect(s1.playerById('a')!.score, 450);
      expect(s1.playerById('b')!.score, 310);
      expect(s1.playerById('c')!.score, 250);
      expect(s1.playerById('c')!.inBarrelZone, isTrue);
      expect(s1.playerById('c')!.barrelProtected, isFalse);
      expect(s1.playerById('d')!.score, 350);

      // Повторный обгон: D (350) набирает 150 -> 500, обгоняет A (450) на 50
      final res2 = RulesEngine.applyTurnScore(s1, playerId: 'd', inputPoints: 150);
      expect(res2.isValid, isTrue);
      final s2 = res2.nextState!;
      expect(s2.playerById('d')!.score, 500);
      expect(s2.playerById('a')!.score, 400);
      expect(s2.playerById('b')!.score, 260);
      expect(s2.playerById('b')!.barrelProtected, isFalse);
      // C был в бочке без защиты (250) -> теряет 50 -> 200 (всё ещё без защиты)
      expect(s2.playerById('c')!.score, 200);
      expect(s2.playerById('c')!.barrelProtected, isFalse);
    });

    test('8. Выход из бочки: недостаточно очков — отказ', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 240, barrelProtected: true),
        _p('b', 'Боря', score: 100),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 55);
      expect(res.isValid, isFalse);
      expect(res.rejectionReason, TurnRejectionReason.barrelNotExited);
    });

    test('9. Выход из бочки: ровно до 300 — успех, защита снята', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 240, barrelProtected: true),
        _p('b', 'Боря', score: 100),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 60);
      expect(res.isValid, isTrue);
      expect(res.nextState!.playerById('a')!.score, 300);
      expect(res.nextState!.playerById('a')!.barrelProtected, isFalse);
      expect(res.outcome!.exitedBarrel, isTrue);
    });

    test('10. Запрет встать на равный счёт в свой ход', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 300),
        _p('b', 'Боря', score: 350),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 50);
      expect(res.isValid, isFalse);
      expect(res.rejectionReason, TurnRejectionReason.equalScoreBlocked);
      expect(res.blockingPlayerName, 'Боря');
      expect(res.blockingScore, 350);
    });

    test('11. Перелёт обычный: 950 + 100 → 900', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 950),
        _p('b', 'Боря', score: 400),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 100);
      expect(res.isValid, isTrue);
      expect(res.outcome!.wasOverjump, isTrue);
      expect(res.nextState!.playerById('a')!.score, 900);
      expect(res.nextState!.playerById('a')!.barrelProtected, isFalse);
      expect(res.nextState!.playerById('b')!.score, 400);
    });

    test('12. Перелёт в зону бочки (950 + 250 → 750) даёт защиту в бочке', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 950),
        _p('b', 'Боря', score: 400),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 250);
      expect(res.isValid, isTrue);
      expect(res.outcome!.wasOverjump, isTrue);
      expect(res.nextState!.playerById('a')!.score, 750);
      expect(res.nextState!.playerById('a')!.barrelProtected, isTrue);
      expect(res.outcome!.enteredProtectedBarrel, isTrue);
    });

    test('13. Самосвал (555 → 0) при своём ходе и при сбросе обгоном', () {
      const rules = RulesConfig(samosvalEnabled: true);

      // Свой ход на 555
      final sOwn = _makeCustomState(
        [
          _p('a', 'Аня', score: 500),
          _p('b', 'Боря', score: 100),
        ],
        rules: rules,
      );
      final rOwn = RulesEngine.applyTurnScore(sOwn, playerId: 'a', inputPoints: 55);
      expect(rOwn.isValid, isTrue);
      expect(rOwn.outcome!.wasSamosval, isTrue);
      expect(rOwn.nextState!.playerById('a')!.score, 0);
      expect(rOwn.nextState!.playerById('a')!.entered, isTrue);

      // Сброс обгоном на 555
      final sOvertake = _makeCustomState(
        [
          _p('a', 'Аня', score: 350),
          _p('b', 'Боря', score: 400),
          _p('c', 'Вера', score: 585),
        ],
        rules: rules,
      );
      final rOvertake = RulesEngine.applyTurnScore(
        sOvertake,
        playerId: 'a',
        inputPoints: 80, // A: 350 -> 430, обгон Б(400) на 30, C: 585 - 30 = 555 -> 0
      );
      expect(rOvertake.isValid, isTrue);
      expect(rOvertake.nextState!.playerById('c')!.score, 0);
      expect(rOvertake.nextState!.playerById('c')!.entered, isTrue);
      expect(
        rOvertake.outcome!.affectedOthers
            .firstWhere((v) => v.playerId == 'c')
            .samosvalTriggered,
        isTrue,
      );
    });

    test('14. Победа ровно на 1000: партия останавливается, обгон не применяется', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 920),
        _p('b', 'Боря', score: 950),
      ]);

      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 80);
      expect(res.isValid, isTrue);
      expect(res.outcome!.wasWin, isTrue);
      expect(res.nextState!.isFinished, isTrue);
      expect(res.nextState!.winnerId, 'a');
      expect(res.nextState!.playerById('a')!.score, 1000);
      expect(res.nextState!.playerById('b')!.score, 950);

      // После победы новые ходы блокируются
      final afterWin = RulesEngine.applyTurnScore(
        res.nextState!,
        playerId: 'b',
        inputPoints: 50,
      );
      expect(afterWin.isValid, isFalse);
      expect(afterWin.rejectionReason, TurnRejectionReason.gameFinished);
    });
  });

  group('Дополнительные граничные случаи и Event Sourcing', () {
    test('Кратность 5 проверяется при включённой настройке и пропускается при выключенной', () {
      final strict = _makeCustomState([
        _p('a', 'Аня', score: 100),
        _p('b', 'Боря', score: 50),
      ]);
      final rStrict = RulesEngine.applyTurnScore(strict, playerId: 'a', inputPoints: 23);
      expect(rStrict.isValid, isFalse);
      expect(rStrict.rejectionReason, TurnRejectionReason.notMultipleOf5);

      final relaxed = _makeCustomState(
        [
          _p('a', 'Аня', score: 100),
          _p('b', 'Боря', score: 50),
        ],
        rules: const RulesConfig(requireMultipleOf5: false),
      );
      final rRelaxed = RulesEngine.applyTurnScore(relaxed, playerId: 'a', inputPoints: 23);
      expect(rRelaxed.isValid, isTrue);
      expect(rRelaxed.nextState!.playerById('a')!.score, 123);
    });

    test('Не вошедший в игру игрок не теряет очки при чужом обгоне и не мешает входу с 0', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 0, entered: false),
        _p('b', 'Боря', score: 0, entered: false),
        _p('c', 'Вера', score: 50, entered: true),
      ]);

      // Аня входит ровно со 100 -> 0 (Боря на 0, но не в игре — не мешает!)
      final r1 = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 100);
      expect(r1.isValid, isTrue);
      expect(r1.nextState!.playerById('a')!.score, 0);

      // Аня (0) набирает 70 -> 70, обгоняет Веру (50) на 20 -> Вера 30, Боря (не в игре) остаётся 0
      final r2 = RulesEngine.applyTurnScore(r1.nextState!, playerId: 'a', inputPoints: 70);
      expect(r2.isValid, isTrue);
      expect(r2.nextState!.playerById('c')!.score, 30);
      expect(r2.nextState!.playerById('b')!.score, 0);
      expect(r2.nextState!.playerById('b')!.entered, isFalse);
    });

    test('Минусовой счёт после обгона допустим', () {
      final state = _makeCustomState([
        _p('a', 'Аня', score: 10),
        _p('b', 'Боря', score: 20),
      ]);
      final res = RulesEngine.applyTurnScore(state, playerId: 'a', inputPoints: 100);
      expect(res.isValid, isTrue);
      expect(res.nextState!.playerById('a')!.score, 110);
      expect(res.nextState!.playerById('b')!.score, -70); // 20 - (110 - 20) = -70
    });

    test('Ручная правка меняет очки и статус без обгона и без смены ходящего', () {
      final state = _makeCustomState(
        [
          _p('a', 'Аня', score: 100),
          _p('b', 'Боря', score: 150),
        ],
        currentPlayerIndex: 1,
      );

      final res = RulesEngine.applyManualEdit(
        state,
        event: ManualEditEvent(
          playerId: 'a',
          newName: 'Анна',
          newScore: 250,
          newEntered: true,
          newBarrelProtected: true,
          timestamp: DateTime(2026, 12, 23, 18, 0),
        ),
      );

      expect(res.isValid, isTrue);
      final next = res.nextState!;
      expect(next.currentPlayerIndex, 1);
      expect(next.playerById('a')!.name, 'Анна');
      expect(next.playerById('a')!.score, 250);
      expect(next.playerById('a')!.barrelProtected, isTrue);
      // Боря не потерял очки (обгон не запускался)
      expect(next.playerById('b')!.score, 150);
    });

    test('Event Sourcing replay и JSON-сериализация полностью воспроизводят партию', () {
      final t0 = DateTime(2026, 12, 23, 18, 0);
      final session = GameSession(
        id: 'game-1',
        createdAt: t0,
        updatedAt: t0,
        initialPlayers: const [
          PlayerConfig(id: 'p1', name: 'Иван'),
          PlayerConfig(id: 'p2', name: 'Оля'),
          PlayerConfig(id: 'p3', name: 'Петя'),
        ],
        rules: const RulesConfig(samosvalEnabled: true),
        events: [
          TurnScoreEvent(playerId: 'p1', inputPoints: 170, timestamp: t0),
          SkipTurnEvent(playerId: 'p2', timestamp: t0),
          TurnScoreEvent(playerId: 'p3', inputPoints: 200, timestamp: t0),
        ],
      );

      final roundtrip = GameSession.fromJson(session.toJson());
      final state = RulesEngine.replay(
        initialPlayers: roundtrip.initialPlayers,
        rules: roundtrip.rules,
        events: roundtrip.events,
      );

      // Иван вошёл с 70; Оля пропустила; Петя вошёл со 100 и обогнал Ивана на 30 -> Иван стал 40
      expect(state.playerById('p1')!.score, 40);
      expect(state.playerById('p2')!.entered, isFalse);
      expect(state.playerById('p3')!.score, 100);
      expect(state.currentPlayerIndex, 0);
      expect(state.history.length, 3);
      expect(TurnFormatter.formatHeadline(state.history.last), contains('Петя'));
    });
  });
}
