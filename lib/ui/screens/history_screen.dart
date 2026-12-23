import 'package:flutter/material.dart';

import '../../engine/formatter.dart';
import '../../engine/models.dart';
import '../../theme/app_theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.history});

  final List<TurnOutcome> history;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tavern = TavernColors.of(context);
    final reversed = history.reversed.toList();

    return TavernBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'Летопись партии (${history.length})',
            style: AppTheme.displayHeadingStyle.copyWith(fontSize: 20),
          ),
        ),
        body: reversed.isEmpty
            ? Center(
                child: Text(
                  'Пока нет ни одного хода',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 15),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: reversed.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = reversed[index];
                  final details = TurnFormatter.formatDetails(item);
                  return Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [tavern.cardTop, tavern.cardBottom],
                      ),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: scheme.outline),
                      boxShadow: [
                        BoxShadow(
                          color: tavern.cardShadow,
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '#${item.turnNumber}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                TurnFormatter.formatHeadline(item),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (details.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          for (final line in details)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                '• $line',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
