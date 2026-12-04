import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../screens/pass_screen.dart';
import '../services/api.dart';
import '../theme.dart';
import 'avatar_frame.dart';

/// «دفتر کارآگاه» as a bold gold card (home and shop, Amin 2 Dec 2026): a progress ring that fills from the top turning
/// counter-clockwise (right to left), the level, and the season's big prize (the moon frame). One tap opens the book.
class SeasonCard extends StatelessWidget {
  const SeasonCard({super.key, required this.cardKey, this.margin = const EdgeInsets.only(bottom: 10)});
  final Key cardKey;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Api.i, builder: (context, _) => _card(context));

  Widget _card(BuildContext context) {
    final p = Api.i.seasonPass;
    if (p == null || !p.open) return const SizedBox.shrink();
    return Padding(
      padding: margin,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: cardKey,
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PassScreen())),
          child: Container(
            constraints: const BoxConstraints(minHeight: 104),
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF5A4413), Color(0xFF33290F), Color(0xFF221E16)]),
              border: Border.all(color: K.brass, width: 1.5),
              boxShadow: [BoxShadow(color: K.brass.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: Row(children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CustomPaint(
                  painter: _RingPainter(p.progress),
                  child: Center(child: Text(fa(p.current), style: tDisplay(22).copyWith(color: K.brass))),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('دفتر کارآگاه', style: tDisplay(21)),
                  const SizedBox(height: 2),
                  Text('مرحله‌ی ${fa(p.current)}', style: tBody(13, color: K.textSoft)),
                ]),
              ),
              monthFrameOf(p.frame) != null
                  ? MonthFrameImage(p.frame, size: 60)
                  : Image.asset('assets/frames/frame_moon.webp', width: 60, height: 60, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    final base = Paint()..style = PaintingStyle.stroke..strokeWidth = 6..color = Colors.black.withValues(alpha: 0.35);
    final fill = Paint()..style = PaintingStyle.stroke..strokeWidth = 6..strokeCap = StrokeCap.round..color = K.brass;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (value > 0) canvas.drawArc(r, -math.pi / 2, -math.pi * 2 * value, false, fill); // from the top, counter-clockwise
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}
