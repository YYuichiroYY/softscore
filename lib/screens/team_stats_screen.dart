import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/batting_stats.dart';
import '../models/player.dart';
import '../providers.dart';
import '../widgets/game_type_filter.dart';

/// チーム全員の打撃成績一覧タブ。列ヘッダーのタップで並べ替え。
class TeamStatsScreen extends ConsumerStatefulWidget {
  const TeamStatsScreen({super.key});

  @override
  ConsumerState<TeamStatsScreen> createState() => _TeamStatsScreenState();
}

class _TeamStatsScreenState extends ConsumerState<TeamStatsScreen> {
  int _sortColumnIndex = 4; // 初期表示は打率順
  bool _sortAscending = false;
  GameTypeFilter _typeFilter = GameTypeFilter.all;
  int? _fiscalYear; // null = 通算

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playersProvider).value ?? [];
    final games = ref.watch(gamesProvider).value ?? [];
    final allAtBats = ref.watch(allAtBatsProvider).value ?? [];

    if (players.isEmpty) {
      return const Center(child: Text('選手を登録すると成績が表示されます'));
    }

    // 年度 → 公式/練習 の順で絞り込み
    final atBats = filterAtBatsByGameType(
      filterAtBatsByFiscalYear(allAtBats, games, _fiscalYear),
      games,
      _typeFilter,
    );

    // 選手ごとに集計
    final rows = <(Player, BattingStats)>[
      for (final player in players)
        (
          player,
          BattingStats.fromAtBats(
              atBats.where((atBat) => atBat.playerId == player.id)),
        ),
    ];

    // 並べ替え
    final sorters = <int, Comparable Function((Player, BattingStats))>{
      0: (r) => r.$1.name,
      1: (r) => r.$2.plateAppearances,
      2: (r) => r.$2.atBats,
      3: (r) => r.$2.hits,
      4: (r) => r.$2.average,
      5: (r) => r.$2.onBasePercentage,
      6: (r) => r.$2.sluggingPercentage,
      7: (r) => r.$2.ops,
      8: (r) => r.$2.homeRuns,
      9: (r) => r.$2.rbi,
      10: (r) => r.$2.runs,
      11: (r) => r.$2.stolenBases,
      12: (r) => r.$2.strikeouts,
      13: (r) => r.$2.walks + r.$2.hitByPitch,
    };
    final sorter = sorters[_sortColumnIndex]!;
    rows.sort((a, b) => _sortAscending
        ? Comparable.compare(sorter(a), sorter(b))
        : Comparable.compare(sorter(b), sorter(a)));

    DataColumn column(String label, {bool numeric = true}) => DataColumn(
          label: Text(label),
          numeric: numeric,
          onSort: (index, ascending) => setState(() {
            _sortColumnIndex = index;
            _sortAscending = ascending;
          }),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('表示期間',
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(width: 12),
                  FiscalYearSelector(
                    value: _fiscalYear,
                    years: fiscalYearsOf(games),
                    onChanged: (year) => setState(() => _fiscalYear = year),
                  ),
                ],
              ),
              GameTypeFilterSelector(
                value: _typeFilter,
                onChanged: (filter) => setState(() => _typeFilter = filter),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
          sortColumnIndex: _sortColumnIndex,
          sortAscending: _sortAscending,
          columnSpacing: 20,
          headingTextStyle: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(fontWeight: FontWeight.bold),
          columns: [
            column('選手', numeric: false),
            column('打席'),
            column('打数'),
            column('安打'),
            column('打率'),
            column('出塁率'),
            column('長打率'),
            column('OPS'),
            column('本塁打'),
            column('打点'),
            column('得点'),
            column('盗塁'),
            column('三振'),
            column('四死球'),
          ],
          rows: [
            for (final (player, stats) in rows)
              DataRow(
                cells: [
                  DataCell(
                    Text(player.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                    onTap: () =>
                        context.push('/players/${player.id}', extra: player),
                  ),
                  DataCell(Text('${stats.plateAppearances}')),
                  DataCell(Text('${stats.atBats}')),
                  DataCell(Text('${stats.hits}')),
                  DataCell(Text(BattingStats.formatRate(stats.average))),
                  DataCell(
                      Text(BattingStats.formatRate(stats.onBasePercentage))),
                  DataCell(Text(
                      BattingStats.formatRate(stats.sluggingPercentage))),
                  DataCell(Text(BattingStats.formatRate(stats.ops))),
                  DataCell(Text('${stats.homeRuns}')),
                  DataCell(Text('${stats.rbi}')),
                  DataCell(Text('${stats.runs}')),
                  DataCell(Text('${stats.stolenBases}')),
                  DataCell(Text('${stats.strikeouts}')),
                  DataCell(Text('${stats.walks + stats.hitByPitch}')),
                ],
              ),
          ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
