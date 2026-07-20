import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/batting_stats.dart';
import '../providers.dart';
import 'games_screen.dart';
import 'players_screen.dart';
import 'team_stats_screen.dart';

/// ホーム画面。BottomNavigationBar で 4 タブを切り替える。
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _index = 0;

  static const _titles = ['ホーム', '試合', '選手', '成績'];

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(teamProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? (team?.name ?? _titles[0]) : _titles[_index]),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'ログアウト',
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('ログアウト'),
                  content: const Text('ログアウトしますか?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('キャンセル'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('ログアウト'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(authRepositoryProvider).signOut();
              }
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: const [
          _HomeTab(),
          GamesScreen(),
          PlayersScreen(),
          TeamStatsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'ホーム'),
          NavigationDestination(icon: Icon(Icons.sports_baseball_outlined), selectedIcon: Icon(Icons.sports_baseball), label: '試合'),
          NavigationDestination(icon: Icon(Icons.people_outlined), selectedIcon: Icon(Icons.people), label: '選手'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: '成績'),
        ],
      ),
    );
  }
}

/// ホームタブ: チームのサマリーと直近の試合
class _HomeTab extends ConsumerWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider).value ?? [];
    final players = ref.watch(playersProvider).value ?? [];
    final atBats = ref.watch(allAtBatsProvider).value ?? [];
    final stats = BattingStats.fromAtBats(atBats);

    final wins = games.where((g) => g.resultLabel == '勝').length;
    final losses = games.where((g) => g.resultLabel == '負').length;
    final draws = games.where((g) => g.resultLabel == '分').length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _SummaryCard(
                label: '試合数', value: '${games.length}', icon: Icons.sports_baseball),
            const SizedBox(width: 12),
            _SummaryCard(label: '選手数', value: '${players.length}', icon: Icons.people),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _SummaryCard(label: '通算成績', value: '$wins勝$losses敗$draws分', icon: Icons.emoji_events),
            const SizedBox(width: 12),
            _SummaryCard(
                label: 'チーム打率',
                value: BattingStats.formatRate(stats.average),
                icon: Icons.bar_chart),
          ],
        ),
        const SizedBox(height: 24),
        Text('直近の試合', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (games.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text('まだ試合が登録されていません'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => context.push('/games/new'),
                    icon: const Icon(Icons.add),
                    label: const Text('試合を登録する'),
                  ),
                ],
              ),
            ),
          )
        else
          ...games.take(5).map(
                (game) => Card(
                  child: ListTile(
                    leading: _ResultBadge(label: game.resultLabel),
                    title: Text('vs ${game.opponent}'),
                    subtitle: Text(
                        '${DateFormat('M/d(E)', 'ja').format(game.date)}'
                        '${game.scoreLabel.isEmpty ? '' : '  ${game.scoreLabel}'}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/games/${game.id}'),
                  ),
                ),
              ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18,
                      color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 8),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultBadge extends StatelessWidget {
  const _ResultBadge({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = switch (label) {
      '勝' => Colors.redAccent,
      '負' => Colors.blueGrey,
      '分' => Colors.amber.shade700,
      _ => Colors.grey.shade400,
    };
    return CircleAvatar(
      radius: 18,
      backgroundColor: color,
      child: Text(label ?? '-',
          style: const TextStyle(color: Colors.white, fontSize: 14)),
    );
  }
}
