/// 打席結果の分類(一般的な野球・ソフトボールのスコア記録に準拠)
enum AtBatResult {
  single('単打', '安', isHit: true, totalBases: 1),
  double_('二塁打', '二', isHit: true, totalBases: 2),
  triple('三塁打', '三', isHit: true, totalBases: 3),
  homeRun('本塁打', '本', isHit: true, totalBases: 4),
  groundOut('ゴロアウト', 'ゴ'),
  flyOut('フライアウト', '飛'),
  lineOut('ライナーアウト', '直'),
  doublePlay('併殺打', '併'),
  strikeout('三振', '振'),
  walk('四球', '四', countsAsAtBat: false),
  hitByPitch('死球', '死', countsAsAtBat: false),
  error('失策', '失'),
  fieldersChoice('野選', '野'),
  sacrificeBunt('犠打', '犠'),
  sacrificeFly('犠飛', '犠飛');

  const AtBatResult(
    this.label,
    this.shortLabel, {
    this.isHit = false,
    this.totalBases = 0,
    this._countsAsAtBat,
  });

  final String label;
  final String shortLabel;
  final bool isHit;
  final int totalBases;
  final bool? _countsAsAtBat;

  /// 打数に含まれるか(四球・死球・犠打・犠飛は打数に含まない)
  bool get countsAsAtBat {
    if (_countsAsAtBat != null) return _countsAsAtBat;
    return this != sacrificeBunt && this != sacrificeFly;
  }

  /// 打球が発生する結果か(三振・四球・死球は打球なし)
  bool get hasBattedBall =>
      this != strikeout && this != walk && this != hitByPitch;

  static AtBatResult fromName(String name) => AtBatResult.values.firstWhere(
        (e) => e.name == name,
        orElse: () => AtBatResult.groundOut,
      );
}

/// 試合種別(公式試合 / 練習試合)
enum GameType {
  official('公式試合', '公式'),
  practice('練習試合', '練習');

  const GameType(this.label, this.shortLabel);

  final String label;
  final String shortLabel;

  static GameType fromName(String? name) => GameType.values.firstWhere(
        (e) => e.name == name,
        orElse: () => GameType.practice,
      );
}

/// 打球種類
enum BattedBallType {
  grounder('ゴロ'),
  liner('ライナー'),
  fly('フライ'),
  bunt('バント');

  const BattedBallType(this.label);

  final String label;

  static BattedBallType? fromName(String? name) {
    if (name == null) return null;
    for (final e in BattedBallType.values) {
      if (e.name == name) return e;
    }
    return null;
  }
}
