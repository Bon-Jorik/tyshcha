import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../engine/models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/manual_edit_dialog.dart';
import '../widgets/score_numpad.dart';
import 'history_screen.dart';
import 'rules_screen.dart';
import 'setup_screen.dart';
import 'victory_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.setGameScreenActive(true);
  }

  @override
  void dispose() {
    widget.controller.setGameScreenActive(false);
    super.dispose();
  }

  Future<void> _openScoreDrawerFor(PlayerState targetPlayer) async {
    final state = widget.controller.gameState;
    if (state == null) return;
    if (state.isFinished) {
      await _openVictory();
      return;
    }

    widget.controller.selectPlayer(targetPlayer.id);
    final result = await showScoreInputSheet(
      context,
      controller: widget.controller,
      targetPlayer: targetPlayer,
      scheduledPlayer: state.currentPlayer,
    );
    if (!mounted) return;

    if (result == null) {
      // Restore selection back to scheduled player if drawer was dismissed
      widget.controller.selectPlayer(state.currentPlayer.id);
      return;
    }

    if (result.isSkip) {
      await widget.controller.submitSkip();
      return;
    }

    final turnResult = await widget.controller.submitScore(result.points);
    if (!mounted) return;
    if (turnResult.outcome?.wasWin ?? false) {
      await _openVictory();
    }
  }

  Future<void> _quickSkipCurrent() async {
    final state = widget.controller.gameState;
    if (state == null || state.isFinished) return;
    widget.controller.selectPlayer(state.currentPlayer.id);
    await widget.controller.submitSkip();
  }

  Future<void> _openVictory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VictoryScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _openManualEdit(PlayerState player) async {
    final edited = await showManualEditDialog(context, player: player);
    if (edited == null || !mounted) return;

    final result = await widget.controller.submitManualEdit(
      playerId: player.id,
      newName: edited.name,
      newScore: edited.score,
      newEntered: edited.entered,
      newBarrelProtected: edited.barrelProtected,
    );
    if (!mounted) return;
    if (result.outcome?.wasWin ?? false) {
      await _openVictory();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.gameState;
        if (state == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Партия')),
            body: const Center(child: Text('Нет активной партии')),
          );
        }

        final scheme = Theme.of(context).colorScheme;
        final tavern = TavernColors.of(context);
        final scheduled = state.currentPlayer;

        return TavernBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: Text(
                state.isFinished ? 'Партия завершена' : 'Тыща!',
                style: AppTheme.displayHeadingStyle.copyWith(fontSize: 22),
              ),
              actions: [
                IconButton(
                  tooltip: 'Отменить ход',
                  onPressed: widget.controller.canUndo
                      ? widget.controller.undo
                      : null,
                  icon: const Icon(Icons.undo),
                ),
                IconButton(
                  tooltip: 'Вернуть ход',
                  onPressed: widget.controller.canRedo
                      ? widget.controller.redo
                      : null,
                  icon: const Icon(Icons.redo),
                ),
                IconButton(
                  tooltip: 'Летопись ходов',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HistoryScreen(history: state.history),
                      ),
                    );
                  },
                  icon: const Icon(Icons.history_edu_outlined),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'rules':
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RulesScreen(),
                          ),
                        );
                      case 'theme':
                        widget.controller.toggleTheme();
                      case 'wakelock':
                        widget.controller.toggleKeepScreenOn();
                      case 'new_game':
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SetupScreen(controller: widget.controller),
                          ),
                        );
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'rules',
                      child: Text('Правила стола'),
                    ),
                    PopupMenuItem(
                      value: 'wakelock',
                      child: Text(
                        widget.controller.keepScreenOn
                            ? 'Экран не гаснет: ВКЛ'
                            : 'Экран не гаснет: ВЫКЛ',
                      ),
                    ),
                    PopupMenuItem(
                      value: 'theme',
                      child: Text(
                        widget.controller.isDarkMode
                            ? 'Тема: Свиток (светлая)'
                            : 'Тема: Вечер в корчме (тёмная)',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'new_game',
                      child: Text('Новая партия'),
                    ),
                  ],
                ),
              ],
            ),
            body: Column(
              children: [
                if (widget.controller.lastBannerText != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1, right: 8),
                          child: Text(
                            '✦',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            widget.controller.lastBannerText!,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: scheme.onSurface,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    itemCount: state.players.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final player = state.players[index];
                      final isScheduled =
                          !state.isFinished && player.id == scheduled.id;
                      final isWinner = state.winnerId == player.id;
                      return _TavernPlayerCard(
                        player: player,
                        orderNumber: index + 1,
                        isCurrentTurn: isScheduled,
                        isWinner: isWinner,
                        onTap: () => _openScoreDrawerFor(player),
                        onEdit: () => _openManualEdit(player),
                      );
                    },
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: tavern.drawerBackground,
                    border: Border(top: BorderSide(color: scheme.outline)),
                  ),
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: SafeArea(
                    top: false,
                    child: state.isFinished
                        ? SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: _openVictory,
                              icon: const Icon(Icons.emoji_events),
                              label: Text(
                                'Итоги: победил ${state.winner?.name ?? ''}',
                              ),
                            ),
                          )
                        : Row(
                            children: [
                              SizedBox(
                                width: 112,
                                height: 52,
                                child: OutlinedButton(
                                  onPressed: _quickSkipCurrent,
                                  child: const Text('Пропуск'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: SizedBox(
                                  height: 52,
                                  child: FilledButton.icon(
                                    onPressed: () =>
                                        _openScoreDrawerFor(scheduled),
                                    icon: const Icon(Icons.casino_outlined),
                                    label: Text(
                                      'Ход: ${scheduled.name}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TavernPlayerCard extends StatelessWidget {
  const _TavernPlayerCard({
    required this.player,
    required this.orderNumber,
    required this.isCurrentTurn,
    required this.isWinner,
    required this.onTap,
    required this.onEdit,
  });

  final PlayerState player;
  final int orderNumber;
  final bool isCurrentTurn;
  final bool isWinner;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tavern = TavernColors.of(context);
    final inBarrel = player.inBarrelZone;
    final progress = player.entered
        ? (player.score / 1000.0).clamp(0.0, 1.0)
        : 0.0;

    Widget statusBadge;
    if (isWinner) {
      statusBadge = _badge('🏆 Победитель', scheme.primary, scheme.onPrimary);
    } else if (!player.entered) {
      statusBadge = _badge(
        'Вход 100+',
        scheme.surfaceContainerHigh,
        scheme.onSurfaceVariant,
      );
    } else if (inBarrel && player.barrelProtected) {
      statusBadge = _badge(
        '🛡 В бочке · выход ≥${player.minPointsToExitBarrel}',
        tavern.barrelSafeBg,
        tavern.barrelSafe,
      );
    } else if (inBarrel && !player.barrelProtected) {
      statusBadge = _badge(
        '⚠ Бочка без защиты · ≥${player.minPointsToExitBarrel}',
        tavern.dangerBg,
        scheme.error,
      );
    } else if (player.score >= 800) {
      statusBadge = _badge(
        'До победы: ${1000 - player.score}',
        tavern.accentSoft,
        scheme.primary,
      );
    } else {
      statusBadge = Text(
        'В игре',
        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      );
    }

    final scoreColor = player.score < 0
        ? scheme.error
        : (isCurrentTurn ? scheme.primary : scheme.onSurface);

    final progressColor = inBarrel && player.barrelProtected
        ? tavern.barrelSafe
        : (inBarrel ? scheme.error : scheme.primary);

    return Opacity(
      opacity: (!player.entered && !isCurrentTurn) ? 0.84 : 1.0,
      child: Material(
        color: isCurrentTurn ? tavern.surfaceActive : scheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          onLongPress: onEdit,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isCurrentTurn ? scheme.primary : scheme.outline,
                width: isCurrentTurn ? 1.6 : 1,
              ),
              boxShadow: isCurrentTurn
                  ? [
                      BoxShadow(
                        color: scheme.primary.withAlpha(42),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: isCurrentTurn
                            ? scheme.primary
                            : scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      alignment: Alignment.center,
                      child: isCurrentTurn
                          ? Icon(
                              Icons.casino_outlined,
                              size: 17,
                              color: scheme.onPrimary,
                            )
                          : Text(
                              '$orderNumber',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  player.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isCurrentTurn
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isCurrentTurn) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tavern.accentSoft,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'ХОДИТ',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          statusBadge,
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      player.entered ? '${player.score}' : '—',
                      style: TextStyle(
                        fontSize: 28,
                        height: 1.0,
                        fontWeight: FontWeight.w800,
                        color: scoreColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Править вручную',
                      onPressed: onEdit,
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ScoreProgressTrack(
                  progress: progress,
                  fillColor: progressColor,
                  trackColor: tavern.trackBackground,
                  barrelZoneColor: tavern.trackBarrelZone,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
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

class _ScoreProgressTrack extends StatelessWidget {
  const _ScoreProgressTrack({
    required this.progress,
    required this.fillColor,
    required this.trackColor,
    required this.barrelZoneColor,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final Color barrelZoneColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 6,
            width: width,
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: trackColor)),
                Positioned(
                  left: width * 0.2,
                  width: width * 0.1,
                  top: 0,
                  bottom: 0,
                  child: ColoredBox(color: barrelZoneColor),
                ),
                Positioned(
                  left: width * 0.7,
                  width: width * 0.1,
                  top: 0,
                  bottom: 0,
                  child: ColoredBox(color: barrelZoneColor),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: width * progress,
                  height: 6,
                  decoration: BoxDecoration(
                    color: fillColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
