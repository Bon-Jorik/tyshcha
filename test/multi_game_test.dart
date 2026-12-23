import 'package:flutter_test/flutter_test.dart';
import 'package:tyshcha/engine/models.dart';
import 'package:tyshcha/state/game_controller.dart';
import 'package:tyshcha/storage/game_storage.dart';

void main() {
  group('Multi-game controller, archive & win leaderboard', () {
    test('Supports multiple parallel active games without overwriting each other',
        () async {
      final storage = InMemoryGameStorage();
      final controller = GameController(
        storage: storage,
        wakelockHandler: (_) async {},
      );
      await controller.init();

      await controller.startNewGame(
        title: 'На даче',
        players: const [
          PlayerConfig(id: 'a', name: 'Аня'),
          PlayerConfig(id: 'b', name: 'Боря'),
        ],
        rules: const RulesConfig(),
      );
      final id1 = controller.session!.id;
      await controller.submitScore(170); // Аня -> 70

      await controller.startNewGame(
        title: 'Пятница',
        players: const [
          PlayerConfig(id: 'c', name: 'Вера'),
          PlayerConfig(id: 'd', name: 'Дима'),
        ],
        rules: const RulesConfig(),
      );
      final id2 = controller.session!.id;
      await controller.submitScore(250); // Вера -> 150

      expect(controller.activeSessions.length, 2);
      expect(controller.archivedSessions.length, 0);

      // Switch back to first table and confirm its score is intact
      controller.openSession(id1);
      expect(controller.session!.title, 'На даче');
      expect(controller.gameState!.playerById('a')!.score, 70);

      // Rename second table and delete first
      await controller.renameSession(id2, 'Вечер в корчме');
      expect(
        controller.allSessions.firstWhere((s) => s.id == id2).title,
        'Вечер в корчме',
      );

      await controller.deleteSession(id1);
      expect(controller.activeSessions.length, 1);
      expect(controller.session!.id, id2);
    });

    test('Finished games move to Archive, populate Hall of Fame, and Rematch preserves Archive',
        () async {
      final storage = InMemoryGameStorage();
      final controller = GameController(
        storage: storage,
        wakelockHandler: (_) async {},
      );
      await controller.init();

      // Game 1: Аня wins (1100 input on entry -> 1000 exact)
      await controller.startNewGame(
        title: 'Партия 1',
        players: const [
          PlayerConfig(id: 'a', name: 'Аня'),
          PlayerConfig(id: 'b', name: 'Боря'),
        ],
        rules: const RulesConfig(),
      );
      final game1Id = controller.session!.id;
      await controller.submitScore(1100);

      expect(controller.activeSessions.length, 0);
      expect(controller.archivedSessions.length, 1);
      expect(controller.archiveWinLeaderboard.length, 1);
      expect(controller.archiveWinLeaderboard.first.displayName, 'Аня');
      expect(controller.archiveWinLeaderboard.first.wins, 1);
      expect(controller.archiveWinLeaderboard.first.gamesPlayed, 1);

      // Launch rematch from archived Game 1
      await controller.startRematch(fromSessionId: game1Id, rotateStarter: true);
      expect(controller.activeSessions.length, 1);
      expect(controller.archivedSessions.length, 1);
      expect(controller.session!.title, 'Реванш: Партия 1');
      // Starter rotated: Боря goes first now!
      expect(controller.gameState!.currentPlayer.name, 'Боря');

      // Game 2: Боря skips, Аня wins again -> 2 wins for Аня!
      await controller.submitSkip();
      await controller.submitScore(1100);

      expect(controller.activeSessions.length, 0);
      expect(controller.archivedSessions.length, 2);
      expect(controller.archiveWinLeaderboard.first.displayName, 'Аня');
      expect(controller.archiveWinLeaderboard.first.wins, 2);
      expect(controller.archiveWinLeaderboard.first.gamesPlayed, 2);

      // Undoing the winning move moves Game 2 right back to active!
      await controller.undo();
      expect(controller.activeSessions.length, 1);
      expect(controller.archivedSessions.length, 1);
      expect(controller.archiveWinLeaderboard.first.wins, 1);
    });

    test('Backward-compatible deserialization of legacy v1 GameSession without title',
        () {
      final legacyJson = {
        'version': 1,
        'id': 'legacy-1',
        'createdAt': '2026-12-23T18:00:00.000',
        'updatedAt': '2026-12-23T18:05:00.000',
        'initialPlayers': [
          {'id': 'p1', 'name': 'Иван'},
          {'id': 'p2', 'name': 'Оля'},
        ],
        'rules': {'samosvalEnabled': false, 'requireMultipleOf5': true},
        'events': <dynamic>[],
      };

      final parsed = GameSession.fromJson(legacyJson);
      expect(parsed.id, 'legacy-1');
      expect(parsed.title, 'Стол · 23 дек');
    });
  });
}
