import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/enums.dart';
import '../providers.dart';

/// 試合一覧タブ
class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gamesAsync = ref.watch(gamesProvider);

    return Scaffold(
      body: gamesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('読み込みに失敗しました: $e')),
        data: (games) {
          if (games.isEmpty) {
            return const Center(
              child: Text('右下の + ボタンから試合を登録してください'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: games.length,
            itemBuilder: (context, index) {
              final game = games[index];
              final result = game.resultLabel;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: switch (result) {
                    '勝' => Colors.redAccent,
                    '負' => Colors.blueGrey,
                    '分' => Colors.amber.shade700,
                    _ => Colors.grey.shade400,
                  },
                  child: Text(result ?? '-',
                      style: const TextStyle(color: Colors.white)),
                ),
                title: Row(
                  children: [
                    Flexible(child: Text('vs ${game.opponent}')),
                    const SizedBox(width: 8),
                    _TypeBadge(gameType: game.gameType),
                  ],
                ),
                subtitle: Text([
                  DateFormat('yyyy/M/d(E)', 'ja').format(game.date),
                  if (game.location.isNotEmpty) game.location,
                  if (game.scoreLabel.isNotEmpty) game.scoreLabel,
                ].join('  ')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/games/${game.id}'),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'addGame',
        onPressed: () => context.push('/games/new'),
        tooltip: '試合を追加',
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// 公式 / 練習 のバッジ
class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.gameType});

  final GameType gameType;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isOfficial = gameType == GameType.official;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: isOfficial ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        gameType.shortLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isOfficial ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
