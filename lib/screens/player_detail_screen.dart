import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/at_bat.dart';
import '../models/batting_stats.dart';
import '../models/enums.dart';
import '../providers.dart';
import '../widgets/field_diagram.dart';
import '../widgets/game_type_filter.dart';

/// 打球傾向のフィルタ
enum _SprayFilter {
  all('すべて'),
  hits('安打のみ'),
  outs('アウトのみ');

  const _SprayFilter(this.label);

  final String label;
}

/// 選手別成績画面。詳細成績と打球傾向(フィールド図上の点表示)を表示する。
class PlayerDetailScreen extends ConsumerStatefulWidget {
  const PlayerDetailScreen({super.key, required this.playerId});

  final String playerId;

  @override
  ConsumerState<PlayerDetailScreen> createState() =>
      _PlayerDetailScreenState();
}

class _PlayerDetailScreenState extends ConsumerState<PlayerDetailScreen> {
  _SprayFilter _filter = _SprayFilter.all;
  GameTypeFilter _gameTypeFilter = GameTypeFilter.all;
  int? _fiscalYear; // null = 通算

  static Color _dotColor(AtBat atBat) {
    final result = atBat.result;
    if (result == AtBatResult.homeRun) return Colors.deepPurple;
    if (result.isHit) return Colors.redAccent;
    return Colors.blueGrey;
  }

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playersProvider).value ?? [];
    final player = players.where((p) => p.id == widget.playerId).firstOrNull;
    final atBatsAsync = ref.watch(playerAtBatsProvider(widget.playerId));

    if (player == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final photoBytes = player.photoBytes;

    return Scaffold(
      appBar: AppBar(
        title: Text(player.displayName),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: '選手情報を編集',
            onPressed: () =>
                context.push('/players/${player.id}/edit', extra: player),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 選手写真を画面全体の背景に薄く表示
          if (photoBytes != null)
            Positioned.fill(
              child: ShaderMask(
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.30),
                    Colors.black.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.6, 1.0],
                ).createShader(rect),
                blendMode: BlendMode.dstIn,
                child: Image.memory(
                  photoBytes,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
          _buildBody(atBatsAsync),
        ],
      ),
    );
  }

  Widget _buildBody(AsyncValue<List<AtBat>> atBatsAsync) {
    return atBatsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('読み込みに失敗しました: $e')),
        data: (allAtBats) {
          // 年度 → 公式/練習 の順で絞り込み
          final games = ref.watch(gamesProvider).value ?? [];
          final atBats = filterAtBatsByGameType(
            filterAtBatsByFiscalYear(allAtBats, games, _fiscalYear),
            games,
            _gameTypeFilter,
          );
          final stats = BattingStats.fromAtBats(atBats);

          final filtered = atBats.where((atBat) {
            if (!atBat.hasBallPosition) return false;
            return switch (_filter) {
              _SprayFilter.all => true,
              _SprayFilter.hits => atBat.result.isHit,
              _SprayFilter.outs => !atBat.result.isHit,
            };
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 年度・公式/練習の絞り込み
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
                value: _gameTypeFilter,
                onChanged: (filter) =>
                    setState(() => _gameTypeFilter = filter),
              ),
              const SizedBox(height: 12),
              // 主要成績カード
              Row(
                children: [
                  _RateCard(
                      label: '打率',
                      value: BattingStats.formatRate(stats.average)),
                  const SizedBox(width: 8),
                  _RateCard(
                      label: '出塁率',
                      value:
                          BattingStats.formatRate(stats.onBasePercentage)),
                  const SizedBox(width: 8),
                  _RateCard(
                      label: '長打率',
                      value: BattingStats.formatRate(
                          stats.sluggingPercentage)),
                  const SizedBox(width: 8),
                  _RateCard(
                      label: 'OPS',
                      value: BattingStats.formatRate(stats.ops),
                      highlight: true),
                ],
              ),
              const SizedBox(height: 16),

              // 詳細成績表(背景写真が透けるよう半透明)
              Card(
                elevation: 0,
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerLow
                    .withValues(alpha: 0.72),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Table(
                    children: [
                      _statRow(['打席', '打数', '安打', '二塁打'], [
                        stats.plateAppearances,
                        stats.atBats,
                        stats.hits,
                        stats.doubles,
                      ]),
                      _statRow(['三塁打', '本塁打', '塁打', '打点'], [
                        stats.triples,
                        stats.homeRuns,
                        stats.totalBases,
                        stats.rbi,
                      ]),
                      _statRow(['得点', '盗塁', '三振', '四死球'], [
                        stats.runs,
                        stats.stolenBases,
                        stats.strikeouts,
                        stats.walks + stats.hitByPitch,
                      ]),
                      _statRow(['犠打', '犠飛', '', ''], [
                        stats.sacrificeBunts,
                        stats.sacrificeFlies,
                        null,
                        null,
                      ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 打球傾向
              Text('打球傾向', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<_SprayFilter>(
                segments: [
                  for (final f in _SprayFilter.values)
                    ButtonSegment(value: f, label: Text(f.label)),
                ],
                selected: {_filter},
                onSelectionChanged: (selection) =>
                    setState(() => _filter = selection.first),
              ),
              const SizedBox(height: 12),
              FieldDiagram(
                points: [
                  for (final atBat in filtered)
                    FieldPoint(
                      x: atBat.ballX!,
                      y: atBat.ballY!,
                      color: _dotColor(atBat),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Wrap(
                spacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  _LegendItem(color: Colors.redAccent, label: '安打'),
                  _LegendItem(color: Colors.deepPurple, label: '本塁打'),
                  _LegendItem(color: Colors.blueGrey, label: 'アウトなど'),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  filtered.isEmpty
                      ? '打球位置が記録された打席がまだありません'
                      : '${filtered.length} 打球を表示中',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      );
  }

  TableRow _statRow(List<String> labels, List<int?> values) {
    return TableRow(
      children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: labels[i].isEmpty
                ? const SizedBox.shrink()
                : Column(
                    children: [
                      Text(labels[i],
                          style: Theme.of(context).textTheme.bodySmall),
                      Text('${values[i]}',
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
          ),
      ],
    );
  }
}

class _RateCard extends StatelessWidget {
  const _RateCard({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 背景写真が透けるよう半透明にする
    return Expanded(
      child: Card(
        elevation: 0,
        color: (highlight ? scheme.primaryContainer : scheme.surfaceContainerLow)
            .withValues(alpha: 0.72),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
