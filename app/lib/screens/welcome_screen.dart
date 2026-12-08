import 'package:flutter/material.dart';

import '../data/guide_topics.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/guide_tour.dart';

/// docs/design-system/kikoja-canvas/Welcome.dc.html: what the guide is about. Returns the chosen topics, or null when he skips it.
///
/// The first launch shows one row per [GuideGroup] (a few rows, so a long guide does not look long). Every row starts chosen; a tap
/// leaves it out or takes it back (lit number = chosen, grey = left out). «شروع کنیم» plays the chosen rows.
/// [replay] (Settings → «راهنما»): every topic under its group's name; a tap plays that one topic, «همه رو ببین» plays them all.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.replay = false});
  final bool replay;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final Set<GuideGroup> _off = {};

  Widget _row({required Key key, required int n, required String title, required bool lit, required VoidCallback onTap}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: K.night2,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: lit ? K.brass : K.night3, borderRadius: BorderRadius.circular(10)),
                  child: Text(fa(n), style: Ts.button.copyWith(color: lit ? K.night : K.textSoft)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: Ts.body.copyWith(color: lit ? K.text : K.textSoft))),
              ]),
            ),
          ),
        ),
      );

  List<Widget> _groupRows(List<GuideTopic> topics) {
    final groups = [for (final g in GuideGroup.values) if (guideTopicsOf(g, topics).isNotEmpty) g];
    return [
      for (var i = 0; i < groups.length; i++)
        _row(
          key: ValueKey('guide-group-${groups[i].name}'),
          n: i + 1,
          title: kGuideGroupTitles[groups[i]]!,
          lit: !_off.contains(groups[i]),
          onTap: () => setState(() => _off.contains(groups[i]) ? _off.remove(groups[i]) : _off.add(groups[i])),
        ),
    ];
  }

  List<Widget> _topicRows(List<GuideTopic> topics) {
    var n = 0;
    return [
      for (final g in GuideGroup.values)
        if (guideTopicsOf(g, topics).isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(kGuideGroupTitles[g]!, style: Ts.caption.copyWith(color: K.textSoft)),
          ),
          for (final t in guideTopicsOf(g, topics))
            _row(key: ValueKey('guide-topic-${t.id}'), n: ++n, title: t.title, lit: true, onTap: () => Navigator.of(context).pop([t])),
        ],
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        key: const ValueKey('welcome'),
        backgroundColor: K.night,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Api.i,
            builder: (context, _) {
              final topics = [for (final t in kGuideTopics) if (guideReady(t.needs)) t];
              final chosen = [for (final t in topics) if (!_off.contains(t.group)) t];
              final replay = widget.replay;
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: ListView(children: [
                      const SizedBox(height: 16),
                      Text(replay ? 'راهنما' : 'خوش اومدی کارآگاه', style: Ts.displayXl),
                      const SizedBox(height: 8),
                      Text(replay ? 'هر بخشی رو خواستی بزن تا دوباره ببینیش.' : 'یه دور کوتاه بزنیم تا ببینی هر چیزی کجاست. هر جا خواستی رد کن.',
                          style: Ts.body.copyWith(color: K.textSoft)),
                      const SizedBox(height: 24),
                      ...(replay ? _topicRows(topics) : _groupRows(topics)),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      key: const ValueKey('welcome-start'),
                      style: FilledButton.styleFrom(
                          backgroundColor: K.brass,
                          foregroundColor: K.night,
                          disabledBackgroundColor: K.night3,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: (replay ? topics : chosen).isEmpty ? null : () => Navigator.of(context).pop(replay ? topics : chosen),
                      child: Text(replay ? 'همه رو ببین' : 'شروع کنیم', style: Ts.button.copyWith(color: (replay ? topics : chosen).isEmpty ? K.textSoft : K.night)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      key: const ValueKey('welcome-skip'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(replay ? 'بستن' : 'رد کردن؛ خودم پیدا می‌کنم', style: Ts.body.copyWith(color: K.textSoft)),
                    ),
                  ),
                  if (!replay) Text('از تنظیمات هر وقت خواستی دوباره ببینش', textAlign: TextAlign.center, style: Ts.caption.copyWith(color: K.textSoft)),
                ]),
              );
            },
          ),
        ),
      );
}
