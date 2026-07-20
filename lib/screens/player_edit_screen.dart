import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../models/player.dart';
import '../providers.dart';

/// 選手の登録・編集画面。[player] が null なら新規登録。
class PlayerEditScreen extends ConsumerStatefulWidget {
  const PlayerEditScreen({super.key, this.player});

  final Player? player;

  @override
  ConsumerState<PlayerEditScreen> createState() => _PlayerEditScreenState();
}

class _PlayerEditScreenState extends ConsumerState<PlayerEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController =
      TextEditingController(text: widget.player?.name ?? '');
  late final _numberController =
      TextEditingController(text: widget.player?.uniformNumber ?? '');
  late Uint8List? _photoBytes = widget.player?.photoBytes;
  bool _isSaving = false;

  bool get _isNew => widget.player == null;

  Future<void> _pickPhoto() async {
    try {
      // 背景表示用なので縦横 800px・品質 70% に圧縮して保存する
      // (Firestore の 1MiB/ドキュメント制限内に収めるため)
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 70,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 700 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('画像サイズが大きすぎます。別の画像を選んでください')),
          );
        }
        return;
      }
      setState(() => _photoBytes = bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('画像の読み込みに失敗しました')),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final teamId = ref.read(teamIdProvider).value;
    if (teamId == null) return;
    setState(() => _isSaving = true);
    final repo = ref.read(teamRepositoryProvider);
    try {
      final player = Player(
        id: widget.player?.id ?? '',
        name: _nameController.text.trim(),
        uniformNumber: _numberController.text.trim(),
        isActive: widget.player?.isActive ?? true,
        photoBytes: _photoBytes,
        createdAt: widget.player?.createdAt,
      );
      if (_isNew) {
        await repo.addPlayer(teamId, player);
      } else {
        await repo.updatePlayer(teamId, player);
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
    final player = widget.player;
    final teamId = ref.read(teamIdProvider).value;
    if (player == null || teamId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${player.name} を削除'),
        content: const Text('この選手の打席記録もすべて削除されます。よろしいですか?'),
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
    await ref.read(teamRepositoryProvider).deletePlayer(teamId, player.id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? '選手登録' : '選手編集'),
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
            // 選手写真(成績画面の背景に表示される)
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _isSaving ? null : _pickPhoto,
                    child: CircleAvatar(
                      radius: 48,
                      backgroundImage: _photoBytes == null
                          ? null
                          : MemoryImage(_photoBytes!),
                      child: _photoBytes == null
                          ? const Icon(Icons.add_a_photo, size: 32)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: _isSaving ? null : _pickPhoto,
                        icon: const Icon(Icons.photo_library, size: 18),
                        label: Text(_photoBytes == null ? '写真を選択' : '写真を変更'),
                      ),
                      if (_photoBytes != null)
                        TextButton.icon(
                          onPressed: _isSaving
                              ? null
                              : () => setState(() => _photoBytes = null),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('写真を削除'),
                        ),
                    ],
                  ),
                  Text(
                    '写真は選手別成績画面の背景に表示されます',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '選手名 *',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '選手名を入力してください' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _numberController,
              decoration: const InputDecoration(
                labelText: '背番号',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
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
