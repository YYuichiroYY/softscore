import 'package:flutter_test/flutter_test.dart';
import 'package:softball_stats/models/at_bat.dart';
import 'package:softball_stats/models/enums.dart';
import 'package:softball_stats/models/game.dart';
import 'package:softball_stats/widgets/game_type_filter.dart';

Game _game(String id, DateTime date, {GameType type = GameType.practice}) =>
    Game(id: id, date: date, opponent: 'X', gameType: type);

AtBat _atBat(String gameId) => AtBat(
      id: '',
      gameId: gameId,
      playerId: 'p1',
      inning: 1,
      result: AtBatResult.single,
    );

void main() {
  group('fiscalYearOf (4月始まり)', () {
    test('4月1日は当年の年度', () {
      expect(fiscalYearOf(DateTime(2026, 4, 1)), 2026);
    });

    test('3月31日は前年の年度', () {
      expect(fiscalYearOf(DateTime(2026, 3, 31)), 2025);
    });

    test('年度をまたぐ例: 2027年1月は2026年度', () {
      expect(fiscalYearOf(DateTime(2027, 1, 15)), 2026);
    });

    test('7月は当年の年度', () {
      expect(fiscalYearOf(DateTime(2026, 7, 20)), 2026);
    });
  });

  group('fiscalYearsOf', () {
    test('試合から年度一覧を新しい順で作る(重複なし)', () {
      final games = [
        _game('a', DateTime(2025, 5, 1)),
        _game('b', DateTime(2026, 7, 1)),
        _game('c', DateTime(2027, 2, 1)), // 2026年度
      ];
      expect(fiscalYearsOf(games), [2026, 2025]);
    });
  });

  group('filterAtBatsByFiscalYear', () {
    final games = [
      _game('g2025', DateTime(2025, 6, 1)),
      _game('g2026', DateTime(2026, 8, 1)),
      _game('g2026b', DateTime(2027, 3, 1)), // 2026年度
    ];
    final atBats = [_atBat('g2025'), _atBat('g2026'), _atBat('g2026b')];

    test('null(通算)は全件', () {
      expect(filterAtBatsByFiscalYear(atBats, games, null).length, 3);
    });

    test('2026年度は年度内の試合の打席のみ', () {
      final filtered = filterAtBatsByFiscalYear(atBats, games, 2026);
      expect(filtered.length, 2);
      expect(filtered.every((a) => a.gameId != 'g2025'), true);
    });

    test('該当試合がない年度は空', () {
      expect(filterAtBatsByFiscalYear(atBats, games, 2020), isEmpty);
    });
  });

  group('filterAtBatsByGameType', () {
    final games = [
      _game('off', DateTime(2026, 5, 1), type: GameType.official),
      _game('pra', DateTime(2026, 5, 8), type: GameType.practice),
    ];
    final atBats = [_atBat('off'), _atBat('pra')];

    test('すべて', () {
      expect(
          filterAtBatsByGameType(atBats, games, GameTypeFilter.all).length, 2);
    });

    test('公式のみ', () {
      final filtered =
          filterAtBatsByGameType(atBats, games, GameTypeFilter.official);
      expect(filtered.single.gameId, 'off');
    });

    test('練習のみ', () {
      final filtered =
          filterAtBatsByGameType(atBats, games, GameTypeFilter.practice);
      expect(filtered.single.gameId, 'pra');
    });
  });
}
