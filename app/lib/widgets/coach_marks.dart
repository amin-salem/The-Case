import 'package:flutter/material.dart';

import '../theme.dart';

/// A dimmed layer with a hole around one target (found by its GlobalKey) and a small
/// paper note next to it: step N of M, a title, a line, «رد کن» and «بعدی» / «فهمیدم».
class CoachMarks extends StatefulWidget {
  const CoachMarks({
    super.key,
    required this.step,
    required this.targets,
    required this.steps,
    required this.onNext,
    required this.onSkip,
    this.nextLabel,
    this.skipLabel,
    this.showCounter = true,
    this.paperNote = false,
    this.fresh = false,
    this.dots,
  });

  /// Per step: its place and how many dots (a long guide counts the steps of one topic). Null: one dot per step.
  final List<(int, int)>? dots;

  /// The note of docs/design-system (CoachMark): progress dots from the right, a text «رد کردن» and a dark button. [fresh] adds the
  /// «تازه» tag and a faint ring around the target.
  final bool paperNote, fresh;

  /// Optional button texts and the «N از M» counter, for a single-step spotlight (the help teaching).
  final String? nextLabel, skipLabel;
  final bool showCounter;

  final int step;
  final List<GlobalKey> targets;
  final List<(String, String)> steps;
  final VoidCallback onNext, onSkip;

  @override
  State<CoachMarks> createState() => _CoachMarksState();
}

class _CoachMarksState extends State<CoachMarks> {
  final _self = GlobalKey();
  Rect? _hole;

  @override
  void initState() {
    super.initState();
    _measureSoon();
  }

  @override
  void didUpdateWidget(covariant CoachMarks old) {
    super.didUpdateWidget(old);
    if (old.step != widget.step) {
      if (widget.paperNote && widget.targets[old.step] != widget.targets[widget.step]) _hole = null; // the next target may not be on screen
      _measureSoon();
    }
  }

  /// The targets are laid out by now (or after the tab switch settles), so measure after the frame.
  void _measureSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    Future<void>.delayed(const Duration(milliseconds: 350), _measure);
  }

  void _measure() {
    if (!mounted) return;
    final i = widget.step;
    if (i < 0 || i >= widget.targets.length) return;
    final target = widget.targets[i].currentContext?.findRenderObject();
    final me = _self.currentContext?.findRenderObject();
    if (target is! RenderBox || me is! RenderBox || !target.hasSize || !me.hasSize || !target.attached) return;
    final topLeft = me.globalToLocal(target.localToGlobal(Offset.zero)); // the target may live under another route
    final r = (topLeft & target.size).inflate(6);
    if (r != _hole) setState(() => _hole = r);
  }

  (int, int) get _dots {
    final d = widget.dots;
    return d != null && widget.step < d.length ? d[widget.step] : (widget.step, widget.steps.length);
  }

  Widget _paperNote(String title, String text, bool last) => Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: K.paper,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (widget.fresh)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: K.stamp, borderRadius: BorderRadius.circular(10)),
                child: Text('تازه', style: Ts.micro.copyWith(color: Colors.white)),
              ),
            Text(title, style: Ts.displayM.copyWith(color: K.ink)),
            const SizedBox(height: 8),
            Text(text, style: Ts.body.copyWith(color: K.ink)),
            const SizedBox(height: 12),
            Row(children: [
              if (widget.showCounter)
                for (var i = 0; i < _dots.$2; i++)
                  Container(
                    width: i == _dots.$1 ? 16 : 8,
                    height: 8,
                    margin: const EdgeInsetsDirectional.only(end: 4),
                    decoration: BoxDecoration(color: i <= _dots.$1 ? K.kraftDark : K.kraft.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(99)),
                  ),
              Expanded(child: Align(alignment: AlignmentDirectional.centerEnd, child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
              TextButton(
                key: const ValueKey('guide-skip'),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: K.inkSoft),
                onPressed: widget.onSkip,
                child: Text(widget.skipLabel ?? 'رد کردن', style: Ts.body.copyWith(color: K.inkSoft)),
              ),
              const SizedBox(width: 4),
              FilledButton(
                key: const ValueKey('guide-next'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size(44, 44), backgroundColor: K.ink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: widget.onNext,
                child: Text(widget.nextLabel ?? (last ? 'فهمیدم' : 'بعدی'), style: Ts.button.copyWith(color: K.paper)),
              ),
              ])))),
            ]),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final (title, text) = widget.steps[step];
    final last = step == widget.steps.length - 1;
    return LayoutBuilder(
      key: _self,
      builder: (context, box) {
        final hole = _hole;
        // the note sits under a target in the top half, above one in the bottom half
        final below = hole == null || hole.center.dy < box.maxHeight / 2;
        final note = widget.paperNote ? _paperNote(title, text, last) : Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: K.paper,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 18, offset: Offset(0, 8))],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (widget.showCounter)
                Text('${fa(step + 1)} از ${fa(widget.steps.length)}', style: tBody(12, color: K.inkSoft, w: FontWeight.w700)),
              Text(title, style: tDisplay(20, color: K.ink)),
              const SizedBox(height: 4),
              Text(text, style: tBody(14, color: K.ink)),
              const SizedBox(height: 10),
              Row(children: [
                TextButton(
                  onPressed: widget.onSkip,
                  style: TextButton.styleFrom(foregroundColor: K.inkSoft),
                  child: Text(widget.skipLabel ?? 'رد کن', style: tBody(14, color: K.inkSoft, w: FontWeight.w700)),
                ),
                const Spacer(),
                StampButton(label: widget.nextLabel ?? (last ? 'فهمیدم' : 'بعدی'), height: 42, onTap: widget.onNext),
              ]),
            ]),
          ),
        );
        return Stack(children: [
          // the dim layer swallows taps, so the player goes through the steps (or skips)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: CustomPaint(painter: _HolePainter(hole, scrim: widget.paperNote ? K.scrim : const Color(0xB3000000), ring: widget.fresh)),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: below ? (hole == null ? box.maxHeight * 0.3 : hole.bottom + 14) : null,
            bottom: below ? null : box.maxHeight - hole.top + 14,
            child: note,
          ),
        ]);
      },
    );
  }
}

class _HolePainter extends CustomPainter {
  _HolePainter(this.hole, {required this.scrim, required this.ring});
  final Rect? hole;
  final Color scrim;
  final bool ring;

  @override
  void paint(Canvas c, Size s) {
    final all = Path()..addRect(Offset.zero & s);
    final h = hole;
    if (h == null) {
      c.drawPath(all, Paint()..color = scrim);
      return;
    }
    final rr = RRect.fromRectAndRadius(h, const Radius.circular(14));
    c.drawPath(Path.combine(PathOperation.difference, all, Path()..addRRect(rr)), Paint()..color = scrim);
    if (ring) {
      c.drawRRect(
          rr.inflate(8),
          Paint()
            ..color = K.brass.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
    c.drawRRect(
        rr,
        Paint()
          ..color = K.brass
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(covariant _HolePainter old) => old.hole != hole || old.ring != ring;
}
