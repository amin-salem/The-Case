import 'package:flutter/material.dart';

import '../models/models.dart';
import '../models/tools.dart';
import '../theme.dart';
import 'glyphs.dart';
import 'kit_card.dart';

/// The three hint steps, by what they give (the hint TEXT stays in the case file).
const kHintNames = ['جهت فکر', 'مدرک کلیدی', 'تقریباً جواب'];
const _hintWhat = [
  'یه جهت فکر بهت می‌ده تا از کجا شروع کنی.',
  'مدرکی که باید روش تمرکز کنی رو نشون می‌ده.',
  'تقریباً جواب رو می‌گه؛ آخرین کمک.',
];
const _toolWhat = {
  'magnifier': 'یه مدرک بی‌ربط رو کنار می‌ذاره.',
  'fingerprint': 'یه ردِ فیزیکیِ تازه از یه مظنون.',
  'camera': 'یه مشاهده‌ی تازه از یه مظنون.',
};

/// One row of the «کمک کارآگاه» sheet: a tool or a hint, with what it gives and what it costs.
class HelpOption {
  const HelpOption({
    required this.id,
    required this.icon,
    required this.title,
    required this.what,
    required this.price,
    required this.plaque,
    this.free = false,
    this.stock = 0,
    this.locked = false,
    this.done = false,
    this.tool,
    this.hintIndex,
  });

  /// `magnifier`, `fingerprint`, `camera`, `hint1`, `hint2`, `hint3`.
  final String id;
  final IconData icon;
  final String title, what;
  final int price;

  /// true when taking it costs a plaque (hints 2 and 3 only; tools and hint 1 never do)
  final bool plaque;

  /// the one-time free tool, or a tool already in the bag: no coins are spent
  final bool free;
  final int stock;

  /// a hint whose earlier step is not taken yet
  final bool locked;

  /// already taken / used on this case
  final bool done;
  final ToolInfo? tool;
  final int? hintIndex;

  bool get isHint => hintIndex != null;
  bool get isTool => const ['magnifier', 'fingerprint', 'camera'].contains(id);
  bool get selectable => !locked && !done;
}

/// All helps, in the order of the board: magnifier, hint 1, fingerprint, camera, hint 2, hint 3.
/// Tools appear only when the server says the case supports them (`tray.daily`, `enabled`, `available`).
List<HelpOption> buildHelpOptions(Progress p, ToolTray? tray, {bool vipFree = false}) {
  HelpOption? tool(String kind) {
    final t = tray?.byKind(kind);
    if (tray == null || !tray.daily || !tray.enabled || t == null || !t.available) return null;
    return HelpOption(
      id: kind,
      icon: Icons.search_rounded, // tools draw their own glyph
      title: t.title,
      what: _toolWhat[kind] ?? t.desc,
      price: t.price,
      plaque: false,
      free: t.hasOne,
      stock: t.count,
      done: t.used,
      locked: !t.usable && !t.used,
      tool: t,
    );
  }

  HelpOption? hint(int i) {
    if (i >= p.hintCosts.length) return null;
    return HelpOption(
      id: 'hint${i + 1}',
      icon: Icons.lightbulb_rounded,
      title: kHintNames[i.clamp(0, 2)],
      what: _hintWhat[i.clamp(0, 2)],
      price: p.hintCosts[i],
      plaque: i >= 1,
      free: i == 0 && vipFree && p.hints.isEmpty,
      done: i < p.hints.length,
      locked: i > p.hints.length,
      hintIndex: i,
    );
  }

  return [
    for (final o in [tool('magnifier'), hint(0), tool('fingerprint'), tool('camera'), hint(1), hint(2)])
      if (o != null) o,
  ];
}

/// How many of the one-time free tools can still be used here (the badge «N رایگان» on the help button).
int freeHelpCount(ToolTray? tray) {
  if (tray == null || !tray.daily || !tray.enabled) return 0;
  return tray.tools.where((t) => t.available && t.usable && t.freeAvailable && t.count == 0).length;
}

/// The tools in hand for the help button: (kind, how many). A tool with none in stock but a free one still shows «۱»;
/// a tool the player would have to buy is left out.
List<(String, int)> helpToolChips(ToolTray? tray) {
  if (tray == null || !tray.daily || !tray.enabled) return const [];
  return [
    for (final t in tray.tools)
      if (t.available && t.usable && (t.count > 0 || t.freeAvailable)) (t.kind, t.count > 0 ? t.count : 1),
  ];
}

/// The rows the sheet draws: every tool, and of the hints only the next one to take.
List<HelpOption> shownHelpOptions(List<HelpOption> options, int hintsTaken) =>
    [for (final o in options) if (!o.isHint || o.hintIndex == hintsTaken) o];

/// The «کمک کارآگاه» sheet. Tapping a row selects it; the button at the bottom spends. Returns the chosen option, or null
/// when closed. [kit] adds the «کیف کارآگاه» card; tapping it returns an option with id `kit`.
/// The caller does the buying (the server is the boss of coins and prices).
Future<HelpOption?> showHelpSheet(
  BuildContext context, {
  required List<HelpOption> options,
  required int hintsTaken,
  required int coins,
  String? preselect,
  KitOffer? kit,
}) {
  return showModalBottomSheet<HelpOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: K.night2,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _HelpSheet(options: shownHelpOptions(options, hintsTaken), preselect: preselect, kit: kit),
  );
}

class _HelpSheet extends StatefulWidget {
  const _HelpSheet({required this.options, this.preselect, this.kit});
  final List<HelpOption> options;
  final String? preselect;
  final KitOffer? kit;

  @override
  State<_HelpSheet> createState() => _HelpSheetState();
}

class _HelpSheetState extends State<_HelpSheet> {
  String? _sel;

  @override
  void initState() {
    super.initState();
    final pre = widget.preselect;
    if (pre != null && widget.options.any((o) => o.id == pre && o.selectable)) _sel = pre;
  }

  HelpOption? get _chosen {
    for (final o in widget.options) {
      if (o.id == _sel) return o;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen;
    final kit = widget.kit;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF45464A), borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: 12),
          Text('کمک کارآگاه', style: tBody(20, w: FontWeight.w900)),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              key: const ValueKey('help-list'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final o in widget.options) _row(o),
                if (kit != null && kit.enabled && kit.price > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: KitCard(
                      key: const ValueKey('help-kit'),
                      kit: kit,
                      onTap: () => Navigator.of(context).pop(HelpOption(
                          id: 'kit', icon: Icons.work_rounded, title: 'کیف کارآگاه', what: '', price: kit.price, plaque: false)),
                    ),
                  ),
              ]),
            ),
          ),
          if (chosen != null) ...[const SizedBox(height: 10), _confirm(chosen)],
        ]),
      ),
    );
  }

  Widget _trailing(HelpOption o) {
    if (o.done) return const Icon(Icons.check_circle_rounded, color: K.ok, size: 22);
    if (o.locked) return const SizedBox.shrink();
    if (o.isTool && o.stock > 0) {
      return Container(
        height: 30,
        constraints: const BoxConstraints(minWidth: 30),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
        child: Text('×${fa(o.stock)}', style: tBody(13, color: K.ink, w: FontWeight.w900).copyWith(height: 1.3)),
      );
    }
    if (o.free) return Text('رایگان', style: tBody(14, color: K.ok, w: FontWeight.w900));
    return CoinPrice(o.price, size: 14);
  }

  Widget _row(HelpOption o) {
    final on = o.id == _sel;
    final off = !o.selectable;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: off ? 0.5 : 1,
        child: InkWell(
          key: ValueKey('help-opt-${o.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: off ? null : () => setState(() => _sel = o.id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: on ? K.brass.withValues(alpha: 0.16) : K.night3,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: on ? K.brass : K.night3, width: 1.5),
            ),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: K.night, shape: BoxShape.circle),
                child: o.isTool ? ToolGlyph(o.id, size: 22) : const Icon(Icons.lightbulb_outline_rounded, color: K.brass, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.title, style: tBody(15, w: FontWeight.w900).copyWith(height: 1.4)),
                  Text(o.what, style: tBody(12, color: K.textSoft).copyWith(height: 1.5)),
                  // only a help that costs a plaque says so
                  if (o.plaque && !o.done)
                    Text('−۱ پلاک', key: ValueKey('help-tag-${o.id}'), style: tBody(11, color: K.stamp, w: FontWeight.w800).copyWith(height: 1.4)),
                ]),
              ),
              const SizedBox(width: 8),
              _trailing(o),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _confirm(HelpOption o) {
    final label = o.free || (o.isTool && o.stock > 0) ? '${o.title} · بگیر' : '${o.title} · ${fa(o.price)} سکه';
    return InkWell(
      key: const ValueKey('help-confirm'),
      onTap: () => Navigator.of(context).pop(o),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(16)),
        child: Text(label, style: tBody(15, color: K.ink, w: FontWeight.w900).copyWith(height: 1.3)),
      ),
    );
  }
}

/// The small non-blocking card above the bottom bar: what one help would do, one tap to open it, one tap to close.
class HelpNudgeStrip extends StatelessWidget {
  const HelpNudgeStrip({super.key, required this.text, required this.action, required this.onTap, required this.onClose, this.kind, this.title});
  final String text, action;

  /// the tool the nudge is about (null: a hint), and its name under the line
  final String? kind, title;
  final VoidCallback onTap, onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: K.night3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: K.brass, width: 1.5),
      ),
      child: Row(children: [
        Expanded(
          child: InkWell(
            key: const ValueKey('help-nudge-tap'),
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: K.brass.withValues(alpha: 0.16), shape: BoxShape.circle),
                  child: kind != null ? ToolGlyph(kind!, size: 22) : const Icon(Icons.lightbulb_outline_rounded, color: K.brass, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(text, style: tBody(13.5, w: FontWeight.w900).copyWith(height: 1.5)),
                    if (title != null) Text(title!, style: tBody(11.5, color: K.textSoft).copyWith(height: 1.4)),
                  ]),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(12)),
                  child: Text(action, style: tBody(13, color: K.ink, w: FontWeight.w900).copyWith(height: 1.3)),
                ),
              ]),
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('help-nudge-close'),
          tooltip: 'بستن',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: const Icon(Icons.close_rounded, size: 18, color: K.textSoft),
          onPressed: onClose,
        ),
      ]),
    );
  }
}
