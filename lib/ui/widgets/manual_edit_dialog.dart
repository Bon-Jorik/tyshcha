import 'package:flutter/material.dart';

import '../../engine/models.dart';

class ManualEditResult {
  const ManualEditResult({
    required this.name,
    required this.score,
    required this.entered,
    required this.barrelProtected,
  });

  final String name;
  final int score;
  final bool entered;
  final bool barrelProtected;
}

Future<ManualEditResult?> showManualEditDialog(
  BuildContext context, {
  required PlayerState player,
}) {
  return showDialog<ManualEditResult>(
    context: context,
    builder: (context) => _ManualEditDialog(player: player),
  );
}

class _ManualEditDialog extends StatefulWidget {
  const _ManualEditDialog({required this.player});

  final PlayerState player;

  @override
  State<_ManualEditDialog> createState() => _ManualEditDialogState();
}

class _ManualEditDialogState extends State<_ManualEditDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _scoreController;
  late bool _entered;
  late bool _barrelProtected;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.player.name);
    _scoreController = TextEditingController(text: '${widget.player.score}');
    _entered = widget.player.entered;
    _barrelProtected = widget.player.barrelProtected;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _scoreController.dispose();
    super.dispose();
  }

  int? get _parsedScore => int.tryParse(_scoreController.text.trim());

  bool get _canHaveBarrelProtection {
    final score = _parsedScore;
    if (!_entered || score == null) return false;
    return PlayerState.isScoreInBarrelZone(score);
  }

  void _onScoreChanged(String raw) {
    final parsed = int.tryParse(raw.trim());
    setState(() {
      _error = null;
      if (parsed != null) {
        if (parsed != 0 && !_entered) {
          _entered = true;
        }
        _barrelProtected =
            _entered && PlayerState.isScoreInBarrelZone(parsed);
      } else {
        _barrelProtected = false;
      }
    });
  }

  void _submit() {
    final parsed = _parsedScore;
    if (parsed == null) {
      setState(() => _error = 'Введите целое число (можно с минусом)');
      return;
    }

    Navigator.of(context).pop(
      ManualEditResult(
        name: _nameController.text.trim().isEmpty
            ? widget.player.name
            : _nameController.text.trim(),
        score: _entered ? parsed : 0,
        entered: _entered,
        barrelProtected: _canHaveBarrelProtection && _barrelProtected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canProtect = _canHaveBarrelProtection;

    return AlertDialog(
      title: const Text('Ручная правка'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Обгон и «Самосвал» не запускаются — только исправление счёта и статуса.',
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              maxLength: 20,
              decoration: const InputDecoration(
                labelText: 'Имя игрока',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _scoreController,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              onChanged: _onScoreChanged,
              decoration: InputDecoration(
                labelText: 'Счёт',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _entered,
              title: const Text('Игрок вошёл в игру'),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _entered = value;
                  if (!_entered) {
                    _scoreController.text = '0';
                    _barrelProtected = false;
                  } else {
                    final parsed = _parsedScore;
                    _barrelProtected = parsed != null &&
                        PlayerState.isScoreInBarrelZone(parsed);
                  }
                });
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: canProtect && _barrelProtected,
              title: const Text('Защита в бочке (200–299 / 700–799)'),
              subtitle: Text(
                canProtect
                    ? 'Снимите галочку, если игрока скинули в бочку обгоном'
                    : 'Доступна только при счёте 200–299 или 700–799',
                style: const TextStyle(fontSize: 12),
              ),
              onChanged: canProtect
                  ? (value) {
                      if (value != null) {
                        setState(() => _barrelProtected = value);
                      }
                    }
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
