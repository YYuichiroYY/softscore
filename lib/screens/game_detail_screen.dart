import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/at_bat.dart';
import '../models/player.dart';
import '../providers.dart';

/// 試合詳細画面。イニングごとに打席記録を一覧表示する。
class GameDetailScreen extends ConsumerWidget {
  const GameDetailScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider).value ?? [];
    final game = games.where((g) => g.id == gameId).firstOrNull;
    final atBatsAsync = ref.watch(gameAtBatsProvider(gameId));
    final players = ref.watch(playersProvider).value ?? [];
    final playerMap = {for (final p in players) p.id: p};

    if (game == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('vs ${game.opponent}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: '試合情報を編集',
            onPressed: () => context.push('/games/$gameId/edit', extra: game),
          ),
        ],
      ),
      body: atBatsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('読み込みに失敗しました: $e')),
        data: (atBats) {
          // イニングごとにグループ化
          final byInning = <int, List<AtBat>>{};
          for (final atBat in atBats) {
            byInning.putIfAbsent(atBat.inning, () => []).add(atBat);
          }
          final innings = byInning.keys.toList()..sort();

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              // 試合情報ヘッダー
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        game.gameType.label,
                        DateFormat('yyyy/M/d(E)', 'ja').format(game.date),
                        if (game.location.isNotEmpty) game.location,
                      ].join('  '),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (game.scoreLabel.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${game.scoreLabel}  ${game.resultLabel ?? ''}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    if (game.memo.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(game.memo,
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (atBats.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('右下の + ボタンから打席結果を入力してください')),
                ),
              for (final inning in innings) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text('$inning 回',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(
                              color: Theme.of(context).colorScheme.primary)),
                ),
                ...byInning[inning]!.map(
                  (atBat) => _AtBatTile(
                    atBat: atBat,
                    player: playerMap[atBat.playerId],
                    gameId: gameId,
                  ),
                ),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'addAtBat',
        onPressed: () => context.push('/games/$gameId/input'),
        icon: const Icon(Icons.add),
        label: const Text('打席入力'),
      ),
    );
  }
}

class _AtBatTile extends ConsumerWidget {
  const _AtBatTile({
    required this.atBat,
    required this.player,
    required this.gameId,
  });

  final AtBat atBat;
  final Player? player;
  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = atBat.result;
    final detail = <String>[
      if (atBat.battedBallType != null) atBat.battedBallType!.label,
      if (atBat.rbi > 0) '打点${atBat.rbi}',
      if (atBat.scored) '得点',
      if (atBat.stolenBases > 0) '盗塁${atBat.stolenBases}',
    ];

    return ListTile(
      dense: true,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: result.isHit
            ? Colors.redAccent
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Text(
          result.shortLabel,
          style: TextStyle(
            fontSize: 11,
            color: result.isHit
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      title: Text('${player?.displayName ?? '(削除された選手)'}  ${result.label}'),
      subtitle: detail.isEmpty ? null : Text(detail.join(' / ')),
      trailing: PopupMenuButton<String>(
        onSelected: (value) async {
          if (value == 'edit') {
            context.push('/games/$gameId/input', extra: atBat);
          } else if (value == 'delete') {
            final teamId = ref.read(teamIdProvider).value;
            if (teamId == null) return;
            await ref
                .read(teamRepositoryProvider)
                .deleteAtBat(teamId, atBat.id);
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'edit', child: Text('編集')),
          PopupMenuItem(value: 'delete', child: Text('削除')),
        ],
      ),
    );
  }
}
