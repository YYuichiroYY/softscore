import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/enums.dart';
import '../models/game.dart';
import '../providers.dart';

/// 試合の登録・編集画面。[game] が null なら新規登録。
class GameEditScreen extends ConsumerStatefulWidget {
  const GameEditScreen({super.key, this.game});

  final Game? game;

  @override
  ConsumerState<GameEditScreen> createState() => _GameEditScreenState();
}

class _GameEditScreenState extends ConsumerState<GameEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _opponentController =
      TextEditingController(text: widget.game?.opponent ?? '');
  late final _locationController =
      TextEditingController(text: widget.game?.location ?? '');
  late final _scoreForController = TextEditingController(
      text: widget.game?.scoreFor?.toString() ?? '');
  late final _scoreAgainstController = TextEditingController(
      text: widget.game?.scoreAgainst?.toString() ?? '');
  late final _memoController =
      TextEditingController(text: widget.game?.memo ?? '');
  late DateTime _date = widget.game?.date ?? DateTime.now();
  late GameType _gameType = widget.game?.gameType ?? GameType.practice;
  bool _isSaving = false;

  bool get _isNew => widget.game == null;

  @override
  void dispose() {
    _opponentController.dispose();
    _locationController.dispose();
    _scoreForController.dispose();
    _scoreAgainstController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final teamId = ref.read(teamIdProvider).value;
    if (teamId == null) return;
    setState(() => _isSaving = true);
    final repo = ref.read(teamRepositoryProvider);
    try {
      final game = Game(
        id: widget.game?.id ?? '',
        date: _date,
        opponent: _opponentController.text.trim(),
        gameType: _gameType,
        location: _locationController.text.trim(),
        scoreFor: int.tryParse(_scoreForController.text),
        scoreAgainst: int.tryParse(_scoreAgainstController.text),
        memo: _memoController.text.trim(),
      );
      if (_isNew) {
        await repo.addGame(teamId, game);
      } else {
        await repo.updateGame(teamId, game);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存に失敗しました')),
        );
      }
    }
  }

  Future<void> _delete() async {
    final game = widget.game;
    final teamId = ref.read(teamIdProvider).value;
    if (game == null || teamId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('試合を削除'),
        content: const Text('この試合の打席記録もすべて削除されます。よろしいですか?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isSaving = true);
    await ref.read(teamRepositoryProvider).deleteGame(teamId, game.id);
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? '試合登録' : '試合編集'),
        actions: [
          if (!_isNew)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '削除',
              onPressed: _isSaving ? null : _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 日付
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: '試合日 *',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(DateFormat('yyyy/M/d(E)', 'ja').format(_date)),
              ),
            ),
            const SizedBox(height: 16),
            // 試合種別
            SegmentedButton<GameType>(
              segments: [
                for (final type in GameType.values)
                  ButtonSegment(value: type, label: Text(type.label)),
              ],
              selected: {_gameType},
              onSelectionChanged: (selection) =>
                  setState(() => _gameType = selection.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _opponentController,
              decoration: const InputDecoration(
                labelText: '対戦相手 *',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '対戦相手を入力してください' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: '場所',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _scoreForController,
                    decoration: const InputDecoration(
                      labelText: '自チーム得点',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('-', style: TextStyle(fontSize: 20)),
                ),
                Expanded(
                  child: TextFormField(
                    controller: _scoreAgainstController,
                    decoration: const InputDecoration(
                      labelText: '相手得点',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _memoController,
              decoration: const InputDecoration(
                labelText: 'メモ',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isNew ? '登録' : '保存'),
            ),
          ],
        ),
      ),
    );
  }
}
