import 'package:flutter/material.dart';

import '../theme.dart';
import 'glyphs.dart';

/// The two actions of a case: the gold «کمک» and the red «متهم کن» (the main one). The same pair under the case page and
/// under the interrogation.
class CaseActions extends StatelessWidget {
  const CaseActions({super.key, required this.onHelp, required this.onAccuse, this.tools = const [], this.helpKey, this.accuseKey, this.glow = false});
  final VoidCallback? onHelp, onAccuse;

  /// the tools in hand, each (kind, count): drawn as the tool's own mark with its number; none: a lamp
  final List<(String, int)> tools;
  final Key? helpKey, accuseKey;

  /// the detective looks stuck: «کمک کارآگاه» lights up in solid gold and «متهم کن» steps back
  final bool glow;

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
          flex: 3,
          child: KeyedSubtree(
            key: helpKey,
            child: Semantics(
              button: true,
              label: 'کمک کارآگاه',
              child: _button(
                color: glow ? K.brass : K.brass.withValues(alpha: 0.16),
                border: Border.all(color: K.brass, width: 1.5),
                shadow: glow
                    ? [
                        BoxShadow(color: K.brass.withValues(alpha: 0.22), spreadRadius: 4),
                        BoxShadow(color: K.brass.withValues(alpha: 0.55), blurRadius: 26),
                      ]
                    : null,
                onTap: onHelp,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  // one line always: a two-digit count never pushes a chip under the others, the row shrinks instead
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(key: const ValueKey('help-tools'), mainAxisSize: MainAxisSize.min, children: [
                      if (tools.isEmpty || glow) ...[
                        Icon(Icons.lightbulb_outline_rounded, color: glow ? K.ink : K.brass, size: 20),
                        const SizedBox(width: 8),
                      ],
                      Text(glow ? 'کمک کارآگاه' : 'کمک', style: tBody(16, color: glow ? K.ink : K.brass, w: FontWeight.w900).copyWith(height: 1.3)),
                      for (final (kind, n) in tools) ...[
                        const SizedBox(width: 10),
                        Row(key: ValueKey('help-tool-$kind'), mainAxisSize: MainAxisSize.min, children: [
                          ToolGlyph(kind, size: 18, color: glow ? K.ink : K.brass),
                          const SizedBox(width: 3),
                          Container(
                            constraints: const BoxConstraints(minWidth: 24, minHeight: 20),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: glow ? Colors.transparent : K.brass, borderRadius: BorderRadius.circular(99)),
                            child: Text(n > 99 ? '+${fa(99)}' : fa(n),
                                maxLines: 1, softWrap: false, style: tBody(11.5, color: K.ink, w: FontWeight.w900).copyWith(height: 1.3)),
                          ),
                        ]),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: KeyedSubtree(
            key: accuseKey,
            child: _button(
              color: glow ? K.night3 : K.stamp,
              shadow: glow ? null : [BoxShadow(color: K.stamp.withValues(alpha: 0.32), blurRadius: 22, offset: const Offset(0, 8))],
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
