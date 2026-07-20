import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

/// 1打席の記録。
/// 打球位置 (ballX, ballY) はフィールド図上の正規化座標 (0.0〜1.0)。
/// 将来ヒートマップへ拡張できるよう座標データとして保存する。
class AtBat {
  const AtBat({
    required this.id,
    required this.gameId,
    required this.playerId,
    required this.inning,
    required this.result,
    this.rbi = 0,
    this.scored = false,
    this.stolenBases = 0,
    this.battedBallType,
    this.ballX,
    this.ballY,
    this.createdAt,
  });

  final String id;
  final String gameId;
  final String playerId;
  final int inning;
  final AtBatResult result;
  final int rbi;
  final bool scored;
  final int stolenBases;
  final BattedBallType? battedBallType;
  final double? ballX;
  final double? ballY;
  final DateTime? createdAt;

  bool get hasBallPosition => ballX != null && ballY != null;

  factory AtBat.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AtBat(
      id: doc.id,
      gameId: data['gameId'] as String? ?? '',
      playerId: data['playerId'] as String? ?? '',
      inning: data['inning'] as int? ?? 1,
      result: AtBatResult.fromName(data['result'] as String? ?? ''),
      rbi: data['rbi'] as int? ?? 0,
      scored: data['scored'] as bool? ?? false,
      stolenBases: data['stolenBases'] as int? ?? 0,
      battedBallType: BattedBallType.fromName(data['battedBallType'] as String?),
      ballX: (data['ballX'] as num?)?.toDouble(),
      ballY: (data['ballY'] as num?)?.toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'gameId': gameId,
        'playerId': playerId,
        'inning': inning,
        'result': result.name,
        'rbi': rbi,
        'scored': scored,
        'stolenBases': stolenBases,
        'battedBallType': battedBallType?.name,
        'ballX': ballX,
        'ballY': ballY,
        'createdAt':
            createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      };
}
