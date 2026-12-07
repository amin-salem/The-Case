import 'package:flutter/material.dart';

import '../screens/dialogs.dart';
import '../screens/kikoja_screen.dart';
import '../screens/kikoja_streak_screen.dart';
import '../services/api.dart';
import '../theme.dart';
import 'guide_tour.dart';
import 'kikoja_flame.dart';

/// Bumped whenever a «کی کجا؟» game screen closes: the home card and the daily missions reload.
final ValueNotifier<int> kikojaPlayed = ValueNotifier(0);

/// «کی کجا؟» on the home screen (Amin, 25 Nov 2026): three tiles for today (easy, medium, hard). Easy is free, the other two
/// open for coins. Shown only when the server shows the game to this player (testers first). It asks the server for the
/// tiles itself and reloads them every time a game screen closes.
class KikojaHomeCard extends StatefulWidget {
  const KikojaHomeCard({super.key});

  @override
  State<KikojaHomeCard> createState() => _KikojaHomeCardState();
}

class _KikojaHomeCardState extends State<KikojaHomeCard> {
  Map<String, dynamic>? _today;

  @override
  void initState() {
    super.initState();
    kikojaPlayed.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    kikojaPlayed.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final t = await Api.i.kikojaToday();
    if (mounted) setState(() => _today = t);
  }

  List<Map<String, dynamic>> get _levels => ((_today?['levels'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();

  Future<void> _tap(Map<String, dynamic> l) async {
    await openKikojaTile(context, l, coins: (_today?['coins'] as int?) ?? Api.i.coins, siblings: _levels, reload: _load);
  }

  /// «فردا ساعت ۹ صبح» once all three are solved; otherwise the hours left in the day.
  String _footer() {
    final done = _levels.isNotEmpty && _levels.every((l) => l['solved'] == true);
    final at = DateTime.tryParse('${_today?['next_at'] ?? ''}');
    if (!done || at == null) return '';
    final left = at.difference(DateTime.now());
    final h = left.inHours;
    return h >= 1 ? 'معماهای تازه · ${fa(h)} ساعت دیگه' : 'معماهای تازه · کمتر از یک ساعت دیگه';
  }

  /// The title of today's puzzle on the level the player is at (the first unsolved open one, else the first).
  String _todayTitle() {
    final ls = _levels;
    final cur = ls.where((l) => l['open'] == true && l['solved'] != true && l['failed'] != true).firstOrNull ?? ls.first;
    return '${cur['title'] ?? ''}';
  }

  static const _places = ['اول', 'دوم', 'سوم', 'چهارم', 'پنجم', 'ششم', 'هفتم', 'هشتم', 'نهم', 'دهم'];

  /// «۱۸ کارآگاه امروز حلش کردن · سوم بین دوستان»; each half only when it is true, nothing from an older server.
  String _seenBy() {
    final n = (_today?['solvers'] as int?) ?? 0, r = (_today?['friends_rank'] as int?) ?? 0;
    return [
      if (n > 0) '${fa(n)} کارآگاه امروز حلش کردن',
      if (r > 0) r <= _places.length ? '${_places[r - 1]} بین دوستان' : 'رتبه‌ی ${fa(r)} بین دوستان',
    ].join(' · ');
  }

  Widget _flame(int days) => Semantics(
        button: true,
        label: '${fa(days)} روز پشت‌سرهم',
        child: GestureDetector(
          key: const ValueKey('kikoja-streak'),
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const KikojaStreakScreen())),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 2), child: KikojaFlame()),
              const SizedBox(width: 4),
              Text(fa(days), style: Ts.button.copyWith(color: K.brass)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ls = _levels;
    final days = (_today?['streak'] as int?) ?? 0, seenBy = _seenBy();
    if (_today == null || ls.isEmpty) return const SizedBox.shrink();
    final foot = _footer();
    final done = ls.every((l) => l['solved'] == true);
    final fresh = ls.any((l) => l['open'] == true && l['solved'] != true && l['failed'] != true);
    final title = _todayTitle();
    return Container(
      key: const ValueKey('kikoja-card'),
      constraints: const BoxConstraints(minHeight: 104),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: done
            ? const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF25282B), K.night2])
            : const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF17393A), Color(0xFF14292B), Color(0xFF1A1D1F)]),
        border: Border.all(color: done ? K.night3 : _kBlue, width: 2),
      ),
      child: Stack(children: [Row(children: [
        _PlanIcon(grey: done, pin: fresh),
        const SizedBox(width: 14),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('کی کجا؟', style: tDisplay(21).copyWith(color: done ? K.textSoft : K.text)),
            const SizedBox(height: 3),
            Text(done && foot.isNotEmpty ? foot : (title.isEmpty ? '' : 'امروز گم شده: $title'),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: tBody(12, color: done ? K.textSoft : const Color(0xFF9FB9B6))),
            const SizedBox(height: 6),
            // a very large system font makes the three doors smaller instead of cutting them
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < ls.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  _Door(l: ls[i], onTap: () => _tap(ls[i])),
                ],
              ]),
            ),
            if (seenBy.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(seenBy, key: const ValueKey('kikoja-seen-by'), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: Ts.caption.copyWith(color: done ? K.textSoft : const Color(0xFF9FB9B6))),
              ),
          ]),
        ),
      ]), if (days > 0) PositionedDirectional(top: 0, end: 0, child: _flame(days))]),
    );
  }
}

const _kBlue = Color(0xFF7FC8C2);

/// A tiny floor plan with a pin: the picture of the game (four rooms, a door gap, three people).
class _PlanIcon extends StatelessWidget {
  const _PlanIcon({required this.grey, required this.pin});
  final bool grey, pin;
  @override
  Widget build(BuildContext context) => SizedBox(width: 72, height: 72, child: CustomPaint(painter: _PlanPainter(grey, pin)));
}

class _PlanPainter extends CustomPainter {
  _PlanPainter(this.grey, this.pin);
  final bool grey, pin;
  @override
  void paint(Canvas c, Size z) {
    final k = z.width / 72;
    final line = grey ? const Color(0xFF5C5F63) : _kBlue;
    final st = Paint()..style = PaintingStyle.stroke..strokeWidth = 2 * k..color = line;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4 * k, 4 * k, 64 * k, 64 * k), Radius.circular(10 * k)), Paint()..color = line.withValues(alpha: 0.10));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4 * k, 4 * k, 64 * k, 64 * k), Radius.circular(10 * k)), st);
    c.drawLine(Offset(36 * k, 4 * k), Offset(36 * k, 26 * k), st);
    c.drawLine(Offset(36 * k, 36 * k), Offset(36 * k, 68 * k), st);
    c.drawLine(Offset(4 * k, 36 * k), Offset(24 * k, 36 * k), st);
    c.drawLine(Offset(34 * k, 36 * k), Offset(68 * k, 36 * k), st);
    final dot = Paint()..color = line;
    c.drawCircle(Offset(18 * k, 20 * k), 4 * k, dot);
    c.drawCircle(Offset(54 * k, 54 * k), 4 * k, dot);
    c.drawCircle(Offset(20 * k, 54 * k), 4 * k, Paint()..color = line.withValues(alpha: 0.55));
    final pc = grey ? const Color(0xFF6B6E72) : K.brass;
    final path = Path()
      ..moveTo(46 * k, 14 * k)
      ..cubicTo(42 * k, 14 * k, 39 * k, 17 * k, 39 * k, 20.5 * k)
      ..cubicTo(39 * k, 25.5 * k, 46 * k, 31.5 * k, 46 * k, 31.5 * k)
      ..cubicTo(46 * k, 31.5 * k, 53 * k, 25.5 * k, 53 * k, 20.5 * k)
      ..cubicTo(53 * k, 17 * k, 50 * k, 14 * k, 46 * k, 14 * k)
      ..close();
    if (pin) c.drawCircle(Offset(46 * k, 21 * k), 11 * k, Paint()..color = K.brass.withValues(alpha: 0.18));
    c.drawPath(path, Paint()..color = pc);
    c.drawCircle(Offset(46 * k, 20.5 * k), 2.4 * k, Paint()..color = K.night);
  }

  @override
  bool shouldRepaint(_PlanPainter o) => o.grey != grey || o.pin != pin;
}

/// Opens a tile of «کی کجا؟» (today's or an archive day's): the game when it is open, the unlock sheet when it is paid and closed.
/// When the page asks for the next level (`'next'`), the next unsolved sibling is opened the same way.
Future<void> openKikojaTile(BuildContext context, Map<String, dynamic> l,
    {required int coins, required List<Map<String, dynamic>> siblings, required Future<void> Function() reload, int back = 0}) async {
  Future<void> play(String level) async {
    await maybeShowKikojaTour(context, level, back: back);
    if (!context.mounted) return;
    final r = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => KikojaScreen(level: level, back: back)));
    kikojaPlayed.value++;
    await reload();
    if (r != 'next' || !context.mounted) return;
    final i = siblings.indexWhere((x) => x['level'] == level);
    final next = i >= 0 ? siblings.skip(i + 1).where((x) => x['solved'] != true).firstOrNull : null;
    if (next != null) await openKikojaTile(context, next, coins: coins, siblings: siblings, reload: reload, back: back);
  }

  if (l['open'] == true) return play('${l['level']}');
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _UnlockSheet(level: l, coins: coins, back: back),
  );
  await reload();
  if (ok == true && context.mounted) await play('${l['level']}');
}

const _levelFa = {'easy': 'آسان', 'medium': 'متوسط', 'hard': 'سخت'};

/// The three puzzle levels on the app's one difficulty scale (the same bar as the case cards): easy 1, medium 3, hard 5.
const kikojaDifficulty = {'easy': 1, 'medium': 3, 'hard': 5};

/// One level as a small door: solved = tick, the level the player is at = lit, a paid one = its coin dot.
class _Door extends StatelessWidget {
  const _Door({required this.l, required this.onTap});
  final Map<String, dynamic> l;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final level = '${l['level']}';
    final solved = l['solved'] == true, failed = l['failed'] == true, open = l['open'] == true;
    final lit = open && !solved && !failed;
    final fg = lit ? const Color(0xFF10211F) : solved ? _kBlue : K.textSoft;
    final name = _levelFa[level] ?? '';
    return Semantics(
      button: true,
      label: name,
      child: GestureDetector(
        key: ValueKey('kikoja-tile-$level'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: lit ? _kBlue : solved ? _kBlue.withValues(alpha: 0.16) : null,
            border: lit || solved ? null : Border.all(color: const Color(0xFF3A4A4A)),
            boxShadow: lit ? [BoxShadow(color: _kBlue.withValues(alpha: 0.5), blurRadius: 10)] : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (solved) ...[Icon(Icons.check_rounded, size: 13, color: fg), const SizedBox(width: 3)],
            Text(name, style: tBody(11.5, w: FontWeight.w900, color: fg)),
            if (failed) ...[const SizedBox(width: 3), const Icon(Icons.lock_rounded, size: 11, color: K.stamp)]
            else if (!open && !solved) ...[const SizedBox(width: 4), const CoinIcon(size: 10)],
          ]),
        ),
      ),
    );
  }
}

/// The paid level's door: what is inside (counts only, never a statement), the price and the balance; one tap opens it.
class _UnlockSheet extends StatefulWidget {
  const _UnlockSheet({required this.level, required this.coins, this.back = 0});
  final Map<String, dynamic> level;
  final int coins;
  final int back;

  @override
  State<_UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends State<_UnlockSheet> {
  bool _busy = false;

  Future<void> _unlock() async {
    final price = (widget.level['price'] as int?) ?? 0;
    setState(() => _busy = true);
    try {
      await Api.i.kikojaAction('${widget.level['level']}', 'unlock', const {}, back: widget.back);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (e.code == 'not_enough_coins') {
        final nav = Navigator.of(context);
        final ctx = context;
        nav.pop(false);
        if (ctx.mounted) await showNeedCoins(ctx, e.need > 0 ? e.need : price, what: 'این معما', starter: true);
      } else {
        toast(context, Api.friendly(e));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      toast(context, Api.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.level;
    final price = (l['price'] as int?) ?? 0;
    final house = '${l['place'] ?? (l['house'] == 'kashan' ? 'خانه‌ی تاریخیِ کاشان' : 'خانه‌ی باغِ قلهک')}';
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
        decoration: const BoxDecoration(color: K.night2, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: K.night3, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 18),
          Text('معمای ${_levelFa[l['level']] ?? ''}', style: tDisplay(24)),
          const SizedBox(height: 4),
          Text(house, style: tBody(13.5, color: K.kraft, w: FontWeight.w700)),
          const SizedBox(height: 10),
          Text('${fa((l['n'] as int? ?? 0))} مظنون · ${fa((l['T'] as int? ?? 0))} ساعت', style: tBody(14, color: K.textSoft)),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton(
              key: const ValueKey('kikoja-unlock'),
              onPressed: _busy ? null : _unlock,
              style: FilledButton.styleFrom(backgroundColor: K.brass, foregroundColor: K.night, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('باز کردن', style: tBody(16.5, color: K.night, w: FontWeight.w900)),
                const SizedBox(width: 10),
                const CoinIcon(size: 15),
                const SizedBox(width: 4),
                Text(fa(price), style: tBody(16.5, color: K.night, w: FontWeight.w900)),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Text('موجودی ${fa(widget.coins)}', style: tBody(12.5, color: K.textSoft)),
        ]),
      ),
    );
  }
}
