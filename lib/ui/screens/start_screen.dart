import 'package:flutter/material.dart';

import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/tavern_decorations.dart';
import 'game_screen.dart';
import 'rules_screen.dart';
import 'setup_screen.dart';
import 'tables_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final latestActive = controller.latestActiveSession;
        final latestState = latestActive == null
            ? null
            : controller.stateForSession(latestActive.id);
        final activeCount = controller.activeSessions.length;
        final archiveCount = controller.archivedSessions.length;

        String? activeSummary;
        if (latestActive != null && latestState != null) {
          activeSummary =
              '«${latestActive.title}» · ходов: ${latestState.history.length} · ходит ${latestState.currentPlayer.name}';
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
                  onPressed: () {
                    TavernHaptics.light();
                    controller.toggleTheme();
                  },
                  icon: Icon(
                    controller.isDarkMode
                        ? Icons.wb_sunny_outlined
                        : Icons.nights_stay_outlined,
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 24,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          Column(
                            children: [
                              Center(
                                child: ForgedCornerFrame(
                                  borderRadius: 24,
                                  legLength: 8,
                                  strokeWidth: 3.2,
                                  child: Container(
                                    width: 100,
                                    height: 100,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: scheme.primary,
                                        width: 1.8,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: scheme.primary.withAlpha(56),
                                          blurRadius: 24,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(22),
                                      child: Image.asset(
                                        'assets/icon/app_icon.png',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            ColoredBox(
                                          color: scheme.surface,
                                          child: Icon(
                                            Icons.casino_outlined,
                                            size: 48,
                                            color: scheme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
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
                              const SizedBox(height: 8),
                              const TavernDivider(label: 'СЧЁТЧИК КОСТЕЙ'),
                              const SizedBox(height: 10),
                              Text(
                                'Офлайн-таблица для игры в «Тысячу». Сама считает вход, бочки, обгоны и хранит все ваши столы.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (latestActive != null &&
                                  activeSummary != null) ...[
                                SizedBox(
                                  height: 62,
                                  child: FilledButton(
                                    onPressed: () {
                                      TavernHaptics.light();
                                      controller.openSession(latestActive.id);
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => GameScreen(
                                            controller: controller,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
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
                                const SizedBox(height: 10),
                              ],
                              SizedBox(
                                height: 52,
                                child: latestActive != null
                                    ? OutlinedButton.icon(
                                        onPressed: () {
                                          TavernHaptics.light();
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => SetupScreen(
                                                controller: controller,
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.add, size: 20),
                                        label: const Text('Новая партия'),
                                      )
                                    : FilledButton.icon(
                                        onPressed: () {
                                          TavernHaptics.light();
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => SetupScreen(
                                                controller: controller,
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.add, size: 20),
                                        label: const Text('Новая партия'),
                                      ),
                              ),
                              if (controller.hasAnySessions) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 50,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      TavernHaptics.light();
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => TablesScreen(
                                            controller: controller,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.table_restaurant_outlined,
                                      size: 19,
                                    ),
                                    label: Text(
                                      'Столы и архив ($activeCount · $archiveCount)',
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 42,
                                child: TextButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const RulesScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.menu_book_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Памятка по правилам'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
