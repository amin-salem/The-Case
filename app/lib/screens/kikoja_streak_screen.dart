import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme.dart';
import '../widgets/kikoja_flame.dart';
import '../widgets/state_view.dart';

/// docs/design-system/kikoja-canvas/Streak.dc.html: days in a row, this week, the four «کی کجا؟» badges and one big number.
/// The insurance row of the drawing is not here: the insurance protects the streak of the nightly cases, not this one.
class KikojaStreakScreen extends StatefulWidget {
  const KikojaStreakScreen({super.key});

  @override
  State<KikojaStreakScreen> createState() => _KikojaStreakScreenState();
}

class _KikojaStreakScreenState extends State<KikojaStreakScreen> {
  late Future<Map<String, dynamic>> _data = Api.i.kikojaStreak();

  static List<Map<String, dynamic>> _list(Object? v) => [for (final x in (v as List? ?? const [])) (x as Map).cast<String, dynamic>()];

  Widget _day(Map<String, dynamic> d) {
    final done = d['done'] == true, today = d['today'] == true;
    return Expanded(
      child: Column(children: [
        Container(
          key: done ? ValueKey('kk-day-${d['name']}') : null,
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: done ? K.brass : today ? null : K.night3, border: today && !done ? Border.all(color: K.brass, width: 2) : null),
        ),
        const SizedBox(height: 4),
        Text('${d['name']}', style: Ts.caption.copyWith(color: K.textSoft)),
      ]),
    );
  }

  Widget _badge(Map<String, dynamic> b) {
    final got = b['got'] == true;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        decoration: BoxDecoration(
            color: got ? K.brassDim : K.night2, borderRadius: BorderRadius.circular(16), border: Border.all(color: got ? K.brass : K.locked, width: 1.5)),
        child: Column(children: [
          Container(width: 34, height: 34, decoration: BoxDecoration(shape: BoxShape.circle, color: got ? K.brass : K.locked)),
          const SizedBox(height: 4),
          Text('${b['title']}', textAlign: TextAlign.center, style: Ts.caption.copyWith(color: got ? K.text : K.textSoft)),
        ]),
      ),
    );
  }

  Widget _body(Map<String, dynamic> j) {
    final badges = _list(j['badges']);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const KikojaFlame(size: 44),
        const SizedBox(width: 4),
        Text(fa((j['streak'] as num?) ?? 0), key: const ValueKey('kk-streak'), style: tDisplay(56, color: K.brass)),
      ]),
      Text('روز پشت‌سرهم «کی کجا؟»', textAlign: TextAlign.center, style: Ts.body.copyWith(color: K.textSoft)),
      const SizedBox(height: 24),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final d in _list(j['week'])) _day(d)]),
      const SizedBox(height: 24),
      Text('نشان‌های «کی کجا؟»', style: Ts.caption.copyWith(color: K.textSoft)),
      const SizedBox(height: 8),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < badges.length; i++) ...[if (i > 0) const SizedBox(width: 8), _badge(badges[i])],
        ]),
      ),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Text(fa((j['solved'] as num?) ?? 0), style: Ts.displayXl),
          Text('معمای «کی کجا؟» حل کردی', style: Ts.caption.copyWith(color: K.textSoft)),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: K.night,
        appBar: AppBar(
          backgroundColor: K.night,
          leading: IconButton(tooltip: 'برگشت', icon: const Icon(Icons.arrow_back_rounded, color: K.text), onPressed: () => Navigator.of(context).pop()),
        ),
        body: SafeArea(
          top: false,
          child: FutureBuilder<Map<String, dynamic>>(
            future: _data,
            builder: (_, s) => s.hasData
                ? _body(s.data!)
                : s.hasError
                    ? StateView.forError(s.error!, onRetry: () async => setState(() => _data = Api.i.kikojaStreak()))
                    : const Center(child: CircularProgressIndicator(color: K.brass)),
          ),
        ),
      );
}
