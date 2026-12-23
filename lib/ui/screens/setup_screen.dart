import 'package:flutter/material.dart';

import '../../engine/models.dart';
import '../../engine/rules_engine.dart';
import '../../state/game_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/tavern_decorations.dart';
import 'game_screen.dart';

class _EditablePlayer {
  _EditablePlayer({required this.id, required String name})
      : controller = TextEditingController(text: name);

  final String id;
  final TextEditingController controller;

  void dispose() => controller.dispose();
}

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _tableTitleController;
  final List<_EditablePlayer> _players = [];
  late bool _samosvalEnabled;
  late bool _requireMultipleOf5;
  int _nextId = 1;

  @override
  void initState() {
    super.initState();
    _tableTitleController = TextEditingController();
    final prefs = widget.controller.preferences;
    _samosvalEnabled = prefs.lastRules.samosvalEnabled;
    _requireMultipleOf5 = prefs.lastRules.requireMultipleOf5;

    if (prefs.lastRoster.length >= RulesEngine.minPlayers &&
        prefs.lastRoster.length <= RulesEngine.maxPlayers) {
      for (final p in prefs.lastRoster) {
        _players.add(_EditablePlayer(id: 'p${_nextId++}', name: p.name));
      }
    } else {
      for (var i = 1; i <= 6; i++) {
        _players.add(_EditablePlayer(id: 'p${_nextId++}', name: 'Игрок $i'));
      }
    }
  }

  @override
  void dispose() {
    _tableTitleController.dispose();
    for (final p in _players) {
      p.dispose();
    }
    super.dispose();
  }

  void _addPlayer() {
    if (_players.length >= RulesEngine.maxPlayers) return;
    TavernHaptics.keyTap();
    setState(() {
      _players.add(
        _EditablePlayer(
          id: 'p${_nextId++}',
          name: 'Игрок ${_players.length + 1}',
        ),
      );
    });
  }

  void _removePlayer(int index) {
    if (_players.length <= RulesEngine.minPlayers) return;
    TavernHaptics.keyTap();
    setState(() {
      final removed = _players.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _startGame() async {
    TavernHaptics.submit();
    final roster = <PlayerConfig>[];
    for (var i = 0; i < _players.length; i++) {
      final raw = _players[i].controller.text.trim();
      roster.add(
        PlayerConfig(
          id: _players[i].id,
          name: raw.isEmpty ? 'Игрок ${i + 1}' : raw,
        ),
      );
    }

    await widget.controller.startNewGame(
      title: _tableTitleController.text,
      players: roster,
      rules: RulesConfig(
        samosvalEnabled: _samosvalEnabled,
        requireMultipleOf5: _requireMultipleOf5,
      ),
    );

    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tavern = TavernColors.of(context);
    final canAdd = _players.length < RulesEngine.maxPlayers;
    final canRemove = _players.length > RulesEngine.minPlayers;

    return TavernBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'Новый стол (${_players.length})',
            style: AppTheme.displayHeadingStyle.copyWith(fontSize: 20),
          ),
          actions: [
            if (canAdd)
              TextButton.icon(
                onPressed: _addPlayer,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Добавить'),
              ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: TextField(
                controller: _tableTitleController,
                maxLength: 32,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Название стола',
                  hintText: 'Например: На даче, Пятница, Семейный…',
                  helperText: 'Если оставить пустым, поставится дата',
                  counterText: '',
                  filled: true,
                  fillColor: scheme.surface,
                  prefixIcon:
                      Icon(Icons.table_restaurant_outlined, color: scheme.primary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: scheme.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: scheme.outline),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Перетаскивайте игроков за ручку слева — это порядок хода по кругу.',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                buildDefaultDragHandles: false,
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                itemCount: _players.length,
                onReorderItem: (oldIndex, newIndex) {
                  TavernHaptics.keyTap();
                  setState(() {
                    final item = _players.removeAt(oldIndex);
                    _players.insert(newIndex, item);
                  });
                },
                itemBuilder: (context, index) {
                  final item = _players[index];
                  return Padding(
                    key: ValueKey(item.id),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: scheme.outline),
                      ),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.drag_indicator,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 22,
                            child: Text(
                              '${index + 1}.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: item.controller,
                              maxLength: 20,
                              decoration: InputDecoration(
                                hintText: 'Игрок ${index + 1}',
                                border: InputBorder.none,
                                counterText: '',
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Удалить',
                            onPressed:
                                canRemove ? () => _removePlayer(index) : null,
                            icon: const Icon(Icons.close, size: 20),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Material(
              color: tavern.drawerBackground,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: scheme.outline)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Самосвал (555 → 0)'),
                        subtitle: const Text(
                          'Обнуляет очки при попадании на 555',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: _samosvalEnabled,
                        onChanged: (v) {
                          TavernHaptics.keyTap();
                          setState(() => _samosvalEnabled = v);
                        },
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Только очки, кратные 5'),
                        value: _requireMultipleOf5,
                        onChanged: (v) {
                          TavernHaptics.keyTap();
                          setState(() => _requireMultipleOf5 = v);
                        },
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: _startGame,
                          child: const Text('Начать партию'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
