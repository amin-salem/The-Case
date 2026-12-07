import 'package:flutter/material.dart';

import '../theme.dart';

/// The flame of the «کی کجا؟» day streak, as drawn in the design system.
class KikojaFlame extends StatelessWidget {
  const KikojaFlame({super.key, this.size = 16});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: const _FlamePainter());
}

class _FlamePainter extends CustomPainter {
  const _FlamePainter();

  @override
  void paint(Canvas c, Size z) {
    c.scale(z.width / 24);
    final p = Path()
      ..moveTo(12, 2)
      ..cubicTo(13, 6, 17, 7.5, 17, 12)
      ..arcToPoint(const Offset(7, 12), radius: const Radius.circular(5))
      ..cubicTo(7, 9.5, 8.5, 8, 9.5, 7)
      ..cubicTo(9.8, 8.8, 10.7, 9.8, 12, 10.2)
      ..cubicTo(11.5, 7.5, 11, 5, 12, 2)
      ..close();
    c.drawPath(p, Paint()..color = K.brass);
  }

  @override
  bool shouldRepaint(covariant _FlamePainter old) => false;
}

/// The round plaques of a «کی کجا؟» result: earned ones in brass.
class KikojaDots extends StatelessWidget {
  const KikojaDots(this.count, {super.key, this.size = 8});
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${fa(count)} پلاک',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: size,
              height: size,
              margin: EdgeInsetsDirectional.only(start: i == 0 ? 0 : 4),
              decoration: BoxDecoration(color: i < count ? K.brass : K.locked, shape: BoxShape.circle),
            ),
        ]),
      );
}
