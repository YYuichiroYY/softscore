import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class Player {
  const Player({
    required this.id,
    required this.name,
    this.uniformNumber = '',
    this.isActive = true,
    this.photoBytes,
    this.createdAt,
  });

  final String id;
  final String name;
  final String uniformNumber;
  final bool isActive;

  /// 選手写真(JPEG バイト列)。
  /// Firestore には Base64 文字列として保存する。
  /// Firebase Storage は新規プロジェクトで有料プラン必須のため、
  /// 圧縮画像(数十KB)を Firestore ドキュメントに直接持たせる方式
  /// (1ドキュメント 1MiB 制限内に収まるようピッカー側で縮小する)。
  final Uint8List? photoBytes;
  final DateTime? createdAt;

  /// 表示名(背番号があれば「#3 山田」形式)
  String get displayName =>
      uniformNumber.isEmpty ? name : '#$uniformNumber $name';

  factory Player.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final photoBase64 = data['photoBase64'] as String?;
    return Player(
      id: doc.id,
      name: data['name'] as String? ?? '',
      uniformNumber: data['uniformNumber'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
      photoBytes: photoBase64 == null ? null : base64Decode(photoBase64),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'uniformNumber': uniformNumber,
        'isActive': isActive,
        'photoBase64': photoBytes == null ? null : base64Encode(photoBytes!),
        'createdAt':
            createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      };
}
