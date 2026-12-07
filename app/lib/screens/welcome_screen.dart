import 'package:flutter/material.dart';

import '../data/guide_topics.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/guide_tour.dart';

/// docs/design-system/kikoja-canvas/Welcome.dc.html: what the short guide is about. Returns the chosen topics (all of them, or the one
/// row he tapped), or null when he skips it.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Widget _row(BuildContext context, int i, GuideTopic t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: K.night2,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: ValueKey('guide-topic-${t.id}'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context).pop([t]),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: i == 0 ? K.brass : K.night3, borderRadius: BorderRadius.circular(10)),
                  child: Text(fa(i + 1), style: Ts.button.copyWith(color: i == 0 ? K.night : K.text)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(t.title, style: Ts.body)),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        key: const ValueKey('welcome'),
        backgroundColor: K.night,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Api.i,
            builder: (context, _) {
              final topics = [for (final t in kGuideTopics) if (guideReady(t.needs)) t];
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: ListView(children: [
                      const SizedBox(height: 16),
                      Text('خوش اومدی کارآگاه', style: Ts.displayXl),
                      const SizedBox(height: 8),
                      Text('یه دور کوتاه بزنیم تا ببینی هر چیزی کجاست. هر جا خواستی رد کن.', style: Ts.body.copyWith(color: K.textSoft)),
                      const SizedBox(height: 24),
                      for (var i = 0; i < topics.length; i++) _row(context, i, topics[i]),
                    ]),
                  ),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      key: const ValueKey('welcome-start'),
                      style: FilledButton.styleFrom(
                          backgroundColor: K.brass, foregroundColor: K.night, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: () => Navigator.of(context).pop(topics),
                      child: Text('شروع کنیم', style: Ts.button.copyWith(color: K.night)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      key: const ValueKey('welcome-skip'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('رد کردن؛ خودم پیدا می‌کنم', style: Ts.body.copyWith(color: K.textSoft)),
                    ),
                  ),
                  Text('از تنظیمات هر وقت خواستی دوباره ببینش', textAlign: TextAlign.center, style: Ts.caption.copyWith(color: K.textSoft)),
                ]),
              );
            },
          ),
        ),
      );
}
