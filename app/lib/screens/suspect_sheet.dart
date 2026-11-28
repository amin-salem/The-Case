import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/case_clock.dart';
import '../theme.dart';
import '../widgets/character.dart';
import '../widgets/whats_new_ui.dart';
import '../services/whats_new.dart';
import '../widgets/case_actions.dart';
import '../widgets/glyphs.dart';
import '../widgets/typewriter.dart';
import 'case_screen.dart';

/// Interrogation: the suspect talks (animated), the player asks questions
/// and marks them as suspicious / innocent. Returns the new mark.
/// Weekend case (new format): what the sheet needs to let the player show evidence cards to this suspect.
class WeekendShow {
  WeekendShow({required this.caseId, required this.evidence, required this.shows, required this.left, this.onProgress});
  final String caseId;
  final List<Evidence> evidence;
  final List<ShowNote> shows;
  final int left;
  final void Function(Progress)? onProgress;
}

Future<SuspectMark?> showSuspect(BuildContext context, Suspect s, SuspectMark mark,
    {void Function(SuspectMark)? onMark,
    WeekendShow? weekend,
    Future<void> Function(Suspect, int)? onLinkClaim,
    List<SuspectFinding> findings = const [],
    Set<int> asked = const {},
    void Function(int)? onAsked,
    List<SheetTool> tools = const [],
    Future<(List<SuspectFinding>, List<SheetTool>)> Function(String kind)? onTool,
    List<(String, int)> helpTools = const [],
    VoidCallback? onHelp,
    VoidCallback? onAccuse}) {
  return showModalBottomSheet<SuspectMark>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true, // keeps the top below the status bar; the sheet pads its own bottom
    backgroundColor: Colors.transparent,
    builder: (_) => _SuspectSheet(
        s: s,
        mark: mark,
        onMark: onMark,
        weekend: weekend,
        onLinkClaim: onLinkClaim,
        findings: findings,
        asked: asked,
        onAsked: onAsked,
        tools: tools,
        onTool: onTool,
        helpTools: helpTools,
        onHelp: onHelp,
        onAccuse: onAccuse),
  );
}

/// A tool that can look at this suspect (fingerprint reader, camera): in hand, free or sold for coins.
class SheetTool {
  const SheetTool(this.kind, this.title, {this.price = 0, this.count = 0, this.free = false});
  final String kind, title;
  final int price, count;
  final bool free;
}

/// What a detective tool (camera, fingerprint reader) found about this suspect: the tool kind and the server's text.
class SuspectFinding {
  const SuspectFinding(this.kind, this.text);
  final String kind, text;
}

/// A finding for the small list in the sheet: the same sentence is never shown twice, and at most the first two
/// sentences are kept. Display only; the case content and the server's answer are untouched.
String shortFinding(String text) {
  final seen = <String>[];
  for (final part in text.trim().split(RegExp(r'(?<=[.!؟?۔])\s+'))) {
    final t = part.trim();
    if (t.isNotEmpty && !seen.contains(t)) seen.add(t);
    if (seen.length == 2) break;
  }
  return seen.join(' ');
}

class _SuspectSheet extends StatefulWidget {
  const _SuspectSheet(
      {required this.s,
      required this.mark,
      this.onMark,
      this.weekend,
      this.onLinkClaim,
      this.findings = const [],
      this.asked = const {},
      this.onAsked,
      this.tools = const [],
      this.onTool,
      this.helpTools = const [],
      this.onHelp,
      this.onAccuse});
  final List<SuspectFinding> findings;
  final Set<int> asked;
  final void Function(int)? onAsked;
  final List<SheetTool> tools;
  final Future<(List<SuspectFinding>, List<SheetTool>)> Function(String)? onTool;
  final List<(String, int)> helpTools;
  final VoidCallback? onHelp, onAccuse;
  final Future<void> Function(Suspect, int)? onLinkClaim;
  final WeekendShow? weekend;
  final Suspect s;
  final SuspectMark mark;
  /// Called at once on every tap, so the mark is kept even if the sheet is swiped away.
  final void Function(SuspectMark)? onMark;

  @override
  State<_SuspectSheet> createState() => _SuspectSheetState();
}

class _SuspectSheetState extends State<_SuspectSheet> {
  late SuspectMark _mark = widget.mark;
  int _asked = -1; // -1 = the first statement
  bool _talking = true;
  late final Set<int> _seen = {...widget.asked};
  late List<SuspectFinding> _findings = widget.findings;
  late List<SheetTool> _tools = widget.tools;
  int _turn = 0; // new Typewriter each time a question is asked

  // weekend case: evidence shown to this suspect
  late List<ShowNote> _shows = [...?widget.weekend?.shows];
  late int _left = widget.weekend?.left ?? 0;
  String? _showTitle, _showLine; // the card just shown and what the suspect said
  bool _showing = false;

  String get _line => _showLine ?? (_asked < 0 ? widget.s.statement : widget.s.questions[_asked].a);

  Future<void> _pickEvidence() async {
    WhatsNew.i.tagOpened('show_evidence');
    final w = widget.weekend!;
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: K.night2,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16), children: [
          Text('کدوم مدرک رو نشونش بدی؟', style: tDisplay(18)),
          const SizedBox(height: 4),
          Text(_left > 0 ? '${fa(_left)} مدرک نمایش مانده' : 'مدرک نمایشی نمونده؛ مدارکی که قبلاً نشونش دادی رایگانه',
              style: tBody(12.5, color: K.textSoft)),
          const SizedBox(height: 10),
          for (final e in w.evidence)
            Builder(builder: (_) {
              final done = _shows.any((x) => x.evidence == e.id);
              final locked = !done && _left <= 0;
              return Opacity(
                opacity: locked ? 0.45 : 1,
                child: ListTile(
                  onTap: locked ? null : () => Navigator.pop(ctx, e.id),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  leading: Icon(done ? Icons.check_circle_rounded : Icons.description_rounded, color: done ? K.ok : K.brass),
                  title: Text(e.title, style: tBody(14.5, w: FontWeight.w700)),
                  subtitle: Text(done ? 'قبلاً نشونش دادی؛ دوباره شنیدن رایگانه' : 'نشان بده',
                      style: tBody(12, color: K.textSoft)),
                ),
              );
            }),
        ]),
      ),
    );
    if (id == null || !mounted) return;
    final e = w.evidence.firstWhere((x) => x.id == id);
    setState(() => _showing = true);
    try {
      final r = await Api.i.showEvidence(w.caseId, widget.s.id, id);
      if (!mounted) return;
      if (r.progress != null) {
        w.onProgress?.call(r.progress!);
        _shows = [...r.progress!.shows];
        _left = r.progress!.showsLeft;
      }
      setState(() {
        _showTitle = e.title;
        _showLine = r.text;
        _talking = true;
        _turn++;
      });
    } on ApiException catch (ex) {
      if (mounted) toast(context, Api.errorText(ex.code));
    } finally {
      if (mounted) setState(() => _showing = false);
    }
  }

  // Everyone gets nervous on the second question, so the face never gives the culprit away.
  Mood get _mood => _talking ? (_asked == 1 ? Mood.nervous : Mood.calm) : (_asked == 1 ? Mood.nervous : Mood.calm);

  void _ask(int i) {
    CaseClock.i.asked(widget.s.id, i);
    _askState(i);
    if (i >= 0) widget.onAsked?.call(i);
  }

  Future<void> _useTool(String kind) async {
    final r = await widget.onTool!(kind);
    if (mounted) {
      setState(() {
        _findings = r.$1;
        _tools = r.$2;
      });
    }
  }

  /// «کمک» and «متهم کن»: the sheet closes (the mark is kept) and the case page does the rest.
  void _leaveFor(VoidCallback then) {
    Navigator.pop(context, _mark);
    then();
  }

  void _askState(int i) => setState(() {
        _asked = i;
        _showLine = _showTitle = null;
        _talking = true;
        _turn++;
        if (i >= 0) _seen.add(i);
      });

  Widget _topBar(Suspect s) => Row(children: [
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            key: const ValueKey('suspect-back'),
            tooltip: 'برگشت',
            style: IconButton.styleFrom(backgroundColor: K.night3),
            onPressed: () => Navigator.pop(context, _mark),
            icon: const Icon(Icons.arrow_forward_rounded, color: K.text, size: 22),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text('بازجویی', style: tBody(16, w: FontWeight.w900))),
        Semantics(
          label: '${fa(_seen.length)} از ${fa(s.questions.length)} سؤال پرسیده شده',
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (int i = 0; i < s.questions.length; i++)
              Container(
                margin: const EdgeInsetsDirectional.only(start: 5),
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: i < _seen.length ? K.brass : const Color(0xFF3A3C41)),
              ),
          ]),
        ),
      ]);

  Widget _toolButton(SheetTool t) => Expanded(
        child: Material(
          color: K.night3,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            key: ValueKey('sheet-tool-${t.kind}'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => _useTool(t.kind),
            child: Container(
              height: 46,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  ToolGlyph(t.kind, size: 20),
                  const SizedBox(width: 8),
                  Text(t.title, style: tBody(13, w: FontWeight.w900).copyWith(height: 1.3)),
                  const SizedBox(width: 8),
                  if (t.count > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
                      child: Text('×${fa(t.count)}', style: tBody(11, color: K.ink, w: FontWeight.w900).copyWith(height: 1.5)),
                    )
                  else if (t.free)
                    Text('رایگان', style: tBody(12, color: K.ok, w: FontWeight.w900))
                  else
                    CoinPrice(t.price, size: 12),
                ]),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final help = widget.onHelp, accuse = widget.onAccuse;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.94),
      decoration: const BoxDecoration(
        color: K.night,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 6), child: _topBar(s)),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _header(s),
            const SizedBox(height: 12),
            // speech bubble
            Paper(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (_showTitle != null)
                  Text('تو: «$_showTitle» رو نشونش دادی.', style: tBody(13, color: K.inkSoft, w: FontWeight.w700))
                else if (_asked >= 0)
                  Text('تو: ${s.questions[_asked].q}', style: tBody(13, color: K.inkSoft, w: FontWeight.w700)),
                Typewriter(
                  '«$_line»',
                  key: ValueKey(_turn),
                  style: tBody(16.5, color: K.ink),
                  onDone: () {
                    if (mounted) setState(() => _talking = false);
                  },
                ),
              ]),
            ),
            if (widget.onLinkClaim != null && _showLine == null)
              Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(
                onPressed: () => widget.onLinkClaim!(s, _asked),
                icon: const Icon(Icons.add_link_rounded, size: 19), label: const Text('یادداشت و پیوند مدرک'))),
            const SizedBox(height: 12),
            for (int i = 0; i < s.questions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => _ask(i),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _seen.contains(i) ? K.night2 : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: _asked == i ? K.brass : _seen.contains(i) ? const Color(0xFF2B2D31) : K.brass.withValues(alpha: 0.45),
                          width: 1.5),
                    ),
                    child: Row(children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: K.brass.withValues(alpha: 0.16), shape: BoxShape.circle),
                        child: _seen.contains(i)
                            ? const Icon(Icons.check_rounded, color: K.brass, size: 15)
                            : Text('؟', style: tBody(13, color: K.brass, w: FontWeight.w900).copyWith(height: 1.2)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(s.questions[i].q, style: tBody(13.5, w: FontWeight.w700, color: _seen.contains(i) ? K.textSoft : K.text))),
                    ]),
                  ),
                ),
              ),
            if (_findings.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('یافته‌های ابزار', style: tBody(12, color: K.textSoft, w: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final f in _findings)
                Container(
                  key: ValueKey('suspect-finding-${f.kind}'),
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: K.night3, borderRadius: BorderRadius.circular(12)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.only(top: 2), child: ToolGlyph(f.kind, color: K.brass, size: 18)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(shortFinding(f.text), style: tBody(13, w: FontWeight.w700))),
                  ]),
                ),
              const SizedBox(height: 6),
            ],
            if (widget.onTool != null && _tools.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(children: [
                for (final (i, t) in _tools.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _toolButton(t),
                ],
              ]),
              const SizedBox(height: 8),
            ],
            if (widget.weekend != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: K.night3, borderRadius: BorderRadius.circular(12), border: Border.all(color: K.brass.withValues(alpha: 0.6))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const Icon(Icons.fact_check_rounded, color: K.brass),
                    const SizedBox(width: 8),
                    Text('نشان دادن مدرک', style: tBody(15, w: FontWeight.w900)),
                    const SizedBox(width: 8),
                    const NewTag('show_evidence'),
                    const Spacer(),
                    Text('${fa(_left)} مانده', style: tBody(12.5, color: K.textSoft)),
                  ]),
                  const SizedBox(height: 4),
                  Text('همه‌ی واکنش‌ها یکی نیست؛ شاید یکی لو بره.', style: tBody(12.5, color: K.textSoft)),
                  const SizedBox(height: 8),
                  StampButton(label: _showing ? 'صبر کن...' : 'یک مدرک نشونش بده', icon: Icons.visibility_rounded, onTap: _showing ? null : _pickEvidence),
                ]),
              ),
            ],
            if (_asked >= 0 || _showLine != null)
              TextButton(onPressed: () => _ask(-1), child: Text('دوباره شنیدن حرف اولش', style: tBody(13, color: K.textSoft))),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: K.night, borderRadius: BorderRadius.circular(12)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.psychology_alt_rounded, color: K.stamp, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text('انگیزه‌ی احتمالی: ${s.motive}', style: tBody(13.5, color: K.textSoft))),
              ]),
            ),
          ]),
            ),
          ),
          if (help != null && accuse != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
              child: CaseActions(tools: widget.helpTools, onHelp: () => _leaveFor(help), onAccuse: () => _leaveFor(accuse)),
            ),
        ]),
      ),
    );
  }

  void _toggleMark(SuspectMark m) {
    setState(() => _mark = _mark == m ? SuspectMark.none : m);
    widget.onMark?.call(_mark);
  }

  Widget _markButton(String label, SuspectMark m, Color color) {
    final on = _mark == m;
    return Expanded(
      child: InkWell(
        key: ValueKey('mark-${m.name}'),
        onTap: () => _toggleMark(m),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? color : K.night3, width: on ? 2 : 1),
          ),
          child: Text(label, style: tBody(12.5, color: on ? K.ink : K.text, w: FontWeight.w900).copyWith(height: 1.3)),
        ),
      ),
    );
  }

  /// The round portrait with its brass ring (lamp light behind the suspect).
  Widget _portraitFrame(double size) => Container(
        key: const ValueKey('suspect-portrait-frame'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: K.brass, width: 2.5),
          boxShadow: [
            BoxShadow(color: K.brass.withValues(alpha: 0.12), spreadRadius: 6),
            const BoxShadow(color: Color(0x8C000000), blurRadius: 22, offset: Offset(0, 8)),
          ],
          gradient: const RadialGradient(center: Alignment(0, -0.6), radius: 0.9, colors: [Color(0xFF4A3B22), K.night]),
        ),
        child: ClipOval(
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: size,
              height: size,
              child: AnimatedSuspect(avatar: widget.s.avatar, size: size, mood: _mood, talking: _talking),
            ),
          ),
        ),
      );

  /// Portrait on the right (first in RTL), then name, age, intro and the two mark buttons. With a big font or a narrow
  /// screen it stacks: portrait on top, the rest below.
  Widget _header(Suspect s) {
    final narrow = MediaQuery.textScalerOf(context).scale(10) >= 13 || MediaQuery.sizeOf(context).width < 340;
    final marks = Row(children: [
      _markButton('مشکوک', SuspectMark.suspicious, K.brass),
      const SizedBox(width: 6),
      _markButton('بی‌گناه', SuspectMark.innocent, K.ok),
    ]);
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(s.name, style: tBody(19, w: FontWeight.w900)),
      Text('${fa(s.age)} ساله', style: tBody(12.5, color: K.textSoft, w: FontWeight.w700)),
      const SizedBox(height: 4),
      // one role line only: the fuller `intro` (the short `role` only for an old cached case)
      Text(s.intro.isNotEmpty ? s.intro : s.role, style: tBody(13, color: K.text.withValues(alpha: 0.9)).copyWith(height: 1.8)),
    ]);
    if (narrow) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: _portraitFrame(120)),
        const SizedBox(height: 10),
        text,
        const SizedBox(height: 10),
        marks,
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 6), child: _portraitFrame(88)),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          text,
          const SizedBox(height: 10),
          marks,
        ]),
      ),
    ]);
  }
}
