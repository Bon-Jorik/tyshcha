import 'package:flutter/material.dart';

import '../../engine/models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/manual_edit_dialog.dart';
import '../widgets/score_numpad.dart';
import '../widgets/tavern_decorations.dart';
import 'history_screen.dart';
import 'rules_screen.dart';
import 'setup_screen.dart';
import 'tables_screen.dart';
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

    TavernHaptics.light();
    widget.controller.selectPlayer(targetPlayer.id);
    final result = await showScoreInputSheet(
      context,
      controller: widget.controller,
      targetPlayer: targetPlayer,
      scheduledPlayer: state.currentPlayer,
    );
    if (!mounted) return;

    if (result == null) {
      widget.controller.selectPlayer(state.currentPlayer.id);
      return;
    }

    if (result.isSkip) {
      TavernHaptics.light();
      await widget.controller.submitSkip();
      return;
    }

    final turnResult = await widget.controller.submitScore(result.points);
    if (!mounted) return;
    if (turnResult.outcome?.wasWin ?? false) {
      TavernHaptics.heavy();
      await _openVictory();
    } else if (turnResult.isValid) {
      TavernHaptics.submit();
    }
  }

  Future<void> _quickSkipCurrent() async {
    final state = widget.controller.gameState;
    if (state == null || state.isFinished) return;
    TavernHaptics.light();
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
    TavernHaptics.light();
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
      TavernHaptics.heavy();
      await _openVictory();
    } else if (result.isValid) {
      TavernHaptics.submit();
    }
  }

  Future<void> _renameCurrentTable() async {
    final current = widget.controller.session;
    if (current == null) return;
    final textController = TextEditingController(text: current.title);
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
      await widget.controller.renameSession(current.id, newName);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final session = widget.controller.session;
        final state = widget.controller.gameState;
        if (session == null || state == null) {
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
              title: GestureDetector(
                onTap: _renameCurrentTable,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      style: AppTheme.displayHeadingStyle.copyWith(fontSize: 19),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      state.isFinished
                          ? 'Архив · победил ${state.winner?.name ?? ''}'
                          : 'Ходов: ${state.history.length} · нажми для имени',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Отменить ход',
                  onPressed: widget.controller.canUndo
                      ? () {
                          TavernHaptics.light();
                          widget.controller.undo();
                        }
                      : null,
                  icon: const Icon(Icons.undo),
                ),
                IconButton(
                  tooltip: 'Вернуть ход',
                  onPressed: widget.controller.canRedo
                      ? () {
                          TavernHaptics.light();
                          widget.controller.redo();
                        }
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
                      case 'tables':
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                TablesScreen(controller: widget.controller),
                          ),
                        );
                      case 'rename':
                        _renameCurrentTable();
                      case 'rules':
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RulesScreen(),
                          ),
                        );
                      case 'theme':
                        TavernHaptics.light();
                        widget.controller.toggleTheme();
                      case 'wakelock':
                        TavernHaptics.light();
                        widget.controller.toggleKeepScreenOn();
                      case 'new_game':
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SetupScreen(controller: widget.controller),
                          ),
                        );
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'tables',
                      child: Text('Столы и архив'),
                    ),
                    const PopupMenuItem(
                      value: 'rename',
                      child: Text('Переименовать стол'),
                    ),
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
                      child: Text('Новый стол'),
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
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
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
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: tavern.cardTopBevel),
                        ),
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
                  ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    itemCount: state.players.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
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
                        ? Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 52,
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      TavernHaptics.submit();
                                      await widget.controller
                                          .startRematch(rotateStarter: true);
                                    },
                                    icon: const Icon(Icons.replay, size: 19),
                                    label: const Text('Реванш'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 52,
                                  child: FilledButton.icon(
                                    onPressed: _openVictory,
                                    icon: const Icon(Icons.emoji_events),
                                    label: Text(
                                      'Итоги: ${state.winner?.name ?? ''}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
      statusBadge = _badge(
        text: '🏆 Победитель',
        bg: scheme.primary,
        fg: scheme.onPrimary,
      );
    } else if (!player.entered) {
      statusBadge = _badge(
        text: 'Вход 100+',
        bg: scheme.surfaceContainerHigh,
        fg: scheme.onSurfaceVariant,
      );
    } else if (inBarrel && player.barrelProtected) {
      statusBadge = _badge(
        leading: BarrelIcon(protected: true, color: tavern.barrelSafe),
        text: 'В бочке · выход ≥${player.minPointsToExitBarrel}',
        bg: tavern.barrelSafeBg,
        fg: tavern.barrelSafe,
      );
    } else if (inBarrel && !player.barrelProtected) {
      statusBadge = _badge(
        leading: BarrelIcon(protected: false, color: scheme.error),
        text: 'Бочка без защиты · ≥${player.minPointsToExitBarrel}',
        bg: tavern.dangerBg,
        fg: scheme.error,
      );
    } else if (player.score >= 800) {
      statusBadge = _badge(
        text: 'До победы: ${1000 - player.score}',
        bg: tavern.accentSoft,
        fg: scheme.primary,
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
      opacity: (!player.entered && !isCurrentTurn) ? 0.88 : 1.0,
      child: ForgedCornerFrame(
        showCorners: isCurrentTurn || isWinner,
        claspSize: 30,
        protrusion: 3.0,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isCurrentTurn
                  ? [tavern.cardActiveTop, tavern.cardActiveBottom]
                  : [tavern.cardTop, tavern.cardBottom],
            ),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: (isCurrentTurn || isWinner)
                  ? scheme.primary
                  : scheme.outline,
              width: (isCurrentTurn || isWinner) ? 1.4 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isCurrentTurn
                    ? tavern.cardActiveShadow
                    : tavern.cardShadow,
                blurRadius: isCurrentTurn ? 18 : 10,
                offset: Offset(0, isCurrentTurn ? 7 : 4),
              ),
              if (isCurrentTurn)
                BoxShadow(
                  color: scheme.primary.withAlpha(36),
                  blurRadius: 16,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: onTap,
              onLongPress: onEdit,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: tavern.cardTopBevel)),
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
        ),
      ),
    );
  }

  Widget _badge({
    Widget? leading,
    required String text,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            leading,
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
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
