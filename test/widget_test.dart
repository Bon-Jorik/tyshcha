import 'package:flutter_test/flutter_test.dart';
import 'package:tyshcha/main.dart';
import 'package:tyshcha/state/game_controller.dart';
import 'package:tyshcha/storage/game_storage.dart';

void main() {
  testWidgets(
      'StartScreen -> Setup -> GameScreen (Layout B) -> slide-up keypad -> turn advances',
      (tester) async {
    final controller = GameController(
      storage: InMemoryGameStorage(),
      wakelockHandler: (_) async {},
    );
    await controller.init();

    await tester.pumpWidget(TyshchaApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Тыща!'), findsOneWidget);
    expect(find.text('Новая партия'), findsOneWidget);

    await tester.tap(find.text('Новая партия'));
    await tester.pumpAndSettle();

    expect(find.text('Начать партию'), findsOneWidget);

    await tester.tap(find.text('Начать партию'));
    await tester.pumpAndSettle();

    // Layout B dock shows current player's turn and Skip button
    expect(find.text('Пропуск'), findsOneWidget);
    expect(find.text('Ход: Игрок 1'), findsOneWidget);
    expect(find.text('ХОДИТ'), findsOneWidget);

    // Open slide-up keypad drawer, use contextual 'Вход 100' preset, and submit
    await tester.tap(find.text('Ход: Игрок 1'));
    await tester.pumpAndSettle();

    expect(find.text('Вход 100'), findsOneWidget);
    await tester.tap(find.text('Вход 100'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Записать'));
    await tester.pumpAndSettle();

    // Turn automatically rotates clockwise to Игрок 2
    expect(find.text('Ход: Игрок 2'), findsOneWidget);
    expect(controller.gameState!.players[0].entered, isTrue);
    expect(controller.gameState!.players[0].score, 0);
    expect(controller.gameState!.currentPlayerIndex, 1);
  });
}
