import 'package:flutter/material.dart';

import '../../engine/formatter.dart';
import '../../engine/models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';
import 'tavern_decorations.dart';

class ScoreSheetResult {
  const ScoreSheetResult.score(this.points) : isSkip = false;
  const ScoreSheetResult.skip()
      : points = 0,
        isSkip = true;

  final int points;
  final bool isSkip;
}

Future<ScoreSheetResult?> showScoreInputSheet(
  BuildContext context, {
  required GameController controller,
  required PlayerState targetPlayer,
  required PlayerState scheduledPlayer,
}) {
  final tavern = TavernColors.of(context);
  return showModalBottomSheet<ScoreSheetResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tavern.drawerBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (context) => _ScoreInputSheet(
      controller: controller,
      targetPlayer: targetPlayer,
      scheduledPlayer: scheduledPlayer,
    ),
  );
}

class _QuickPreset {
  const _QuickPreset({
    required this.label,
    required this.value,
    this.isExact = false,
    this.highlight = false,
  });

  final String label;
  final int value;
  final bool isExact;
  final bool highlight;
}

class _ScoreInputSheet extends StatefulWidget {
  const _ScoreInputSheet({
    required this.controller,
    required this.targetPlayer,
    required this.scheduledPlayer,
  });

  final GameController controller;
  final PlayerState targetPlayer;
  final PlayerState scheduledPlayer;

  @override
  State<_ScoreInputSheet> createState() => _ScoreInputSheetState();
}

class _ScoreInputSheetState extends State<_ScoreInputSheet> {
  String _inputText = '';

  bool get _isOutOfTurn => widget.targetPlayer.id != widget.scheduledPlayer.id;

  void _onDigit(String digit) {
    if (_inputText.length >= 4) return;
    TavernHaptics.keyTap();
    setState(() {
      _inputText = _inputText == '0' ? digit : '$_inputText$digit';
    });
  }

  void _onBackspace() {
    if (_inputText.isEmpty) return;
    TavernHaptics.keyTap();
    setState(() {
      _inputText = _inputText.substring(0, _inputText.length - 1);
    });
  }

  void _onClear() {
    if (_inputText.isEmpty) return;
    TavernHaptics.keyTap();
    setState(() => _inputText = '');
  }

  void _onPreset(_QuickPreset preset) {
    TavernHaptics.keyTap();
    if (preset.isExact) {
      setState(() => _inputText = '${preset.value}');
      return;
    }
    final current = int.tryParse(_inputText) ?? 0;
    final next = current + preset.value;
    if (next > 2000) return;
    setState(() => _inputText = '$next');
  }

  List<_QuickPreset> _buildPresets() {
    final p = widget.targetPlayer;
    if (!p.entered) {
      return const [
        _QuickPreset(
          label: 'Вход 100',
          value: 100,
          isExact: true,
          highlight: true,
        ),
        _QuickPreset(label: '+50', value: 50),
        _QuickPreset(label: '+100', value: 100),
        _QuickPreset(label: '+150', value: 150),
      ];
    }
    if (p.inBarrelZone && p.minPointsToExitBarrel != null) {
      final minExit = p.minPointsToExitBarrel!;
      return [
        _QuickPreset(
          label: 'Выход $minExit',
          value: minExit,
          isExact: true,
          highlight: true,
        ),
        const _QuickPreset(label: '+50', value: 50),
        const _QuickPreset(label: '+100', value: 100),
        const _QuickPreset(label: '+150', value: 150),
      ];
    }
    if (p.score >= 800 && p.score < 1000) {
      final toWin = 1000 - p.score;
      return [
        _QuickPreset(
          label: '🏆 $toWin',
          value: toWin,
          isExact: true,
          highlight: true,
        ),
        const _QuickPreset(label: '+50', value: 50),
        const _QuickPreset(label: '+100', value: 100),
        const _QuickPreset(label: '+150', value: 150),
      ];
    }
    return const [
      _QuickPreset(label: '+50', value: 50),
      _QuickPreset(label: '+100', value: 100),
      _QuickPreset(label: '+150', value: 150),
      _QuickPreset(label: '+200', value: 200),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tavern = TavernColors.of(context);
    final p = widget.targetPlayer;
    final parsed = int.tryParse(_inputText);
    final preview =
        parsed == null ? null : widget.controller.previewScore(parsed);
    final canSubmit = _inputText.isNotEmpty && (preview?.isValid ?? false);
    final presets = _buildPresets();

    String helperText;
    Color helperColor = scheme.onSurfaceVariant;
    if (_inputText.isEmpty) {
      if (!p.entered) {
        helperText = 'Нужно минимум 100 для входа в игру';
      } else if (p.inBarrelZone) {
        helperText =
            'В бочке (${p.score}): нужен бросок от ${p.minPointsToExitBarrel} до ${p.barrelExitThreshold}';
      } else {
        helperText = 'До победы осталось ${1000 - p.score}';
      }
    } else if (preview != null) {
      if (preview.isValid && preview.outcome != null) {
        helperText = TurnFormatter.formatHeadline(preview.outcome!);
        helperColor = scheme.primary;
      } else {
        helperText = preview.errorMessage ?? 'Некорректный ход';
        helperColor = scheme.error;
      }
    } else {
      helperText = '';
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withAlpha(100),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (_isOutOfTurn)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: tavern.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: scheme.primary.withAlpha(110)),
                ),
                child: Text(
                  'Вне очереди · сейчас ходит ${widget.scheduledPlayer.name}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              p.entered ? '(${p.score})' : '(не в игре)',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          helperText,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: helperColor,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _inputText.isEmpty ? '0' : _inputText,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: _inputText.isEmpty
                          ? scheme.onSurfaceVariant.withAlpha(120)
                          : scheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < presets.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: Material(
                        color: presets[i].highlight
                            ? tavern.accentSoft
                            : scheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _onPreset(presets[i]),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: presets[i].highlight
                                    ? scheme.primary
                                    : scheme.outline,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              presets[i].label,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: presets[i].highlight
                                    ? scheme.primary
                                    : scheme.onSurface,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            _buildKeypadGrid(scheme, tavern),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        TavernHaptics.light();
                        Navigator.of(context)
                            .pop(const ScoreSheetResult.skip());
                      },
                      child: const Text('Пропуск'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: canSubmit
                          ? () {
                              TavernHaptics.submit();
                              Navigator.of(context)
                                  .pop(ScoreSheetResult.score(parsed!));
                            }
                          : null,
                      child: const Text('Записать'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypadGrid(ColorScheme scheme, TavernColors tavern) {
    Widget keyButton(String label, VoidCallback onTap, {bool subtle = false}) {
      return Expanded(
        child: SizedBox(
          height: 48,
          child: Material(
            color: subtle ? tavern.keySubtleBackground : tavern.keyBackground,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: subtle ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            keyButton('1', () => _onDigit('1')),
            const SizedBox(width: 6),
            keyButton('2', () => _onDigit('2')),
            const SizedBox(width: 6),
            keyButton('3', () => _onDigit('3')),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            keyButton('4', () => _onDigit('4')),
            const SizedBox(width: 6),
            keyButton('5', () => _onDigit('5')),
            const SizedBox(width: 6),
            keyButton('6', () => _onDigit('6')),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            keyButton('7', () => _onDigit('7')),
            const SizedBox(width: 6),
            keyButton('8', () => _onDigit('8')),
            const SizedBox(width: 6),
            keyButton('9', () => _onDigit('9')),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            keyButton('C', _onClear, subtle: true),
            const SizedBox(width: 6),
            keyButton('0', () => _onDigit('0')),
            const SizedBox(width: 6),
            keyButton('⌫', _onBackspace, subtle: true),
          ],
        ),
      ],
    );
  }
}
