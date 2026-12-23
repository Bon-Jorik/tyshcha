import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../engine/models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';

class VictoryScreen extends StatelessWidget {
  const VictoryScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = controller.gameState;
    if (state == null || state.winner == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Победа')),
        body: const Center(child: Text('Нет завершённой партии')),
      );
    }

    final winner = state.winner!;
    final standings = List<PlayerState>.from(state.players)
      ..sort((a, b) {
        if (a.id == winner.id) return -1;
        if (b.id == winner.id) return 1;
        if (a.entered != b.entered) return a.entered ? -1 : 1;
        return b.score.compareTo(a.score);
      });

    return TavernBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'Партия завершена',
            style: AppTheme.displayHeadingStyle.copyWith(fontSize: 20),
          ),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: scheme.primary, width: 1.6),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withAlpha(46),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.emoji_events, size: 52, color: scheme.primary),
                      const SizedBox(height: 10),
                      Text(
                        'Победил ${winner.name}!',
                        style: AppTheme.displayHeadingStyle.copyWith(
                          fontSize: 26,
                          color: scheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ровно 1000 очков · ходов в партии: ${state.history.length}',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'ИТОГОВЫЙ СЧЁТ СТОЛА',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    itemCount: standings.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = standings[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: index == 0 ? scheme.primary : scheme.outline,
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${index + 1}.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: index == 0
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              p.entered ? '${p.score}' : 'не вошёл',
                              style: TextStyle(
                                fontSize: p.entered ? 22 : 13,
                                fontWeight: FontWeight.w800,
                                color: index == 0
                                    ? scheme.primary
                                    : scheme.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await controller.startRematch(rotateStarter: true);
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.replay),
                    label: const Text('Реванш'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await controller.undo();
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          icon: const Icon(Icons.undo, size: 18),
                          label: const Text('Отменить ход'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context)
                                .popUntil((route) => route.isFirst);
                          },
                          child: const Text('На главную'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
