import 'package:flutter/material.dart';

import '../../engine/models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/tavern_decorations.dart';
import 'game_screen.dart';
import 'setup_screen.dart';

class TablesScreen extends StatelessWidget {
  const TablesScreen({
    super.key,
    required this.controller,
    this.initialTabIndex = 0,
  });

  final GameController controller;
  final int initialTabIndex;

  Future<void> _renameTable(BuildContext context, GameSession session) async {
    final textController = TextEditingController(text: session.title);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Переименовать стол'),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLength: 32,
          decoration: const InputDecoration(
            labelText: 'Название стола',
            border: OutlineInputBorder(),
            counterText: '',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(textController.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    textController.dispose();

    if (newName != null && newName.isNotEmpty) {
      await controller.renameSession(session.id, newName);
    }
  }

  Future<void> _confirmDelete(BuildContext context, GameSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить партию?'),
        content: Text(
          'Партия «${session.title}» и вся её летопись будут удалены без возможности восстановления.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      TavernHaptics.light();
      await controller.deleteSession(session.id);
    }
  }

  void _openTable(BuildContext context, GameSession session) {
    TavernHaptics.light();
    controller.openSession(session.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(controller: controller),
      ),
    );
  }

  Future<void> _startRematch(BuildContext context, GameSession session) async {
    TavernHaptics.submit();
    await controller.startRematch(
      fromSessionId: session.id,
      rotateStarter: true,
    );
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final active = controller.activeSessions;
        final archived = controller.archivedSessions;
        final leaderboard = controller.archiveWinLeaderboard;
        final scheme = Theme.of(context).colorScheme;

        return DefaultTabController(
          length: 2,
          initialIndex: initialTabIndex.clamp(0, 1),
          child: TavernBackdrop(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                title: Text(
                  'Столы и архив',
                  style: AppTheme.displayHeadingStyle.copyWith(fontSize: 21),
                ),
                actions: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SetupScreen(controller: controller),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Новый'),
                  ),
                ],
                bottom: TabBar(
                  indicatorColor: scheme.primary,
                  labelColor: scheme.primary,
                  unselectedLabelColor: scheme.onSurfaceVariant,
                  dividerColor: scheme.outline.withAlpha(120),
                  tabs: [
                    Tab(text: 'Активные (${active.length})'),
                    Tab(text: 'Архив (${archived.length})'),
                  ],
                ),
              ),
              body: TabBarView(
                children: [
                  _ActiveTab(
                    sessions: active,
                    controller: controller,
                    onOpen: (s) => _openTable(context, s),
                    onRename: (s) => _renameTable(context, s),
                    onDelete: (s) => _confirmDelete(context, s),
                    onCreateNew: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SetupScreen(controller: controller),
                        ),
                      );
                    },
                  ),
                  _ArchiveTab(
                    sessions: archived,
                    leaderboard: leaderboard,
                    controller: controller,
                    onOpen: (s) => _openTable(context, s),
                    onRematch: (s) => _startRematch(context, s),
                    onRename: (s) => _renameTable(context, s),
                    onDelete: (s) => _confirmDelete(context, s),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ActiveTab extends StatelessWidget {
  const _ActiveTab({
    required this.sessions,
    required this.controller,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    required this.onCreateNew,
  });

  final List<GameSession> sessions;
  final GameController controller;
  final ValueChanged<GameSession> onOpen;
  final ValueChanged<GameSession> onRename;
  final ValueChanged<GameSession> onDelete;
  final VoidCallback onCreateNew;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.casino_outlined,
                size: 46,
                color: scheme.onSurfaceVariant.withAlpha(140),
              ),
              const SizedBox(height: 12),
              Text(
                'Нет активных столов',
                style: AppTheme.displayHeadingStyle.copyWith(fontSize: 19),
              ),
              const SizedBox(height: 6),
              Text(
                'Создайте новый стол — можно вести сразу несколько партий параллельно.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onCreateNew,
                icon: const Icon(Icons.add),
                label: const Text('Создать стол'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final s = sessions[index];
        final st = controller.stateForSession(s.id);
        final leader = st?.leader;
        final isSelected = controller.session?.id == s.id;
        final tavern = TavernColors.of(context);

        return ForgedCornerFrame(
          showCorners: isSelected,
          claspSize: 28,
          protrusion: 3.0,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isSelected
                    ? [tavern.cardActiveTop, tavern.cardActiveBottom]
                    : [tavern.cardTop, tavern.cardBottom],
              ),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: isSelected ? scheme.primary : scheme.outline,
                width: isSelected ? 1.4 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color:
                      isSelected ? tavern.cardActiveShadow : tavern.cardShadow,
                  blurRadius: isSelected ? 16 : 10,
                  offset: Offset(0, isSelected ? 6 : 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: () => onOpen(s),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  decoration: BoxDecoration(
                    border:
                        Border(top: BorderSide(color: tavern.cardTopBevel)),
                  ),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.title,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        PopupMenuButton<String>(
                          iconSize: 20,
                          onSelected: (v) {
                            if (v == 'rename') onRename(s);
                            if (v == 'delete') onDelete(s);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('Переименовать'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Удалить'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (st != null) ...[
                      Text(
                        'Игроков: ${st.players.length} · ходов: ${st.history.length} · ${formatShortDateRu(s.updatedAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _infoChip(
                            '🎲 Ходит: ${st.currentPlayer.name}',
                            tavern.accentSoft,
                            scheme.primary,
                          ),
                          if (leader != null)
                            _infoChip(
                              'Лидер: ${leader.name} (${leader.score})',
                              scheme.surfaceContainerHigh,
                              scheme.onSurface,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }

  Widget _infoChip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _ArchiveTab extends StatelessWidget {
  const _ArchiveTab({
    required this.sessions,
    required this.leaderboard,
    required this.controller,
    required this.onOpen,
    required this.onRematch,
    required this.onRename,
    required this.onDelete,
  });

  final List<GameSession> sessions;
  final List<PlayerWinStat> leaderboard;
  final GameController controller;
  final ValueChanged<GameSession> onOpen;
  final ValueChanged<GameSession> onRematch;
  final ValueChanged<GameSession> onRename;
  final ValueChanged<GameSession> onDelete;

  String _winsWord(int count) {
    final mod100 = count % 100;
    if (mod100 >= 11 && mod100 <= 14) return 'побед';
    switch (count % 10) {
      case 1:
        return 'победа';
      case 2:
      case 3:
      case 4:
        return 'победы';
      default:
        return 'побед';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tavern = TavernColors.of(context);

    if (sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events_outlined,
                size: 46,
                color: scheme.onSurfaceVariant.withAlpha(140),
              ),
              const SizedBox(height: 12),
              Text(
                'Архив пока пуст',
                style: AppTheme.displayHeadingStyle.copyWith(fontSize: 19),
              ),
              const SizedBox(height: 6),
              Text(
                'Завершённые партии появятся здесь вместе со счётчиком побед и быстрым реваншем.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (leaderboard.isNotEmpty) ...[
          ForgedCornerFrame(
            claspSize: 28,
            protrusion: 3.0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [tavern.cardActiveTop, tavern.cardActiveBottom],
                ),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: scheme.primary, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: tavern.cardActiveShadow,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: tavern.cardTopBevel)),
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.workspace_premium,
                          size: 20, color: scheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Зал славы',
                        style: AppTheme.displayHeadingStyle.copyWith(
                          fontSize: 17,
                          color: scheme.primary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Партий: ${sessions.length}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < leaderboard.length && i < 6; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Row(
                      children: [
                        SizedBox(
                          width: 26,
                          child: Text(
                            i == 0
                                ? '🥇'
                                : (i == 1 ? '🥈' : (i == 2 ? '🥉' : '${i + 1}.')),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            leaderboard[i].displayName,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight:
                                  i == 0 ? FontWeight.w800 : FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: i == 0
                                ? tavern.accentSoft
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${leaderboard[i].wins} ${_winsWord(leaderboard[i].wins)} · из ${leaderboard[i].gamesPlayed}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: i == 0
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const TavernDivider(label: 'ЗАВЕРШЁННЫЕ ПАРТИИ'),
          const SizedBox(height: 12),
        ],
        for (var i = 0; i < sessions.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _ArchivedSessionCard(
            session: sessions[i],
            state: controller.stateForSession(sessions[i].id),
            onOpen: () => onOpen(sessions[i]),
            onRematch: () => onRematch(sessions[i]),
            onRename: () => onRename(sessions[i]),
            onDelete: () => onDelete(sessions[i]),
          ),
        ],
      ],
    );
  }
}

class _ArchivedSessionCard extends StatelessWidget {
  const _ArchivedSessionCard({
    required this.session,
    required this.state,
    required this.onOpen,
    required this.onRematch,
    required this.onRename,
    required this.onDelete,
  });

  final GameSession session;
  final GameState? state;
  final VoidCallback onOpen;
  final VoidCallback onRematch;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tavern = TavernColors.of(context);
    final winner = state?.winner;

    return Container(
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
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onOpen,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tavern.cardTopBevel)),
            ),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      session.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PopupMenuButton<String>(
                    iconSize: 20,
                    onSelected: (v) {
                      if (v == 'rename') onRename();
                      if (v == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text('Переименовать'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Удалить'),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                '${formatShortDateRu(session.updatedAt)} · игроков: ${state?.players.length ?? session.initialPlayers.length} · ходов: ${state?.history.length ?? session.events.length}',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (winner != null)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tavern.accentSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '🏆 ${winner.name} — 1000',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onRematch,
                    icon: const Icon(Icons.replay, size: 15),
                    label: const Text('Реванш', style: TextStyle(fontSize: 12)),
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
