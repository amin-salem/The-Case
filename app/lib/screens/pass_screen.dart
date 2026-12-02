import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/billing.dart';
import '../theme.dart';
import '../widgets/offline.dart';
import '../widgets/shop_buy.dart';
import '../widgets/state_view.dart';
import 'dialogs.dart';

const Map<String, String> _toolNames = {'magnifier': 'ذره‌بین', 'fingerprint': 'اثر انگشت', 'camera': 'دوربین'};
const Map<String, String> _lookNames = {
  'frame_scroll': 'قاب «طومار مهرشده»',
  'frame_chain': 'قاب «زنجیر و قفل»',
  'frame_moon': 'قاب «ماه و ستاره»',
  'ex_alchemist': 'آواتار «پیرِ کیمیاگر»',
};

/// What a reward is called on the board.
String passRewardName(PassReward r) => switch (r.kind) {
      'coins' => '${fa(r.n)} سکه',
      'tools' => '${_toolNames[r.tool] ?? r.tool}${r.n > 1 ? ' ×${fa(r.n)}' : ''}',
      'look' => _lookNames[r.id] ?? 'جایزه‌ی ویژه',
      'case' => 'پرونده‌ی بایگانی دلخواه',
      'retry' => 'یک فرصت دوباره',
      _ => '',
    };

/// «دفتر کارآگاه» (board 6): ten levels, the free column on the right, the paid one on the left.
class PassScreen extends StatefulWidget {
  const PassScreen({super.key});

  @override
  State<PassScreen> createState() => _PassScreenState();
}

class _PassScreenState extends State<PassScreen> {
  bool _busy = false, _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Api.i.loadSeasonPass();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !needOnline(context)) return;
    setState(() => _busy = true);
    try {
      await action();
    } on ApiException catch (e) {
      if (!mounted) return;
      final text = switch (e.code) {
        'level_not_reached' => 'هنوز به این مرحله نرسیدی.',
        'pass_needed' => 'این جایزه مال ستون ویژه‌ست.',
        'already_open' => 'این پرونده از قبل بازه.',
        'not_lost' => 'این پرونده رو نباختی.',
        'season_over' => 'این فصل تموم شده.',
        _ => Api.friendly(e),
      };
      toast(context, text);
      await Api.i.loadSeasonPass();
    } catch (e) {
      if (mounted) toast(context, Api.friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claim(PassLevel l, String track) => _run(() async {
        final reward = track == 'free' ? l.free : l.paid;
        String? caseId;
        if (reward.kind == 'case' || reward.kind == 'retry') {
          final retry = reward.kind == 'retry';
          final cases = await Api.i.cases();
          final rows = [
            for (final r in cases.archive)
              if (retry ? (r.failed && !r.solved) : (r.locked && !r.failed && !r.solved && !r.today)) r
          ];
          if (!mounted) return;
          if (rows.isEmpty) {
            toast(context, retry ? 'پرونده‌ی باخته‌ای نداری؛ هر وقت باختی، همین‌جا بازش کن.' : 'پرونده‌ی بازنشده‌ای نمونده.');
            return;
          }
          caseId = await _chooseCase(rows);
          if (caseId == null) return;
        }
        await Api.i.claimPass(l.n, track, caseId: caseId);
        if (mounted) toast(context, '${passRewardName(reward)} مال تو شد.');
      });

  Future<String?> _chooseCase(List<CaseRow> rows) => showModalBottomSheet<String>(
        context: context,
        backgroundColor: const Color(0xFF1E1F22),
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              itemCount: rows.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: K.night,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    key: ValueKey('pass-case-${rows[i].id}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(ctx, rows[i].id),
                    child: Padding(padding: const EdgeInsets.all(14), child: Text(rows[i].title, style: tBody(14, w: FontWeight.w700))),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Future<void> _buyLevel(SeasonPass p) => _run(() async {
        final ok = await confirm(context, 'مرحله‌ی ${fa(p.current)}', '${fa(p.levelCost)} سکه (الان ${fa(Api.i.coins)} سکه داری).', 'بخر');
        if (!ok || !mounted) return;
        try {
          await Api.i.buyPassLevel(p.level + 1);
        } on ApiException catch (e) {
          if (e.code != 'not_enough_coins') rethrow;
          if (mounted) await showNeedCoins(context, e.need > 0 ? e.need : p.levelCost, what: 'یک مرحله');
        }
      });

  Future<void> _buyPass() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await buyProduct(context, 'season_pass');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([Api.i, Billing.i]),
            builder: (context, _) {
              final p = Api.i.seasonPass;
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(children: [
                    IconButton(
                      tooltip: 'برگشت',
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(backgroundColor: K.night2, minimumSize: const Size(44, 44)),
                      icon: const Icon(Icons.arrow_forward_rounded, color: K.text, size: 20),
                    ),
                    const Spacer(),
                    const CoinIcon(size: 20),
                    const SizedBox(width: 6),
                    Text(fa(Api.i.coins), style: tBody(15, w: FontWeight.w900)),
                  ]),
                ),
                if (p == null)
                  Expanded(
                    child: Center(
                      child: _loading
                          ? const CircularProgressIndicator(color: K.brass)
                          : StateView.offline(
                              key: const ValueKey('pass-state'),
                              body: 'دفتر کارآگاه الان در دسترس نیست. کمی بعد دوباره امتحان کن.',
                              onRetry: () async {
                                await Api.i.reconnect();
                                await _load();
                              }),
                    ),
                  )
                else ...[
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: _busy,
                      child: ListView(key: const ValueKey('pass-list'), padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), children: [
                        _hero(p),
                        const SizedBox(height: 14),
                        _how(p),
                        const SizedBox(height: 14),
                        Row(children: [
                          Expanded(flex: 8, child: Text('رایگان', textAlign: TextAlign.center, style: tBody(12, color: K.textSoft, w: FontWeight.w900))),
                          const SizedBox(width: 60),
                          Expanded(flex: 12, child: Text('ویژه', textAlign: TextAlign.center, style: tBody(12, color: K.brass, w: FontWeight.w900))),
                        ]),
                        const SizedBox(height: 6),
                        for (final l in p.levels) _level(p, l),
                        if (p.open && p.level < p.levels.length)
                          TextButton(
                            key: const ValueKey('pass-buy-level'),
                            onPressed: () => _buyLevel(p),
                            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                            child: Text('عقب افتادی؟ هر مرحله با ${fa(p.levelCost)} سکه', style: tBody(12, color: K.textSoft)),
                          ),
                      ]),
                    ),
                  ),
                  if (p.open && !p.premium && productPrice('season_pass').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
                          Text('ستون ویژه، اگه هر کدوم رو جدا با سکه بخری:', textAlign: TextAlign.center, style: tBody(12.5, color: K.kraft)),
                          const CoinIcon(size: 14),
                          Text(fa(p.paidValue), style: tBody(12.5, color: K.kraft)),
                        ]),
                        const SizedBox(height: 6),
                        GestureDetector(
                          key: const ValueKey('pass-buy'),
                          onTap: _buyPass,
                          child: GoldButton('باز کردن ستون ویژه · ${productPrice('season_pass')}', height: 60, size: 17),
                        ),
                      ]),
                    ),
                ],
              ]);
            },
          ),
        ),
      );

  Widget _hero(SeasonPass p) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const RadialGradient(
              center: Alignment.topRight, radius: 1.6, colors: [Color(0xFF5A4218), Color(0xFF2A2116), Color(0xFF18191B)], stops: [0, 0.45, 1]),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF5A4820)),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('دفتر کارآگاه · ${p.title}', style: tBody(12, color: K.kraft, w: FontWeight.w900)),
              Text(p.name, style: tBody(24, w: FontWeight.w900)),
              Text(p.open ? '${fa(p.daysLeft)} روز مانده' : 'فصل تموم شد', style: tBody(12.5, color: const Color(0xFFB8B2A6))),
            ]),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            height: 100,
            child: Stack(alignment: Alignment.center, children: [
              Container(width: 68, height: 68, decoration: const BoxDecoration(color: K.night3, shape: BoxShape.circle)),
              Image.asset('assets/frames/frame_moon.webp', width: 100, height: 100, fit: BoxFit.contain,
                  semanticLabel: _lookNames['frame_moon'], errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ]),
          ),
        ]),
      );

  Widget _how(SeasonPass p) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('چطور کار می‌کنه؟', style: tBody(14, w: FontWeight.w900)),
          const SizedBox(height: 8),
          Text('هر پرونده‌ای که حل کنی، هر مأموریت و هر «کی کجا؟» امتیاز می‌ده و مرحله‌ها باز می‌شن.',
              style: tBody(13, color: const Color(0xFFC8C3BA))),
          const SizedBox(height: 4),
          Text('ستون راست مال همه‌ست. ستون چپ رو یک بار برای کل فصل می‌خری.', style: tBody(13, color: const Color(0xFFC8C3BA))),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(value: p.inLevel / p.step, minHeight: 10, backgroundColor: K.night3, color: K.brass),
              ),
            ),
            const SizedBox(width: 10),
            Text('${fa(p.inLevel)} / ${fa(p.step)}', style: tBody(12, color: K.textSoft)),
          ]),
        ]),
      );

  Widget _level(SeasonPass p, PassLevel l) {
    final reached = l.n <= p.level;
    final current = l.n == p.current && p.level < p.levels.length;
    final lit = reached || current;
    Color line(bool on) => on ? K.brass : K.night3;
    return IntrinsicHeight(
      key: ValueKey('pass-level-${l.n}'),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(flex: 8, child: _cell(p, l, 'free', reached)),
        SizedBox(
          width: 60,
          child: Stack(alignment: Alignment.center, children: [
            Column(children: [
              Expanded(child: Container(width: 2, color: l.n == 1 ? Colors.transparent : line(lit))),
              Expanded(child: Container(width: 2, color: l.n == p.levels.length ? Colors.transparent : line(reached))),
            ]),
            Container(
              width: current ? 42 : 32,
              height: current ? 42 : 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: lit ? K.brass : K.night3,
                shape: BoxShape.circle,
                boxShadow: current ? [BoxShadow(color: K.brass.withValues(alpha: 0.5), blurRadius: 16)] : null,
              ),
              child: FittedBox(child: Text(fa(l.n), style: tBody(13, color: lit ? K.ink : K.textSoft, w: FontWeight.w900))),
            ),
          ]),
        ),
        Expanded(flex: 12, child: _cell(p, l, 'paid', reached)),
      ]),
    );
  }

  /// A reward. Ready to take: it glows. Taken: a check. Paid and not bought yet: a tap offers the column.
  Widget _cell(SeasonPass p, PassLevel l, String track, bool reached) {
    final paid = track == 'paid';
    final r = paid ? l.paid : l.free;
    final taken = paid ? l.paidClaimed : l.freeClaimed;
    final ready = reached && !taken && (!paid || p.premium);
    final last = paid && l.n == p.levels.length;
    final fill = paid ? const Color(0xFF2A2416) : (reached ? const Color(0xFF2B2412) : K.night2);
    final edge = ready || last ? K.brass : (paid ? const Color(0xFF5A4820) : Colors.transparent);
    VoidCallback? tap;
    if (ready) {
      tap = () => _claim(l, track);
    } else if (paid && !p.premium && p.open && productPrice('season_pass').isNotEmpty) {
      tap = _buyPass;
    }
    final name = Text(passRewardName(r),
        textAlign: paid ? TextAlign.start : TextAlign.center,
        style: tBody(12.5,
            color: paid ? const Color(0xFFF2D28A) : (reached ? K.text : K.textSoft),
            w: paid || reached ? FontWeight.w900 : FontWeight.w500));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Semantics(
        button: tap != null,
        label: taken ? 'گرفته شده' : (ready ? 'آماده‌ی گرفتن' : null),
        child: GestureDetector(
          key: ValueKey('pass-$track-${l.n}'),
          onTap: tap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: edge, width: ready ? 1.5 : 1),
              boxShadow: ready ? [BoxShadow(color: K.brass.withValues(alpha: 0.35), blurRadius: 12)] : null,
            ),
            child: Row(mainAxisAlignment: paid ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
              if (r.kind == 'look' && r.id.startsWith('frame_')) ...[
                Image.asset('assets/frames/${r.id}.webp', width: last ? 48 : 38, height: last ? 48 : 38, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                const SizedBox(width: 8),
              ],
              Flexible(
                fit: paid ? FlexFit.tight : FlexFit.loose,
                child: paid
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        name,
                        if (r.value > 0)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const CoinIcon(size: 11),
                              const SizedBox(width: 3),
                              Text(fa(r.value), style: tBody(11, color: K.kraft)),
                            ]),
                          ),
                      ])
                    : name,
              ),
              if (taken) ...[const SizedBox(width: 6), const Icon(Icons.check_circle_rounded, color: K.ok, size: 16)],
            ]),
          ),
        ),
      ),
    );
  }
}
