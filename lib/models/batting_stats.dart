import 'at_bat.dart';
import 'enums.dart';

/// 打席記録のリストから打撃成績を集計する。
/// 計算式は公式記録に準拠:
///   打数   = 打席 − (四球 + 死球 + 犠打 + 犠飛)
///   打率   = 安打 ÷ 打数
///   出塁率 = (安打 + 四球 + 死球) ÷ (打数 + 四球 + 死球 + 犠飛)
///   長打率 = 塁打 ÷ 打数
///   OPS   = 出塁率 + 長打率
class BattingStats {
  const BattingStats({
    this.plateAppearances = 0,
    this.atBats = 0,
    this.hits = 0,
    this.singles = 0,
    this.doubles = 0,
    this.triples = 0,
    this.homeRuns = 0,
    this.totalBases = 0,
    this.walks = 0,
    this.hitByPitch = 0,
    this.sacrificeBunts = 0,
    this.sacrificeFlies = 0,
    this.strikeouts = 0,
    this.rbi = 0,
    this.runs = 0,
    this.stolenBases = 0,
  });

  final int plateAppearances;
  final int atBats;
  final int hits;
  final int singles;
  final int doubles;
  final int triples;
  final int homeRuns;
  final int totalBases;
  final int walks;
  final int hitByPitch;
  final int sacrificeBunts;
  final int sacrificeFlies;
  final int strikeouts;
  final int rbi;
  final int runs;
  final int stolenBases;

  factory BattingStats.fromAtBats(Iterable<AtBat> records) {
    var pa = 0, ab = 0, h = 0, b1 = 0, b2 = 0, b3 = 0, hr = 0, tb = 0;
    var bb = 0, hbp = 0, sac = 0, sf = 0, so = 0;
    var rbiSum = 0, runsSum = 0, sbSum = 0;

    for (final atBat in records) {
      pa++;
      final r = atBat.result;
      if (r.countsAsAtBat) ab++;
      if (r.isHit) {
        h++;
        tb += r.totalBases;
        switch (r) {
          case AtBatResult.single:
            b1++;
          case AtBatResult.double_:
            b2++;
          case AtBatResult.triple:
            b3++;
          case AtBatResult.homeRun:
            hr++;
          default:
            break;
        }
      }
      switch (r) {
        case AtBatResult.walk:
          bb++;
        case AtBatResult.hitByPitch:
          hbp++;
        case AtBatResult.sacrificeBunt:
          sac++;
        case AtBatResult.sacrificeFly:
          sf++;
        case AtBatResult.strikeout:
          so++;
        default:
          break;
      }
      rbiSum += atBat.rbi;
      if (atBat.scored) runsSum++;
      sbSum += atBat.stolenBases;
    }

    return BattingStats(
      plateAppearances: pa,
      atBats: ab,
      hits: h,
      singles: b1,
      doubles: b2,
      triples: b3,
      homeRuns: hr,
      totalBases: tb,
      walks: bb,
      hitByPitch: hbp,
      sacrificeBunts: sac,
      sacrificeFlies: sf,
      strikeouts: so,
      rbi: rbiSum,
      runs: runsSum,
      stolenBases: sbSum,
    );
  }

  /// 打率
  double get average => atBats == 0 ? 0 : hits / atBats;

  /// 出塁率
  double get onBasePercentage {
    final denom = atBats + walks + hitByPitch + sacrificeFlies;
    return denom == 0 ? 0 : (hits + walks + hitByPitch) / denom;
  }

  /// 長打率
  double get sluggingPercentage => atBats == 0 ? 0 : totalBases / atBats;

  /// OPS
  double get ops => onBasePercentage + sluggingPercentage;

  /// 「.333」形式の率表示
  static String formatRate(double value) {
    if (value >= 1.0) return value.toStringAsFixed(3);
    final s = value.toStringAsFixed(3);
    return s.substring(1); // 先頭の 0 を落とす (.333)
  }
}
