import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/at_bat.dart';
import '../models/enums.dart';
import '../providers.dart';
import '../widgets/field_diagram.dart';

/// 打席入力画面。1画面で「選手 → イニング → 結果 → 打球種類 →
/// フィールド図タップで位置 → 打点/得点/盗塁」を入力し、
/// 「保存して次へ」で連続入力できる。
/// [existing] を渡すと編集モードになる。
class AtBatInputScreen extends ConsumerStatefulWidget {
  const AtBatInputScreen({super.key, required this.gameId, this.existing});

  final String gameId;
  final AtBat? existing;

  @override
  ConsumerState<AtBatInputScreen> createState() => _AtBatInputScreenState();
}

class _AtBatInputScreenState extends ConsumerState<AtBatInputScreen> {
  String? _playerId;
  int _inning = 1;
  AtBatResult? _result;
  BattedBallType? _battedBallType;
  Offset? _ballPosition;
  int _rbi = 0;
  bool _scored = false;
  int _stolenBases = 0;
  bool _isSaving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _playerId = e.playerId;
      _inning = e.inning;
      _result = e.result;
      _battedBallType = e.battedBallType;
      _ballPosition =
          e.hasBallPosition ? Offset(e.ballX!, e.ballY!) : null;
      _rbi = e.rbi;
      _scored = e.scored;
      _stolenBases = e.stolenBases;
    }
  }

  Future<bool> _save() async {
    final playerId = _playerId;
    final result = _result;
    if (playerId == null) {
      _showMessage('選手を選択してください');
      return false;
    }
    if (result == null) {
      _showMessage('打席結果を選択してください');
      return false;
    }
    final teamId = ref.read(teamIdProvider).value;
    if (teamId == null) return false;

    setState(() => _isSaving = true);
    final hasBall = result.hasBattedBall;
    final atBat = AtBat(
      id: widget.existing?.id ?? '',
      gameId: widget.gameId,
      playerId: playerId,
      inning: _inning,
      result: result,
      rbi: _rbi,
      scored: _scored,
      stolenBases: _stolenBases,
      battedBallType: hasBall ? _battedBallType : null,
      ballX: hasBall ? _ballPosition?.dx : null,
      ballY: hasBall ? _ballPosition?.dy : null,
      createdAt: widget.existing?.createdAt,
    );
    try {
      final repo = ref.read(teamRepositoryProvider);
      if (_isEdit) {
        await repo.updateAtBat(teamId, atBat);
      } else {
        await repo.addAtBat(teamId, atBat);
      }
      return true;
    } catch (e) {
      _showMessage('保存に失敗しました');
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveAndClose() async {
    if (await _save() && mounted) context.pop();
  }

  Future<void> _saveAndNext() async {
    if (await _save() && mounted) {
      // 選手と結果関連をリセットし、イニングは維持して連続入力
      setState(() {
        _playerId = null;
        _result = null;
        _battedBallType = null;
        _ballPosition = null;
        _rbi = 0;
        _scored = false;
        _stolenBases = 0;
      });
      _showMessage('保存しました。次の打席を入力できます');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(message), duration: const Duration(seconds: 1)));
  }

  @override
  Widget build(BuildContext context) {
    final players =
        (ref.watch(playersProvider).value ?? []).where((p) => p.isActive);
    final showBattedBall = _result?.hasBattedBall ?? true;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? '打席編集' : '打席入力')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 選手(key で「保存して次へ」時のリセットを反映させる)
          DropdownButtonFormField<String>(
            key: ValueKey(_playerId),
            initialValue: _playerId,
            decoration: const InputDecoration(
              labelText: '選手 *',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final p in players)
                DropdownMenuItem(value: p.id, child: Text(p.displayName)),
            ],
            onChanged: (v) => setState(() => _playerId = v),
          ),
          const SizedBox(height: 16),

          // イニング
          _SectionLabel('イニング'),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 1; i <= 9; i++)
                ChoiceChip(
                  label: Text('$i'),
                  selected: _inning == i,
                  onSelected: (_) => setState(() => _inning = i),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // 打席結果
          _SectionLabel('打席結果 *'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final result in AtBatResult.values)
                ChoiceChip(
                  label: Text(result.label),
                  selected: _result == result,
                  selectedColor: result.isHit
                      ? Colors.redAccent.withValues(alpha: 0.3)
                      : null,
                  onSelected: (_) => setState(() {
                    _result = result;
                    if (!result.hasBattedBall) {
                      _battedBallType = null;
                      _ballPosition = null;
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // 打球種類・打球位置(打球が発生する結果のみ)
          if (showBattedBall) ...[
            _SectionLabel('打球種類'),
            Wrap(
              spacing: 8,
              children: [
                for (final type in BattedBallType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _battedBallType == type,
                    onSelected: (selected) => setState(
                        () => _battedBallType = selected ? type : null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _SectionLabel('打球位置(フィールドをタップ)'),
                const Spacer(),
                if (_ballPosition != null)
                  TextButton(
                    onPressed: () => setState(() => _ballPosition = null),
                    child: const Text('クリア'),
                  ),
              ],
            ),
            FieldDiagram(
              marker: _ballPosition,
              onTap: (position) => setState(() => _ballPosition = position),
            ),
            const SizedBox(height: 16),
          ],

          // 打点・得点・盗塁
          _SectionLabel('打点'),
          _Stepper(
            value: _rbi,
            max: 4,
            onChanged: (v) => setState(() => _rbi = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('この打者が得点した(ホームイン)'),
            value: _scored,
            onChanged: (v) => setState(() => _scored = v),
          ),
          _SectionLabel('盗塁'),
          _Stepper(
            value: _stolenBases,
            max: 3,
            onChanged: (v) => setState(() => _stolenBases = v),
          ),
          const SizedBox(height: 24),

          // 保存ボタン
          if (_isEdit)
            FilledButton(
              onPressed: _isSaving ? null : _saveAndClose,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              child: const Text('保存'),
            )
          else ...[
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveAndNext,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              icon: const Icon(Icons.navigate_next),
              label: const Text('保存して次の打席へ'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _isSaving ? null : _saveAndClose,
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              child: const Text('保存して終了'),
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.outlined(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 48,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton.outlined(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
