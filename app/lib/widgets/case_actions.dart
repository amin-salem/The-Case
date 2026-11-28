import 'package:flutter/material.dart';

import '../theme.dart';

/// The two actions of a case: the gold «کمک» and the red «متهم کن» (the main one). The same pair under the case page and
/// under the interrogation.
class CaseActions extends StatelessWidget {
  const CaseActions({super.key, required this.onHelp, required this.onAccuse, this.badge = 0, this.helpKey, this.accuseKey});
  final VoidCallback? onHelp, onAccuse;

  /// tools in hand (and the free one); hidden at zero
  final int badge;
  final Key? helpKey, accuseKey;

  Widget _button({required Color color, required VoidCallback? onTap, required Widget child, Border? border, List<BoxShadow>? shadow}) =>
      Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: shadow),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: border),
                child: child,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(children: [
        Expanded(
          child: KeyedSubtree(
            key: helpKey,
            child: Semantics(
              button: true,
              label: 'کمک کارآگاه',
              child: _button(
                color: K.brass.withValues(alpha: 0.16),
                border: Border.all(color: K.brass, width: 1.5),
                onTap: onHelp,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.lightbulb_outline_rounded, color: K.brass, size: 20),
                  const SizedBox(width: 8),
                  Text('کمک', style: tBody(16, color: K.brass, w: FontWeight.w900).copyWith(height: 1.3)),
                  if (badge > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      key: const ValueKey('help-count-badge'),
                      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
                      child: Text(fa(badge), style: tBody(11.5, color: K.ink, w: FontWeight.w900).copyWith(height: 1.3)),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: KeyedSubtree(
            key: accuseKey,
            child: _button(
              color: K.stamp,
              shadow: [BoxShadow(color: K.stamp.withValues(alpha: 0.32), blurRadius: 22, offset: const Offset(0, 8))],
              onTap: onAccuse,
              child: Text('متهم کن', style: tBody(16, color: const Color(0xFFFFF6EE), w: FontWeight.w900).copyWith(height: 1.3)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// A round suspect face with a ring: lit and in colour once the detective has talked to them, grey before.
class SuspectRing extends StatelessWidget {
  const SuspectRing({super.key, required this.child, required this.lit, this.width = 2, this.color});
  final Widget child;
  final bool lit;
  final double width;
  final Color? color;

  static const grey = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(width),
        decoration: BoxDecoration(shape: BoxShape.circle, color: color ?? (lit ? K.brass : const Color(0xFF45464A))),
        child: lit ? child : ColorFiltered(colorFilter: grey, child: child),
      );
}
