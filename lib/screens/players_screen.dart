import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers.dart';

/// 選手一覧タブ
class PlayersScreen extends ConsumerWidget {
  const PlayersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playersAsync = ref.watch(playersProvider);

    return Scaffold(
      body: playersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('読み込みに失敗しました: $e')),
        data: (players) {
          if (players.isEmpty) {
            return const Center(
              child: Text('右下の + ボタンから選手を登録してください'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: players.length,
            itemBuilder: (context, index) {
              final player = players[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: player.photoBytes == null
                      ? null
                      : MemoryImage(player.photoBytes!),
                  child: player.photoBytes != null
                      ? null
                      : Text(player.uniformNumber.isEmpty
                          ? player.name.characters.first
                          : player.uniformNumber),
                ),
                title: Text(player.name),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: '編集',
                  onPressed: () =>
                      context.push('/players/${player.id}/edit', extra: player),
                ),
                onTap: () =>
                    context.push('/players/${player.id}', extra: player),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'addPlayer',
        onPressed: () => context.push('/players/new'),
        tooltip: '選手を追加',
        child: const Icon(Icons.person_add),
      ),
    );
  }
}
