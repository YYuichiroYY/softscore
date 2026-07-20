import 'package:flutter_test/flutter_test.dart';
import 'package:softball_stats/models/at_bat.dart';
import 'package:softball_stats/models/batting_stats.dart';
import 'package:softball_stats/models/enums.dart';

AtBat _atBat(
  AtBatResult result, {
  int rbi = 0,
  bool scored = false,
  int stolenBases = 0,
}) =>
    AtBat(
      id: '',
      gameId: 'g1',
      playerId: 'p1',
      inning: 1,
      result: result,
      rbi: rbi,
      scored: scored,
      stolenBases: stolenBases,
    );

void main() {
  group('BattingStats', () {
    test('空の記録では全て 0', () {
      final stats = BattingStats.fromAtBats(const []);
      expect(stats.plateAppearances, 0);
      expect(stats.atBats, 0);
      expect(stats.average, 0);
      expect(stats.onBasePercentage, 0);
      expect(stats.sluggingPercentage, 0);
      expect(stats.ops, 0);
    });

    test('打数の計算: 四球・死球・犠打・犠飛は打数に含まない', () {
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.single),
        _atBat(AtBatResult.walk),
        _atBat(AtBatResult.hitByPitch),
        _atBat(AtBatResult.sacrificeBunt),
        _atBat(AtBatResult.sacrificeFly),
        _atBat(AtBatResult.strikeout),
      ]);
      expect(stats.plateAppearances, 6);
      expect(stats.atBats, 2); // 単打 + 三振
    });

    test('失策・野選・併殺打は打数に含む', () {
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.error),
        _atBat(AtBatResult.fieldersChoice),
        _atBat(AtBatResult.doublePlay),
      ]);
      expect(stats.atBats, 3);
      expect(stats.hits, 0);
    });

    test('打率 = 安打 ÷ 打数', () {
      // 10打数3安打 → .300
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.single),
        _atBat(AtBatResult.double_),
        _atBat(AtBatResult.homeRun),
        for (var i = 0; i < 7; i++) _atBat(AtBatResult.groundOut),
      ]);
      expect(stats.atBats, 10);
      expect(stats.hits, 3);
      expect(stats.average, closeTo(0.300, 1e-9));
    });

    test('出塁率 = (安打+四球+死球) ÷ (打数+四球+死球+犠飛)', () {
      // 安打2 四球1 死球1 犠飛1 凡退2 → (2+1+1)/(4+1+1+1) = 4/7
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.single),
        _atBat(AtBatResult.triple),
        _atBat(AtBatResult.walk),
        _atBat(AtBatResult.hitByPitch),
        _atBat(AtBatResult.sacrificeFly),
        _atBat(AtBatResult.flyOut),
        _atBat(AtBatResult.strikeout),
      ]);
      expect(stats.onBasePercentage, closeTo(4 / 7, 1e-9));
    });

    test('犠打は出塁率の分母に含まない', () {
      // 安打1 犠打1 凡退1 → (1)/(2) = .500(犠打は除外)
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.single),
        _atBat(AtBatResult.sacrificeBunt),
        _atBat(AtBatResult.groundOut),
      ]);
      expect(stats.onBasePercentage, closeTo(0.5, 1e-9));
    });

    test('長打率 = 塁打 ÷ 打数、OPS = 出塁率 + 長打率', () {
      // 単打1 二塁打1 本塁打1 凡退1 → 塁打7/打数4 = 1.750
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.single),
        _atBat(AtBatResult.double_),
        _atBat(AtBatResult.homeRun),
        _atBat(AtBatResult.lineOut),
      ]);
      expect(stats.totalBases, 7);
      expect(stats.sluggingPercentage, closeTo(1.75, 1e-9));
      expect(stats.ops,
          closeTo(stats.onBasePercentage + stats.sluggingPercentage, 1e-9));
    });

    test('打点・得点・盗塁の集計', () {
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.homeRun, rbi: 3, scored: true),
        _atBat(AtBatResult.single, rbi: 1, stolenBases: 2),
        _atBat(AtBatResult.walk, scored: true, stolenBases: 1),
      ]);
      expect(stats.rbi, 4);
      expect(stats.runs, 2);
      expect(stats.stolenBases, 3);
      expect(stats.homeRuns, 1);
    });

    test('安打種類の内訳と三振数', () {
      final stats = BattingStats.fromAtBats([
        _atBat(AtBatResult.single),
        _atBat(AtBatResult.single),
        _atBat(AtBatResult.double_),
        _atBat(AtBatResult.triple),
        _atBat(AtBatResult.homeRun),
        _atBat(AtBatResult.strikeout),
        _atBat(AtBatResult.strikeout),
      ]);
      expect(stats.singles, 2);
      expect(stats.doubles, 1);
      expect(stats.triples, 1);
      expect(stats.homeRuns, 1);
      expect(stats.hits, 5);
      expect(stats.strikeouts, 2);
    });

    test('率の表示フォーマット', () {
      expect(BattingStats.formatRate(0.3), '.300');
      expect(BattingStats.formatRate(0.3333333), '.333');
      expect(BattingStats.formatRate(1.0), '1.000');
      expect(BattingStats.formatRate(1.234), '1.234');
      expect(BattingStats.formatRate(0), '.000');
    });
  });

  group('AtBatResult', () {
    test('打球が発生しない結果', () {
      expect(AtBatResult.strikeout.hasBattedBall, false);
      expect(AtBatResult.walk.hasBattedBall, false);
      expect(AtBatResult.hitByPitch.hasBattedBall, false);
      expect(AtBatResult.single.hasBattedBall, true);
      expect(AtBatResult.sacrificeFly.hasBattedBall, true);
    });

    test('fromName は未知の値でも例外を投げない', () {
      expect(AtBatResult.fromName('single'), AtBatResult.single);
      expect(AtBatResult.fromName('unknown'), AtBatResult.groundOut);
    });
  });
}
