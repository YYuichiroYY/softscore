import 'package:cloud_firestore/cloud_firestore.dart';

/// チーム。MVP では 1 アカウント = 1 チームの共有アカウント方式。
/// memberUids を配列にしてあるため、将来は個別アカウントの uid を
/// 追加するだけで共有コード方式へ拡張できる。
class Team {
  const Team({
    required this.id,
    required this.name,
    required this.memberUids,
    this.createdAt,
  });

  final String id;
  final String name;
  final List<String> memberUids;
  final DateTime? createdAt;

  factory Team.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Team(
      id: doc.id,
      name: data['name'] as String? ?? '',
      memberUids: (data['memberUids'] as List?)?.cast<String>() ?? const [],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'memberUids': memberUids,
        'createdAt':
            createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      };
}
