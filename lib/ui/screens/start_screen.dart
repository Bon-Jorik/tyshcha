import 'package:flutter/material.dart';

import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';
import 'game_screen.dart';
import 'rules_screen.dart';
import 'setup_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final state = controller.gameState;

        String? activeSummary;
        if (state != null) {
          if (state.isFinished && state.winner != null) {
            activeSummary =
                'Завершена · победил ${state.winner!.name} (${state.history.length} ходов)';
          } else {
            activeSummary =
                'Игроков: ${state.players.length} · ходов: ${state.history.length} · ходит ${state.currentPlayer.name}';
          }
        }

        return TavernBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              actions: [
                IconButton(
                  tooltip: controller.isDarkMode
                      ? 'Тема: Свиток (светлая)'
                      : 'Тема: Вечер в корчме (тёмная)',
                  onPressed: controller.toggleTheme,
                  icon: Icon(
                    controller.isDarkMode
                        ? Icons.wb_sunny_outlined
                        : Icons.nights_stay_outlined,
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(),
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: scheme.primary, width: 1.6),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withAlpha(46),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.casino_outlined,
                          size: 44,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Тыща!',
                      textAlign: TextAlign.center,
                      style: AppTheme.displayHeadingStyle.copyWith(
                        fontSize: 42,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'СЧЁТЧИК КОСТЕЙ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.2,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Офлайн-таблица для игры в «Тысячу». Сама считает вход, бочки, обгоны и перелёт.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    if (controller.hasActiveGame && activeSummary != null) ...[
                      SizedBox(
                        height: 64,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    GameScreen(controller: controller),
                              ),
                            );
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Продолжить партию'),
                              Text(
                                activeSummary,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      height: 54,
                      child: controller.hasActiveGame
                          ? OutlinedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        SetupScreen(controller: controller),
                                  ),
                                );
                              },
                              child: const Text('Новая партия'),
                            )
                          : FilledButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        SetupScreen(controller: controller),
                                  ),
                                );
                              },
                              child: const Text('Новая партия'),
                            ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 46,
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RulesScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.menu_book_outlined, size: 18),
                        label: const Text('Памятка по правилам'),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
