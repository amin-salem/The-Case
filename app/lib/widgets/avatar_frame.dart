import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Frames that move (embers drift, neon pulses). Everything else is drawn still.
const Set<String> kAnimatedFrames = {'frame_ember', 'frame_neon', 'frame_blaze', 'frame_inferno', 'frame_eternal'};

/// Frames painted as pictures (`assets/frames/ID.webp`, transparent). Each value is the hole for the portrait
/// as fractions of the picture: centre x, centre y and radius. The portrait is drawn a little larger than the hole
/// and the frame lies over its edge, so no gap shows. Centre = the middle of the opening (not the largest inscribed circle,
/// which sits off-centre in frames with uneven leaves/ornaments); radius is the smallest that covers the whole opening.
const Map<String, (double, double, double)> kImageFrames = {
  'frame_piano': (0.4988, 0.4963, 0.3255),
  'frame_laurel': (0.498, 0.5092, 0.3443),
  'frame_persian': (0.499, 0.494, 0.3255),
  'frame_siren': (0.4988, 0.4981, 0.3538),
  'frame_ice': (0.4991, 0.4952, 0.3349),
  'frame_moon': (0.4991, 0.5121, 0.3491),
  'frame_chain': (0.4981, 0.4569, 0.3443),
  'frame_scroll': (0.498, 0.4872, 0.3491),
};

/// Monthly frames of the season pass (4 Dec 2026): `frame_m<year><month>`, e.g. `frame_m140509` = Azar 1405. One picture per
/// month (`assets/frames/frame_month_MM.webp`, all with the same ring and a blank plate at the bottom); the year is written on
/// the plate by the app with the real font, never inside the picture.
(int, int)? monthFrameOf(String? id) {
  final m = id == null ? null : RegExp(r'^frame_m(\d{4})(\d{2})$').firstMatch(id);
  if (m == null) return null;
  final month = int.parse(m.group(2)!);
  return month >= 1 && month <= 12 ? (int.parse(m.group(1)!), month) : null;
}

String monthFrameAsset(int month) => 'assets/frames/frame_month_${month.toString().padLeft(2, '0')}.webp';

/// The opening for the portrait in every monthly frame (centre x, centre y, radius as fractions of the picture).
const (double, double, double) kMonthFrameHole = (0.5, 0.5, 0.3457);

String _faYear(int n) => '$n'.split('').map((c) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(c)]).join();

/// A monthly frame picture with its year on the plate. Below [kYearMinSize] the year is left out (unreadable, only clutter).
const double kYearMinSize = 72;

class MonthFrameImage extends StatelessWidget {
  const MonthFrameImage(this.frameId, {super.key, required this.size});
  final String frameId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mf = monthFrameOf(frameId);
    if (mf == null) return SizedBox(width: size, height: size);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(children: [
        Positioned.fill(
            child: Image.asset(monthFrameAsset(mf.$2),
                fit: BoxFit.fill, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
        if (size >= kYearMinSize)
          Positioned(
            left: size * 0.38,
            width: size * 0.24,
            top: size * 0.874,
            height: size * 0.062,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_faYear(mf.$1),
                  key: const ValueKey('month-frame-year'),
                  style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w900, color: const Color(0xFF3A2A10), fontSize: size * 0.06, height: 1)),
            ),
          ),
      ]),
    );
  }
}

/// A player's portrait: `assets/avatars/ID.webp` in a circle. If the file cannot be loaded, a drawn silhouette.
class AvatarFace extends StatelessWidget {
  const AvatarFace(this.id, {super.key, required this.size});
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: Image.asset('assets/avatars/$id.webp',
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => Container(
                  width: size,
                  height: size,
                  color: K.night3,
                  child: Icon(Icons.person_rounded, size: size * 0.7, color: K.textSoft),
                )),
      );
}

/// The one widget for a player's avatar anywhere in the app: the portrait inside its frame, [size] wide in total.
/// A null [frame] shows the portrait alone. Frames are drawn in code (sharp at every size); only the ember and
/// neon frames move, and only when [animate] is true and the system does not ask to reduce motion.
class AvatarWithFrame extends StatefulWidget {
  const AvatarWithFrame({super.key, required this.avatar, required this.frame, required this.size, this.animate = false});
  final String avatar;
  final String? frame;
  final double size;
  final bool animate;

  @override
  State<AvatarWithFrame> createState() => _AvatarWithFrameState();
}

class _AvatarWithFrameState extends State<AvatarWithFrame> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  bool get _wantsMotion =>
      widget.animate &&
      kAnimatedFrames.contains(widget.frame) &&
      !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  void _sync() {
    if (_wantsMotion) {
      _c ??= AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    } else {
      _c?.dispose();
      _c = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant AvatarWithFrame old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  Widget _build(double t) {
    final size = widget.size;
    final frame = widget.frame;
    if (frame == null) return AvatarFace(widget.avatar, size: size);
    final mf = monthFrameOf(frame);
    final img = mf != null ? kMonthFrameHole : kImageFrames[frame];
    if (mf != null) {
      final d = img!.$3 * 2 * size * 1.06;
      return SizedBox(
        width: size,
        height: size,
        child: Stack(children: [
          Positioned(left: img.$1 * size - d / 2, top: img.$2 * size - d / 2, child: AvatarFace(widget.avatar, size: d)),
          Positioned.fill(child: MonthFrameImage(frame, size: size)),
        ]),
      );
    }
    if (img != null) {
      final d = img.$3 * 2 * size * 1.06;
      return SizedBox(
        width: size,
        height: size,
        child: Stack(children: [
          Positioned(left: img.$1 * size - d / 2, top: img.$2 * size - d / 2, child: AvatarFace(widget.avatar, size: d)),
          Positioned.fill(
              child: Image.asset('assets/frames/$frame.webp',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink())),
        ]),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: FramePainter(frame, t, behind: true),
        foregroundPainter: FramePainter(frame, t),
        child: Center(child: AvatarFace(widget.avatar, size: size * 76 / 120)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return _build(0.3);
    return AnimatedBuilder(animation: c, builder: (_, __) => _build(c.value));
  }
}

/// Draws a frame on a square canvas (the design is a 120 x 120 board with the portrait's circle at radius 38).
class FramePainter extends CustomPainter {
  FramePainter(this.frame, this.t, {this.behind = false});
  final String frame;
  final double t; // 0..1 loop for the moving frames
  final bool behind; // only what must lie under the portrait (the light stripes)

  static const _gold = [Color(0xFFFFE9A0), Color(0xFFB8821A)];
  static const _silver = [Color(0xFFF2F4F8), Color(0xFF8A8F99)];
  static const _bronze = [Color(0xFFE0A07A), Color(0xFF7A4A1E)];

  Paint _ring(double w, {Color? color, List<Color>? grad}) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..isAntiAlias = true;
    if (grad != null) {
      p.shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: grad)
          .createShader(const Rect.fromLTWH(0, 0, 120, 120));
    } else {
      p.color = color ?? K.brass;
    }
    return p;
  }

  static const _c = Offset(60, 60);

  void _circle(Canvas canvas, double r, Paint p) => canvas.drawCircle(_c, r, p);

  /// A circle drawn as dashes: [pattern] is dash, gap, dash, gap ... in board units along the circle.
  void _dashed(Canvas canvas, double r, Paint p, List<double> pattern, {double rotateDeg = 0}) {
    final total = 2 * math.pi * r;
    var pos = rotateDeg / 360 * total;
    final end = pos + total;
    var i = 0;
    while (pos < end) {
      final len = pattern[i % pattern.length];
      if (i.isEven) {
        final stop = math.min(len, end - pos);
        canvas.drawArc(Rect.fromCircle(center: _c, radius: r), pos / r, stop / r, false, p);
      }
      pos += len;
      i++;
    }
  }

  void _diamond(Canvas canvas, Offset c, double hw, double hh) {
    final path = Path()
      ..moveTo(c.dx, c.dy - hh)
      ..lineTo(c.dx + hw, c.dy)
      ..lineTo(c.dx, c.dy + hh)
      ..lineTo(c.dx - hw, c.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFF3C4));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFB8821A));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    if (behind) {
      if (frame == 'frame_blinds') _blindsBehind(canvas);
    } else {
      _front(canvas);
    }
    canvas.restore();
  }

  void _blindsBehind(Canvas canvas) {
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: _c, radius: 60)));
    final p = Paint()..color = const Color(0xFFF2C230).withValues(alpha: 0.38);
    for (int k = 0; k < 9; k++) {
      canvas.drawRect(Rect.fromLTWH(0, 4.0 + 13 * k, 120, 6), p);
    }
    canvas.restore();
  }

  void _front(Canvas canvas) {
    switch (frame) {
      case 'frame_bronze':
        _circle(canvas, 43, _ring(6, grad: _bronze));
        final dot = Paint()..color = const Color(0xFFFFD7B0);
        for (int k = 0; k < 8; k++) {
          final a = k * math.pi / 4;
          canvas.drawCircle(Offset(60 + 43 * math.cos(a), 60 + 43 * math.sin(a)), 1.8, dot);
        }
      case 'frame_silver':
        _circle(canvas, 43, _ring(6, grad: _silver));
        _circle(canvas, 38.5, _ring(1, color: Colors.white.withValues(alpha: 0.5)));
      case 'frame_gold':
        _circle(canvas, 43, _ring(7, grad: _gold));
        _diamond(canvas, const Offset(60, 14), 4, 5);
        _diamond(canvas, const Offset(60, 106), 4, 5);
        _diamond(canvas, const Offset(106, 60), 5, 4);
        _diamond(canvas, const Offset(14, 60), 5, 4);
      case 'frame_ember':
        _circle(canvas, 42, _ring(5, color: const Color(0xFF7A2A1E)));
        _dashed(canvas, 42, _ring(2.5, color: const Color(0xFFD0543F)), const [14, 5]);
        _embers(canvas);
      case 'frame_blaze':
        _blaze(canvas);
      case 'frame_inferno':
        _inferno(canvas);
      case 'frame_eternal':
        _eternal(canvas);
      case 'frame_tape':
        _circle(canvas, 43, _ring(9, color: const Color(0xFFF2C230)));
        _dashed(canvas, 43, _ring(9, color: K.night), const [9, 9], rotateDeg: 10);
      case 'frame_loupe':
        _circle(canvas, 43, _ring(6, grad: _gold));
        canvas.drawArc(
            Rect.fromCircle(center: _c, radius: 38.5),
            -2.61,
            0.73,
            false,
            _ring(3, color: Colors.white.withValues(alpha: 0.7))..strokeCap = StrokeCap.round);
        canvas.drawLine(const Offset(92, 92), const Offset(112, 112),
            _ring(9, color: const Color(0xFF5A3B1E))..strokeCap = StrokeCap.round);
        canvas.drawLine(const Offset(88, 88), const Offset(96, 96), _ring(10, color: K.brass)..strokeCap = StrokeCap.round);
      case 'frame_album':
        _circle(canvas, 43, _ring(6, color: K.brass));
        _dashed(canvas, 38, _ring(1.6, color: const Color(0xFFFFF3C4)), const [5, 4]);
      case 'frame_album_noir':
        _circle(canvas, 43, _ring(8, color: K.night3));
        _circle(canvas, 46.5, _ring(2, grad: _gold));
        _dashed(canvas, 38, _ring(1.6, color: K.brass), const [3, 5]);
        _diamond(canvas, const Offset(60, 12), 4, 5);
        _diamond(canvas, const Offset(60, 108), 4, 5);
      case 'frame_fingerprint':
        final c = _ring(1.6, color: const Color(0xFFB9B5AA));
        _dashed(canvas, 41, c, const [60, 12, 30, 8]);
        _dashed(canvas, 44, c, const [40, 10, 70, 6], rotateDeg: 50);
        _dashed(canvas, 47, c, const [80, 8, 20, 14], rotateDeg: 120);
        _dashed(canvas, 50, c, const [30, 9, 55, 10], rotateDeg: 200);
      case 'frame_blinds':
        _circle(canvas, 43, _ring(7, color: K.night3));
        _circle(canvas, 43, _ring(1.8, color: const Color(0xFFF2C230)));
      case 'frame_cuffs':
        _cuffs(canvas);
      case 'frame_stamp':
        _stamp(canvas);
      case 'frame_neon':
        _neon(canvas);
      case 'frame_royal':
        _circle(canvas, 43, _ring(7, grad: _gold));
        final crown = Path()
          ..moveTo(40, 20)
          ..relativeLineTo(-3, -14)
          ..relativeLineTo(10, 8)
          ..relativeLineTo(13, -12)
          ..relativeLineTo(13, 12)
          ..relativeLineTo(10, -8)
          ..relativeLineTo(-3, 14)
          ..close();
        canvas.drawPath(crown, Paint()..color = K.brass);
        canvas.drawPath(
            crown,
            _ring(1.5, color: const Color(0xFFFFF3C4))
              ..strokeJoin = StrokeJoin.round);
        final violet = Paint()..color = const Color(0xFF9B6BFF);
        final red = Paint()..color = K.stamp;
        canvas.drawCircle(const Offset(60, 17), 3, violet);
        canvas.drawCircle(const Offset(60, 103), 3, violet);
        canvas.drawCircle(const Offset(17, 60), 3, red);
        canvas.drawCircle(const Offset(103, 60), 3, red);
      default: // frame_brass and anything unknown
        _circle(canvas, 42, _ring(4, color: K.brass));
    }
  }

  /// Sparks that rise from the ring and fade, each on its own loop.
  void _embers(Canvas canvas) {
    final rnd = math.Random(7);
    for (int k = 0; k < 14; k++) {
      final base = rnd.nextDouble() * 2 * math.pi;
      final off = rnd.nextDouble();
      final phase = (t + off) % 1.0;
      final x = 60 + 42 * math.cos(base) + math.sin(phase * 6 + k) * 3;
      final y = 60 + 42 * math.sin(base) - phase * 22;
      final r = (1.2 + rnd.nextDouble() * 1.4) * (1 - phase * 0.5);
      final color = [const Color(0xFFFFB347), const Color(0xFFFFD27A), const Color(0xFFFF7A3C)][k % 3];
      canvas.drawCircle(Offset(x, y), r, Paint()..color = color.withValues(alpha: (1 - phase).clamp(0.0, 1.0)));
    }
  }

  /// A ring of flame: a dark red base, an orange-to-yellow gradient ring and tongues of fire that sway.
  void _flames(Canvas canvas, {required int count, required double height, required List<Color> grad, double radius = 43}) {
    final tip = Paint()..style = PaintingStyle.fill;
    for (int k = 0; k < count; k++) {
      final a = k * 2 * math.pi / count - math.pi / 2;
      final sway = math.sin(t * 2 * math.pi + k * 1.7) * 0.18;
      final h = height * (0.75 + 0.25 * math.sin(t * 2 * math.pi + k * 2.3));
      final base = Offset(60 + radius * math.cos(a), 60 + radius * math.sin(a));
      final out = Offset(60 + (radius + h) * math.cos(a + sway), 60 + (radius + h) * math.sin(a + sway));
      final left = Offset(60 + radius * math.cos(a - 0.17), 60 + radius * math.sin(a - 0.17));
      final right = Offset(60 + radius * math.cos(a + 0.17), 60 + radius * math.sin(a + 0.17));
      final path = Path()
        ..moveTo(left.dx, left.dy)
        ..quadraticBezierTo(base.dx, base.dy, out.dx, out.dy)
        ..quadraticBezierTo(base.dx, base.dy, right.dx, right.dy)
        ..close();
      tip.color = grad[k % grad.length];
      canvas.drawPath(path, tip);
    }
  }

  void _blaze(Canvas canvas) {
    _circle(canvas, 42, _ring(5, color: const Color(0xFF7A1F12)));
    _flames(canvas, count: 12, height: 9, grad: const [Color(0xFFFF7A3C), Color(0xFFFFB347), Color(0xFFFF5A2A)]);
    _circle(canvas, 42, _ring(3, grad: const [Color(0xFFFFD27A), Color(0xFFE0502A)]));
  }

  void _inferno(Canvas canvas) {
    const glow = MaskFilter.blur(BlurStyle.normal, 3);
    _circle(canvas, 41, _ring(7, color: const Color(0xFF8C1B10)));
    _flames(canvas, count: 16, height: 12, grad: const [Color(0xFFFF4D2E), Color(0xFFFF9A3C), Color(0xFFFFD27A)], radius: 44);
    _circle(canvas, 42, _ring(4, grad: const [Color(0xFFFFE08A), Color(0xFFE0381F)]));
    _circle(canvas, 37.5, _ring(1.6, color: const Color(0xFFFFC46B).withValues(alpha: 0.55 + 0.25 * math.sin(t * 2 * math.pi)))..maskFilter = glow);
    _embers(canvas);
  }

  /// The rarest frame: a gold ring wrapped in blue-white fire, with four stars. A year of nights.
  void _eternal(Canvas canvas) {
    const glow = MaskFilter.blur(BlurStyle.normal, 3.5);
    final pulse = 0.7 + 0.3 * math.sin(t * 2 * math.pi);
    _circle(canvas, 43, _ring(8, color: const Color(0xFF59B8FF).withValues(alpha: 0.5 * pulse))..maskFilter = glow);
    _flames(canvas, count: 20, height: 13, grad: const [Color(0xFF7FD4FF), Color(0xFFE6F7FF), Color(0xFFFFE08A)], radius: 45);
    _circle(canvas, 43, _ring(6, grad: _gold));
    for (int k = 0; k < 4; k++) {
      final a = k * math.pi / 2 + math.pi / 4;
      _diamond(canvas, Offset(60 + 43 * math.cos(a), 60 + 43 * math.sin(a)), 3.5, 4.5);
    }
    _embers(canvas);
  }

  void _cuffs(Canvas canvas) {
    const n = 14;
    final link = _ring(2.4, color: const Color(0xFFC0C4CC));
    for (int k = 0; k < n; k++) {
      final a = k * 2 * math.pi / n;
      canvas.save();
      canvas.translate(60 + 44 * math.cos(a), 60 + 44 * math.sin(a));
      canvas.rotate(a + math.pi / 2);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 12, height: 6), link);
      canvas.restore();
    }
    canvas.drawCircle(const Offset(60, 14), 10, _ring(5, color: const Color(0xFF8A8F99)));
    canvas.drawCircle(const Offset(60, 14), 10, _ring(1.5, color: const Color(0xFFE6E9EE)));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(55, 22, 10, 6), const Radius.circular(2)),
        Paint()..color = const Color(0xFF8A8F99));
  }

  void _stamp(Canvas canvas) {
    _circle(canvas, 43, _ring(4, color: K.stamp));
    _dashed(canvas, 48, _ring(1.5, color: K.stamp), const [3, 3]);
    canvas.save();
    canvas.translate(60, 106);
    canvas.rotate(-12 * math.pi / 180);
    final tag = RRect.fromRectAndRadius(const Rect.fromLTWH(-26, -10, 52, 20), const Radius.circular(4));
    canvas.drawRRect(tag, Paint()..color = K.night);
    canvas.drawRRect(tag, _ring(2.5, color: K.stamp));
    final tp = TextPainter(
      text: TextSpan(text: 'حل شد', style: TextStyle(fontFamily: kFont, fontSize: 13, fontWeight: FontWeight.w900, color: K.stamp)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  void _neon(Canvas canvas) {
    final pulse = 0.75 + 0.25 * math.sin(t * 2 * math.pi);
    const glow = MaskFilter.blur(BlurStyle.normal, 3);
    _circle(canvas, 42, _ring(6, color: const Color(0xFF2EE6D6).withValues(alpha: pulse))..maskFilter = glow);
    _circle(canvas, 42, _ring(2.5, color: const Color(0xFF7FFFF2)));
    _dashed(canvas, 47, _ring(2, color: const Color(0xFFFF3DCB).withValues(alpha: pulse))..maskFilter = glow, const [40, 14]);
    _dashed(canvas, 47, _ring(1.2, color: const Color(0xFFFF8BE6)), const [40, 14]);
  }

  @override
  bool shouldRepaint(covariant FramePainter old) => old.frame != frame || old.t != t || old.behind != behind;
}
