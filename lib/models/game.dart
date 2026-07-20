import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

class Game {
  const Game({
    required this.id,
    required this.date,
    required this.opponent,
    this.gameType = GameType.practice,
    this.location = '',
    this.scoreFor,
    this.scoreAgainst,
    this.memo = '',
  });

  final String id;
  final DateTime date;
  final String opponent;
  final GameType gameType;
  final String location;
  final int? scoreFor;
  final int? scoreAgainst;
  final String memo;

  /// 「5 - 3」形式のスコア表示(未入力なら空)
  String get scoreLabel {
    if (scoreFor == null && scoreAgainst == null) return '';
    return '${scoreFor ?? '-'} - ${scoreAgainst ?? '-'}';
  }

  /// 勝敗(スコア未入力なら null)
  String? get resultLabel {
    if (scoreFor == null || scoreAgainst == null) return null;
    if (scoreFor! > scoreAgainst!) return '勝';
    if (scoreFor! < scoreAgainst!) return '負';
    return '分';
  }

  factory Game.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Game(
      id: doc.id,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      opponent: data['opponent'] as String? ?? '',
      gameType: GameType.fromName(data['gameType'] as String?),
      location: data['location'] as String? ?? '',
      scoreFor: data['scoreFor'] as int?,
      scoreAgainst: data['scoreAgainst'] as int?,
      memo: data['memo'] as String? ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'date': Timestamp.fromDate(date),
        'opponent': opponent,
        'gameType': gameType.name,
        'location': location,
        'scoreFor': scoreFor,
        'scoreAgainst': scoreAgainst,
        'memo': memo,
      };
}
