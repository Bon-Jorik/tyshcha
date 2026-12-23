import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tavern = TavernColors.of(context);
    const items = [
      (
        'Вход в игру (100+)',
        'Чтобы войти в игру, нужно набрать минимум 100 очков за один ход. В счёт идёт только остаток сверх сотни: выкинули 170 — зашли с 70; ровно 100 — зашли с 0.',
      ),
      (
        'Победа и перелёт',
        'Побеждает первый, кто набрал ровно 1000. Если сумма больше 1000 — перелёт: новый счёт становится 1000 минус введённые очки (например, 950 + 100 → 900).',
      ),
      (
        'Запрет равного счёта',
        'В свой ход нельзя встать на равный счёт с другим вошедшим игроком. Нужно добрать ещё или пропустить ход.',
      ),
      (
        'Обгон',
        'Если вы обошли одного или нескольких игроков, берётся минимальный отрыв (разница с самым высоким из обогнанных). Этот отрыв вычитается у всех остальных вошедших игроков без защиты, даже если они впереди. Счёт может уходить в минус.',
      ),
      (
        'Бочка (200–299 и 700–799)',
        'Зашли в бочку своим ходом (в том числе перелётом) — получаете защиту от чужих обгонов. Если вас скинули туда чужим обгоном — защиты нет. Выйти из бочки можно только ходом до ≥300 или ≥800 соответственно.',
      ),
      (
        'Самосвал (опция)',
        'Если опция включена при создании партии, точное попадание на 555 обнуляет счёт игрока до 0 (срабатывает и при своём ходе, и при сбросе обгоном).',
      ),
    ];

    return TavernBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'Правила стола',
            style: AppTheme.displayHeadingStyle.copyWith(fontSize: 20),
          ),
        ),
        body: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final (title, body) = items[index];
            return Container(
              padding: const EdgeInsets.all(15),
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
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
