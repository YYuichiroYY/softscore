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
