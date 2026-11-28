import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import 'case_actions.dart';
import 'character.dart';

const Set<String> _titles = {
  'مهندس', 'دکتر', 'حاج', 'حاجی', 'آقای', 'خانم', 'مش', 'کشیش', 'استاد', 'سرکار', 'سرگرد', 'آقا', 'مرحوم',
};

/// The name people use for a suspect in a sentence: the first word, without a title («دکتر», «حاج»...).
/// Falls back to the whole name when nothing else is left.
String suspectFirstName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  for (final p in parts) {
    if (!_titles.contains(p) && p.length >= 2) return p;
  }
  return name.trim();
}

/// The surname of a suspect («حکیمی» for «جمشید حکیمی»), or null when the name is a single word. Cards in newer cases often
/// say only the surname («عبدی ساعت ۹ آمد»). Used only when it is unique among the suspects, at least 3 letters long and
/// not the first name of another suspect, so a family or a shared word never shows the wrong portrait.
String? suspectSurname(Suspect s, List<Suspect> all) {
  final parts = s.name.trim().split(RegExp(r'\s+'));
  if (parts.length < 2) return null;
  final last = parts.last;
  if (last.length < 3 || _titles.contains(last)) return null;
  for (final o in all) {
    if (identical(o, s) || o.id == s.id) continue;
    final op = o.name.trim().split(RegExp(r'\s+'));
    if (op.last == last || suspectFirstName(o.name) == last) return null;
  }
  return last;
}

/// The suspects that a piece of text names (by first name, surname or full name), in the order of the suspect list.
List<Suspect> suspectsNamedIn(String text, List<Suspect> all) {
  const letter = r'[\p{L}‌]';
  final found = <Suspect>[];
  for (final s in all) {
    for (final n in {suspectFirstName(s.name), s.name.trim(), suspectSurname(s, all)}) {
      if (n == null) continue;
      if (n.length < 2) continue;
      // not inside a longer word; «کاوه‌ی» (name + ZWNJ + ی) still counts, «علی‌اصغر» does not count as «علی»
      final re = RegExp('(?<!$letter)${RegExp.escape(n)}(?!\\p{L}|\u200c[^\\sی.,،؛:!؟?«»()-])', unicode: true);
      if (re.hasMatch(text)) {
        found.add(s);
        break;
      }
    }
  }
  return found;
}

/// The people of the case in one row of faces: lit once the detective has talked to them, grey before. A newcomer of the
/// second day carries a red dot. A tap opens the interrogation.
class CastStrip extends StatelessWidget {
  const CastStrip({super.key, required this.suspects, required this.onOpen, this.talked = const {}});
  final List<Suspect> suspects;
  final void Function(Suspect) onOpen;

  /// ids of the suspects the detective has already asked something
  final Set<String> talked;

  static const double _item = 54, _gap = 6;

  @override
  Widget build(BuildContext context) {
    if (suspects.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      final fits = suspects.length * (_item + _gap) <= box.maxWidth;
      final faces = [for (final s in suspects) _face(s)];
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: KeyedSubtree(
          key: const ValueKey('cast-rail'),
          child: fits
              ? Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: faces)
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final f in faces) Padding(padding: const EdgeInsetsDirectional.only(end: _gap), child: f),
                  ]),
                ),
        ),
      );
    });
  }

  Widget _face(Suspect s) {
    final lit = talked.contains(s.id);
    return Semantics(
      button: true,
      label: s.isNewcomer ? '${s.name}، تازه · روز دوم' : s.name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onOpen(s),
        child: SizedBox(
          width: _item,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              SuspectRing(lit: lit, child: SuspectPortrait(s.avatar, size: 46, circle: true)),
              if (s.isNewcomer)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    key: ValueKey('newcomer-${s.id}'),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: K.stamp, shape: BoxShape.circle, border: Border.all(color: K.night, width: 2)),
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            Text(suspectFirstName(s.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tBody(11, color: lit ? K.text : K.textSoft, w: FontWeight.w700).copyWith(height: 1.4)),
          ]),
        ),
      ),
    );
  }
}

/// A small chip: a 24 px portrait and the first name. Tapping it opens the suspect peek.
class SuspectChip extends StatelessWidget {
  const SuspectChip({super.key, required this.suspect, required this.onTap});
  final Suspect suspect;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(3, 3, 10, 3),
        decoration: BoxDecoration(
          color: K.paperDark,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: K.inkSoft.withValues(alpha: 0.35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SuspectPortrait(suspect.avatar, size: 24, circle: true),
          const SizedBox(width: 6),
          Text(suspectFirstName(suspect.name), style: tBody(12, color: K.ink, w: FontWeight.w700).copyWith(height: 1.3)),
        ]),
      ),
    );
  }
}

/// The bottom sheet behind a chip: larger portrait, name, role · age, the intro line, and a way to the full file.
Future<void> showSuspectPeek(BuildContext context, Suspect s, {required VoidCallback onFull}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: K.night2,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SuspectPortrait(s.avatar, size: 96),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(s.name, style: tDisplay(20)),
                Text('${fa(s.age)} ساله', style: tBody(12.5, color: K.brass, w: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(s.intro.isNotEmpty ? s.intro : s.role, style: tBody(14, color: K.text)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: GhostButton(label: 'بستن', onTap: () => Navigator.pop(ctx))),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: StampButton(
                label: 'برگه‌ی کامل مظنون',
                height: 48,
                onTap: () {
                  Navigator.pop(ctx);
                  onFull();
                },
              ),
            ),
          ]),
        ]),
      ),
    ),
  );
}
