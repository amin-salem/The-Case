import 'package:flutter/material.dart';

import '../theme.dart';

/// The three detective tools, drawn once (the same marks in the case page, the help sheet and the shop).
class ToolGlyph extends StatelessWidget {
  const ToolGlyph(this.kind, {super.key, this.size = 22, this.color = K.brass});
  final String kind; // magnifier | fingerprint | camera
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _GlyphPainter(kind, color));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.kind, this.color);
  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (kind) {
      case 'fingerprint':
        const r5 = Radius.circular(5), r2 = Radius.circular(2);
        canvas.drawPath(
            Path()
              ..moveTo(7, 13)
              ..lineTo(7, 11)
              ..arcToPoint(const Offset(17, 11), radius: r5)
              ..lineTo(17, 13)
              ..moveTo(10, 11)
              ..arcToPoint(const Offset(14, 11), radius: r2)
              ..lineTo(14, 15)
              ..moveTo(12, 15)
              ..lineTo(12, 19)
              ..moveTo(7, 15)
              ..lineTo(7, 16)
              ..moveTo(17, 15)
              ..lineTo(17, 17),
            line);
      case 'camera':
        canvas.drawRRect(RRect.fromLTRBR(3, 8, 15, 16, const Radius.circular(1.5)), line);
        canvas.drawPath(
            Path()
              ..moveTo(15, 11)
              ..lineTo(21, 8)
              ..lineTo(21, 16)
              ..lineTo(15, 13)
              ..close(),
            line);
      default: // magnifier
        canvas.drawCircle(const Offset(11, 11), 6, line);
        canvas.drawLine(const Offset(15.5, 15.5), const Offset(20, 20), line);
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) => old.kind != kind || old.color != color;
}

/// A price: number then coin (in RTL the number is on the right).
class CoinPrice extends StatelessWidget {
  const CoinPrice(this.price, {super.key, this.size = 13, this.color = K.text, this.struck = false});
  final int price;
  final double size;
  final Color color;
  final bool struck;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${fa(price)} سکه',
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(fa(price),
              style: tBody(size, w: struck ? FontWeight.w700 : FontWeight.w900, color: color).copyWith(
                  height: 1.3, decoration: struck ? TextDecoration.lineThrough : null, decorationColor: color)),
          const SizedBox(width: 4),
          CoinIcon(size: size + 1),
        ]),
      );
}
