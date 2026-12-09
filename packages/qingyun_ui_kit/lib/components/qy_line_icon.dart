import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 统一线性图标种类：全部使用同一套 24×24 坐标、圆头圆角和 1.9 线宽，
/// 保证首页分类行与底部导航图标粗细、视觉重量一致。
enum QyLineIconKind {
  home,
  cloud,
  transfer,
  smile,
  scan,
  storage,
  shield,
  trash,
  share,
  phone,
}

/// 统一线性图标。未选中纯描边；[filled] 时主体填充 [color]、细节白色。
class QyLineIcon extends StatelessWidget {
  const QyLineIcon({
    super.key,
    required this.kind,
    this.size = 24,
    this.color = Colors.black,
    this.filled = false,
    this.strokeWidth = 1.9,
  });

  final QyLineIconKind kind;
  final double size;
  final Color color;
  final bool filled;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _QyLineIconPainter(
            kind: kind,
            color: color,
            filled: filled,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _QyLineIconPainter extends CustomPainter {
  const _QyLineIconPainter({
    required this.kind,
    required this.color,
    required this.filled,
    required this.strokeWidth,
  });

  final QyLineIconKind kind;
  final Color color;
  final bool filled;
  final double strokeWidth;

  Paint _stroke(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true
    ..style = PaintingStyle.fill;

  /// 填充态同时保留同宽外轮廓，避免切换状态时主体视觉尺寸收缩。
  void _drawBody(Canvas canvas, Path path) {
    if (filled) canvas.drawPath(path, _fill(color));
    canvas.drawPath(path, _stroke(color));
  }

  Paint get _detailStroke => _stroke(filled ? Colors.white : color);
  Paint get _detailFill => _fill(filled ? Colors.white : color);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final double side = math.min(size.width, size.height);
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side / 24);
    switch (kind) {
      case QyLineIconKind.home:
        _drawHome(canvas);
      case QyLineIconKind.cloud:
        _drawCloud(canvas);
      case QyLineIconKind.transfer:
        _drawTransfer(canvas);
      case QyLineIconKind.smile:
        _drawSmile(canvas);
      case QyLineIconKind.scan:
        _drawScan(canvas);
      case QyLineIconKind.storage:
        _drawStorage(canvas);
      case QyLineIconKind.shield:
        _drawShield(canvas);
      case QyLineIconKind.trash:
        _drawTrash(canvas);
      case QyLineIconKind.share:
        _drawShare(canvas);
      case QyLineIconKind.phone:
        _drawPhone(canvas);
    }
    canvas.restore();
  }

  void _drawHome(Canvas canvas) {
    final Path body = Path()
      ..moveTo(3.3, 10.2)
      ..lineTo(10.85, 3.75)
      ..quadraticBezierTo(12, 2.75, 13.15, 3.75)
      ..lineTo(20.7, 10.2)
      ..quadraticBezierTo(21.3, 10.75, 20.8, 11.3)
      ..quadraticBezierTo(20.55, 11.55, 20.1, 11.55)
      ..lineTo(19.65, 11.55)
      ..lineTo(19.65, 19.15)
      ..quadraticBezierTo(19.65, 20.5, 18.3, 20.5)
      ..lineTo(5.7, 20.5)
      ..quadraticBezierTo(4.35, 20.5, 4.35, 19.15)
      ..lineTo(4.35, 11.55)
      ..lineTo(3.9, 11.55)
      ..quadraticBezierTo(3.45, 11.55, 3.2, 11.3)
      ..quadraticBezierTo(2.7, 10.75, 3.3, 10.2)
      ..close();
    _drawBody(canvas, body);
    final Path door = Path()
      ..moveTo(9.2, filled ? 19.3 : 20.5)
      ..lineTo(9.2, 14)
      ..quadraticBezierTo(9.2, 13.2, 10, 13.2)
      ..lineTo(14, 13.2)
      ..quadraticBezierTo(14.8, 13.2, 14.8, 14)
      ..lineTo(14.8, filled ? 19.3 : 20.5);
    canvas.drawPath(door, _detailStroke);
  }

  void _drawCloud(Canvas canvas) {
    final Path body = Path()
      ..moveTo(6.6, 18.7)
      ..cubicTo(3.8, 18.7, 2, 16.8, 2, 14.25)
      ..cubicTo(2, 11.95, 3.65, 10.15, 5.9, 9.85)
      ..cubicTo(6.45, 6.75, 8.95, 4.8, 12, 4.8)
      ..cubicTo(15.35, 4.8, 17.95, 7.15, 18.25, 10.3)
      ..cubicTo(20.55, 10.65, 22, 12.3, 22, 14.5)
      ..cubicTo(22, 16.9, 20.1, 18.7, 17.6, 18.7)
      ..close();
    _drawBody(canvas, body);
  }

  void _drawTransfer(Canvas canvas) {
    _drawBody(
      canvas,
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9.3)),
    );
    final Path arrows = Path()
      ..moveTo(8.6, 16.5)
      ..lineTo(8.6, 7.5)
      ..moveTo(6.1, 10)
      ..lineTo(8.6, 7.5)
      ..lineTo(11.1, 10)
      ..moveTo(15.4, 7.5)
      ..lineTo(15.4, 16.5)
      ..moveTo(12.9, 14)
      ..lineTo(15.4, 16.5)
      ..lineTo(17.9, 14);
    canvas.drawPath(arrows, _detailStroke);
  }

  void _drawSmile(Canvas canvas) {
    _drawBody(
      canvas,
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9.3)),
    );
    final Path eyes = Path()
      ..moveTo(8.8, 9.35)
      ..lineTo(8.8, 9.75)
      ..moveTo(15.2, 9.35)
      ..lineTo(15.2, 9.75);
    final Path mouth = Path()
      ..moveTo(7.9, 14.1)
      ..cubicTo(8.8, 16.05, 10.25, 17, 12, 17)
      ..cubicTo(13.75, 17, 15.2, 16.05, 16.1, 14.1);
    canvas.drawPath(eyes, _detailStroke);
    canvas.drawPath(mouth, _detailStroke);
  }

  void _drawScan(Canvas canvas) {
    if (filled) {
      _drawBody(
        canvas,
        Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTRB(3, 3, 21, 21),
              const Radius.circular(3.4),
            ),
          ),
      );
    }
    final double near = filled ? 6 : 3.3;
    final double far = 24 - near;
    final double length = filled ? 3.2 : 4.8;
    final double radius = filled ? 1 : 1.5;
    final Path corners = Path()
      ..moveTo(near, near + length)
      ..lineTo(near, near + radius)
      ..quadraticBezierTo(near, near, near + radius, near)
      ..lineTo(near + length, near)
      ..moveTo(far - length, near)
      ..lineTo(far - radius, near)
      ..quadraticBezierTo(far, near, far, near + radius)
      ..lineTo(far, near + length)
      ..moveTo(far, far - length)
      ..lineTo(far, far - radius)
      ..quadraticBezierTo(far, far, far - radius, far)
      ..lineTo(far - length, far)
      ..moveTo(near + length, far)
      ..lineTo(near + radius, far)
      ..quadraticBezierTo(near, far, near, far - radius)
      ..lineTo(near, far - length);
    final Path scanLine = Path()
      ..moveTo(filled ? 7.3 : 7, 12)
      ..lineTo(filled ? 16.7 : 17, 12);
    canvas.drawPath(corners, _detailStroke);
    canvas.drawPath(scanLine, _detailStroke);
  }

  void _drawStorage(Canvas canvas) {
    final Path body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(3, 4.7, 21, 19.3),
          const Radius.circular(2.6),
        ),
      );
    _drawBody(canvas, body);
    final Path details = Path()
      ..moveTo(filled ? 4.5 : 3, 12.9)
      ..lineTo(filled ? 19.5 : 21, 12.9)
      ..moveTo(6.4, 16.2)
      ..lineTo(11.5, 16.2)
      ..moveTo(17.5, 16.05)
      ..lineTo(17.5, 16.35);
    canvas.drawPath(details, _detailStroke);
  }

  void _drawShield(Canvas canvas) {
    final Path body = Path()
      ..moveTo(12, 2.8)
      ..cubicTo(14.35, 4.25, 16.9, 5.1, 19.65, 5.55)
      ..lineTo(19.65, 11.25)
      ..cubicTo(19.65, 15.7, 17.1, 19.1, 12, 21.2)
      ..cubicTo(6.9, 19.1, 4.35, 15.7, 4.35, 11.25)
      ..lineTo(4.35, 5.55)
      ..cubicTo(7.1, 5.1, 9.65, 4.25, 12, 2.8)
      ..close();
    _drawBody(canvas, body);
    canvas.drawCircle(const Offset(12, 10.5), 1.9, _detailStroke);
    canvas.drawPath(
      Path()
        ..moveTo(12, 12.4)
        ..lineTo(12, 15.2),
      _detailStroke,
    );
  }

  void _drawTrash(Canvas canvas) {
    final Path body = Path()
      ..moveTo(5.2, 5.8)
      ..lineTo(18.8, 5.8)
      ..lineTo(17.85, 18.6)
      ..quadraticBezierTo(17.7, 20.5, 15.8, 20.5)
      ..lineTo(8.2, 20.5)
      ..quadraticBezierTo(6.3, 20.5, 6.15, 18.6)
      ..close();
    _drawBody(canvas, body);
    final Path lid = Path()
      ..moveTo(3.4, 5.8)
      ..lineTo(20.6, 5.8)
      ..moveTo(8.4, 5.8)
      ..lineTo(8.4, 4.2)
      ..quadraticBezierTo(8.4, 3.2, 9.4, 3.2)
      ..lineTo(14.6, 3.2)
      ..quadraticBezierTo(15.6, 3.2, 15.6, 4.2)
      ..lineTo(15.6, 5.8);
    canvas.drawPath(lid, _stroke(color));
    final Path slots = Path()
      ..moveTo(9.4, 9.4)
      ..lineTo(9.75, 16.9)
      ..moveTo(14.6, 9.4)
      ..lineTo(14.25, 16.9);
    canvas.drawPath(slots, _detailStroke);
  }

  void _drawShare(Canvas canvas) {
    const Offset left = Offset(5.8, 12);
    const Offset top = Offset(17.4, 5.3);
    const Offset bottom = Offset(17.4, 18.7);
    const double radius = 2.65;
    final Path links = Path()
      ..moveTo(8.1, 10.67)
      ..lineTo(15.1, 6.63)
      ..moveTo(8.1, 13.33)
      ..lineTo(15.1, 17.37);
    canvas.drawPath(links, _stroke(color));
    for (final Offset center in <Offset>[left, top, bottom]) {
      _drawBody(
        canvas,
        Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
      );
      if (filled) canvas.drawCircle(center, 0.85, _detailFill);
    }
  }

  void _drawPhone(Canvas canvas) {
    final Path body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(5.5, 2.8, 18.5, 21.2),
          const Radius.circular(2.5),
        ),
      );
    _drawBody(canvas, body);
    final Path details = Path()
      ..moveTo(10.2, 6)
      ..lineTo(13.8, 6)
      ..moveTo(10.6, 17.9)
      ..lineTo(13.4, 17.9);
    canvas.drawPath(details, _detailStroke);
  }

  @override
  bool shouldRepaint(covariant _QyLineIconPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.filled != filled ||
      oldDelegate.strokeWidth != strokeWidth;
}
