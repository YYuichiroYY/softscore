import 'package:flutter/material.dart';

import '../models/at_bat.dart';
import '../models/enums.dart';
import '../models/game.dart';

/// 成績表示の絞り込み(すべて / 公式のみ / 練習のみ)
enum GameTypeFilter {
  all('すべて'),
  official('公式のみ'),
  practice('練習のみ');

  const GameTypeFilter(this.label);

  final String label;
}

/// 絞り込みに応じて打席記録をフィルタする。
/// 公式/練習の判定は打席が属する試合の種別で行う。
List<AtBat> filterAtBatsByGameType(
  List<AtBat> atBats,
  List<Game> games,
  GameTypeFilter filter,
) {
  if (filter == GameTypeFilter.all) return atBats;
  final targetType =
      filter == GameTypeFilter.official ? GameType.official : GameType.practice;
  final gameIds = {
    for (final game in games)
      if (game.gameType == targetType) game.id,
  };
  return atBats.where((atBat) => gameIds.contains(atBat.gameId)).toList();
}

// ---- 年度(4月始まり) ----

/// 日付から年度を求める。2026年度 = 2026/4/1〜2027/3/31
int fiscalYearOf(DateTime date) => date.month >= 4 ? date.year : date.year - 1;

/// 登録済みの試合から年度の一覧(新しい順)を作る
List<int> fiscalYearsOf(List<Game> games) {
  final years = {for (final game in games) fiscalYearOf(game.date)}.toList()
    ..sort((a, b) => b.compareTo(a));
  return years;
}

/// 指定年度の打席記録に絞り込む(null なら通算 = 全期間)
List<AtBat> filterAtBatsByFiscalYear(
  List<AtBat> atBats,
  List<Game> games,
  int? fiscalYear,
) {
  if (fiscalYear == null) return atBats;
  final gameIds = {
    for (final game in games)
      if (fiscalYearOf(game.date) == fiscalYear) game.id,
  };
  return atBats.where((atBat) => gameIds.contains(atBat.gameId)).toList();
}

/// 年度選択ドロップダウン(「通算」+ 試合が存在する年度)
class FiscalYearSelector extends StatelessWidget {
  const FiscalYearSelector({
    super.key,
    required this.value,
    required this.years,
    required this.onChanged,
  });

  /// null = 通算
  final int? value;
  final List<int> years;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    // 選択中の年度に試合がなくなった場合に備えて候補へ含める
    final items = {...years, ?value}.toList()
      ..sort((a, b) => b.compareTo(a));
    return DropdownButton<int?>(
      value: value,
      borderRadius: BorderRadius.circular(12),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('通算')),
        for (final year in items)
          DropdownMenuItem<int?>(value: year, child: Text('$year年度')),
      ],
      onChanged: onChanged,
    );
  }
}

/// 絞り込み切り替えボタン
class GameTypeFilterSelector extends StatelessWidget {
  const GameTypeFilterSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final GameTypeFilter value;
  final ValueChanged<GameTypeFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<GameTypeFilter>(
      segments: [
        for (final filter in GameTypeFilter.values)
          ButtonSegment(value: filter, label: Text(filter.label)),
      ],
      selected: {value},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}
