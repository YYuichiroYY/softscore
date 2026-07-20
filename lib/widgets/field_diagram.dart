import 'package:flutter/material.dart';

/// フィールド図上に表示する打球位置の点
class FieldPoint {
  const FieldPoint({required this.x, required this.y, required this.color});

  /// 正規化座標 (0.0〜1.0)
  final double x;
  final double y;
  final Color color;
}

/// ソフトボールのフィールド図。
/// - [onTap] を渡すとタップ位置(正規化座標)を通知する(打球位置の入力用)
/// - [points] で打球位置の点を描画する(打球傾向の可視化用)
/// - [marker] は入力中の選択位置を強調表示する
class FieldDiagram extends StatelessWidget {
  const FieldDiagram({
    super.key,
    this.points = const [],
    this.marker,
    this.onTap,
  });

  final List<FieldPoint> points;
  final Offset? marker;
  final ValueChanged<Offset>? onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return GestureDetector(
            onTapDown: onTap == null
                ? null
                : (details) {
                    final pos = details.localPosition;
                    final x = (pos.dx / size.width).clamp(0.0, 1.0);
                    final y = (pos.dy / size.height).clamp(0.0, 1.0);
                    onTap!(Offset(x, y));
                  },
            child: CustomPaint(
              size: size,
              painter: _FieldPainter(points: points, marker: marker),
            ),
          );
        },
      ),
    );
  }
}

class _FieldPainter extends CustomPainter {
  _FieldPainter({required this.points, required this.marker});

  final List<FieldPoint> points;
  final Offset? marker;

  // 正規化座標系でのフィールド配置
  static const _home = Offset(0.5, 0.92);
  static const _fenceRadius = 0.70;
  static const _baseDistance = 0.30;

  Offset _scale(Offset p, Size size) =>
      Offset(p.dx * size.width, p.dy * size.height);

  @override
  void paint(Canvas canvas, Size size) {
    final grass = Paint()..color = const Color(0xFF4C8C4A);
    final dirt = Paint()..color = const Color(0xFFC49A6C);
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.006;

    // 背景(芝)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      grass,
    );

    final home = _scale(_home, size);
    final fenceR = _fenceRadius * size.width;

    // フェアゾーン(扇形)をやや明るい芝で
    final fairPath = Path()
      ..moveTo(home.dx, home.dy)
      ..arcTo(
        Rect.fromCircle(center: home, radius: fenceR),
        -3.14159 * 3 / 4, // 左翼ポール方向 (-135°)
        3.14159 / 2, // 90° 分
        false,
      )
      ..close();
    canvas.drawPath(fairPath, Paint()..color = const Color(0xFF5B9E58));

    // 内野(ダート)
    const diag = _baseDistance * 0.7071; // 45°成分
    final first = _scale(const Offset(0.5 + diag, 0.92 - diag), size);
    final second = _scale(const Offset(0.5, 0.92 - 2 * diag), size);
    final third = _scale(const Offset(0.5 - diag, 0.92 - diag), size);
    final infield = Path()
      ..moveTo(home.dx, home.dy)
      ..lineTo(first.dx, first.dy)
      ..lineTo(second.dx, second.dy)
      ..lineTo(third.dx, third.dy)
      ..close();
    canvas.drawPath(infield, dirt);
    canvas.drawPath(infield, line);

    // 外野フェンス
    canvas.drawPath(fairPath, line);

    // ピッチャーサークル
    final mound = _scale(const Offset(0.5, 0.92 - diag), size);
    canvas.drawCircle(mound, size.width * 0.035, dirt);
    canvas.drawCircle(mound, size.width * 0.035, line);

    // ベース
    final basePaint = Paint()..color = Colors.white;
    final baseSize = size.width * 0.018;
    for (final base in [home, first, second, third]) {
      canvas.drawRect(
        Rect.fromCenter(center: base, width: baseSize * 2, height: baseSize * 2),
        basePaint,
      );
    }

    // 打球位置の点
    final dotRadius = size.width * 0.016;
    for (final p in points) {
      final center = Offset(p.x * size.width, p.y * size.height);
      canvas.drawCircle(
        center,
        dotRadius,
        Paint()..color = p.color.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        center,
        dotRadius,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    // 入力中マーカー
    if (marker != null) {
      final center =
          Offset(marker!.dx * size.width, marker!.dy * size.height);
      final markerPaint = Paint()
        ..color = Colors.redAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.008;
      canvas.drawCircle(center, size.width * 0.035, markerPaint);
      canvas.drawCircle(center, size.width * 0.012,
          Paint()..color = Colors.redAccent);
    }
  }

  @override
  bool shouldRepaint(_FieldPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.marker != marker;
}
