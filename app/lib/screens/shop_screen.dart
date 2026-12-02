import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/billing.dart';
import '../services/shop_value.dart';
import '../theme.dart';
import '../widgets/glyphs.dart';
import '../widgets/kit_card.dart';
import '../widgets/offline.dart';
import '../widgets/shop_buy.dart';
import '../widgets/vip_sheet.dart';
import 'pass_screen.dart';
import '../widgets/state_view.dart';
import 'dialogs.dart';

/// Coin packs and perks, paid through Cafe Bazaar. Every purchase is checked by our server with Bazaar
/// before coins are added; the price shown is Bazaar's own when it can tell us.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  bool _busy = false;
  bool _toolBusy = false;
  final Map<String, String> _reqs = {}; // one id per thing being bought: a retry after a lost answer never pays twice

  static const _toolText = {
    'magnifier': ('ذره‌بین', 'یه مدرک بی‌ربط رو کنار می‌ذاره'),
    'fingerprint': ('اثر انگشت', 'یه ردِ تازه از یه مظنون'),
    'camera': ('دوربین', 'یه مشاهده‌ی تازه از یه مظنون'),
  };

  String _newId() {
    final rng = Random.secure();
    return List.generate(16, (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[rng.nextInt(36)]).join();
  }

  /// Coins -> tools: asks once, then one atomic call on the server. Short of coins opens the usual offer.
  Future<void> _buyTools(String key, String title, int price, Future<void> Function(String requestId) send) async {
    if (_toolBusy || !needOnline(context)) return;
    if (Api.i.coins < price) {
      await showNeedCoins(context, price, what: title, starter: true, tools: true);
      return;
    }
    final ok = await confirm(context, title, '${fa(price)} سکه (الان ${fa(Api.i.coins)} سکه داری).', 'بخر');
    if (!ok || !mounted) return;
    setState(() => _toolBusy = true);
    try {
      await send(_reqs[key] ??= _newId());
      _reqs.remove(key);
      if (mounted) toast(context, '$title رفت توی کیفت.');
    } on ApiException catch (e) {
      _reqs.remove(key);
      if (!mounted) return;
      if (e.code == 'not_enough_coins') {
        await showNeedCoins(context, e.need > 0 ? e.need : price, what: title, starter: true, tools: true);
      } else {
        toast(context, Api.friendly(e));
      }
    } catch (e) {
      // a lost answer keeps the same id, so pressing again is safe
      if (mounted) toast(context, Api.friendly(e));
    } finally {
      if (mounted) setState(() => _toolBusy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(Api.i.shopOffers());
    unawaited(Api.i.loadSeasonPass());
  }

  Future<void> _buy(String productId) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await buyProduct(context, productId);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = Api.i;
    return Scaffold(
      appBar: AppBar(backgroundColor: K.night, title: Text('فروشگاه', style: tBody(19, w: FontWeight.w900))),
      body: GrainBackground(
        child: AbsorbPointer(
          absorbing: _busy,
          // SafeArea: the last row must not end up under the phone's navigation bar
          child: SafeArea(
            top: false,
            // nothing is known about the store yet and there is no connection: one calm page instead of empty cards
            child: !api.online && api.config.isEmpty
                ? StateView.offline(
                    key: const ValueKey('shop-state'),
                    body: 'برای دیدن فروشگاه باید به اینترنت وصل باشی. سکه و پیشرفتت سر جاشه؛ وقتی خط برگشت، خودش تازه می‌شه.',
                    onRetry: () async {
                      await api.reconnect();
                      if (mounted) setState(() {});
                    })
                : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                    const OfflineBanner(margin: EdgeInsets.only(bottom: 12)),
                    ListenableBuilder(
                      listenable: Billing.i,
                      builder: (_, __) => Billing.i.connecting
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(children: [
                                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                                const SizedBox(width: 10),
                                Text('در حال اتصال به $kStoreName…', style: const TextStyle(color: K.textSoft)),
                              ]),
                            )
                          : const SizedBox.shrink(),
                    ),
                    ListenableBuilder(listenable: api, builder: (_, __) => _balance()),
                    ListenableBuilder(listenable: Listenable.merge([api, Billing.i]), builder: (_, __) => _daily()),
                    ListenableBuilder(listenable: api, builder: (_, __) => _starterHero()),
                    ListenableBuilder(listenable: Listenable.merge([api, Billing.i]), builder: (_, __) => _box()),
                    const SizedBox(height: 20),
                    Text('سکه', style: tBody(17, w: FontWeight.w900)),
                    const SizedBox(height: 16),
                    ListenableBuilder(listenable: Listenable.merge([api, Billing.i]), builder: (_, __) => _packs()),
                    ListenableBuilder(listenable: Listenable.merge([api, Billing.i]), builder: (_, __) => _popular()),
                    const SizedBox(height: 20),
                    ListenableBuilder(listenable: api, builder: (_, __) => _passBanner()),
                    ListenableBuilder(listenable: Listenable.merge([api, Billing.i]), builder: (_, __) => _vipHero()),
                    ListenableBuilder(listenable: api, builder: (_, __) => _tools()),
                    if (api.adsEnabled) ...[
                      const SizedBox(height: 18),
                      GhostButton(label: 'دیدن تبلیغ و گرفتن سکه رایگان', icon: Icons.play_circle_fill_rounded, color: K.brass,
                          onTap: () => watchAd(context)),
                    ],
                    const SizedBox(height: 24),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.lock_outline_rounded, size: 14, color: K.textSoft),
                      const SizedBox(width: 6),
                      Flexible(child: Text('پرداخت امن از $kStoreName', style: tBody(11.5, color: K.textSoft))),
                    ]),
                  ]),
          ),
        ),
      ),
    );
  }

  /// What the player has, and what it is worth in cases.
  Widget _balance() {
    final coins = Api.i.coins;
    final cases = ShopValue.cases(coins);
    return Column(key: const ValueKey('shop-balance'), children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const CoinIcon(size: 30),
        const SizedBox(width: 10),
        Text(fa(coins), style: tBody(38, w: FontWeight.w900).copyWith(height: 1.2)),
      ]),
      Text('سکه‌ی تو${cases > 0 ? ' · حدود ${fa(cases)} پرونده‌ی بایگانی' : ''}', style: tBody(12.5, color: K.textSoft)),
    ]);
  }

  /// Toman in a price label like «۳۹٬۰۰۰ تومان»; null when it cannot be read.
  static int? _toman(String label) {
    final ascii = label.replaceAllMapped(RegExp('[۰-۹]'), (m) => '${m[0]!.codeUnitAt(0) - 0x06F0}');
    final m = RegExp(r'\d[\d٬,]*').firstMatch(ascii);
    if (m == null) return null;
    final v = int.tryParse(m[0]!.replaceAll(RegExp('[٬,]'), ''));
    return v == null || v <= 0 ? null : v;
  }

  String _priceOf(String id) => productPrice(id);

  /// The bag with the most coins per toman (real prices); null when unknown or tied.
  String? get _bestPackId => ShopValue.bestValueId({
        for (final id in ['coins_small', 'coins_medium', 'coins_large']) id: (coins: Api.i.productCoins(id), toman: _toman(_priceOf(id))),
      });

  /// Archive cases a coin amount opens at the middle difficulty price (150).
  int _cases(int coins) => ShopValue.cases(coins);

  /// «پیشنهاد امروز»: two archive cases the server picked for today.
  Widget _daily() {
    final o = Api.i.offers;
    final price = _priceOf('daily_offer');
    if (o == null || !o.dailyAvailable || o.dailyCases.length < 2 || price.isEmpty) return const SizedBox.shrink();
    final end = o.dailyEndsAt;
    Widget cover(Color fill, Color edge) => Container(
          width: 54,
          height: 72,
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(7), border: Border.all(color: edge)),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: GestureDetector(
        key: const ValueKey('shop-daily'),
        onTap: () => _buy('daily_offer'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: kOfferCard,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('پیشنهاد امروز', style: tBody(13, color: K.kraft, w: FontWeight.w900))),
              if (end != null) OfferCountdown(end, style: tBody(12, color: K.kraft), onDone: () => unawaited(Api.i.shopOffers())),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              SizedBox(
                width: 86,
                height: 78,
                child: Stack(children: [
                  PositionedDirectional(start: 0, top: 3, child: cover(const Color(0xFF2E3238), const Color(0xFF4A4E55))),
                  PositionedDirectional(
                      start: 32, top: 3, child: Transform.rotate(angle: -0.087, child: cover(const Color(0xFF3A3226), const Color(0xFF5A4E3A)))),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${fa(o.dailyCases.length)} پرونده‌ی بایگانی', style: tBody(18, w: FontWeight.w900)),
                  Text(o.dailyCases.map((c) => c.title).join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: tBody(12, color: K.textSoft)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            GoldButton(price),
          ]),
        ),
      ),
    );
  }

  Widget _box() {
    final price = _priceOf('detective_box');
    if (!(Api.i.offers?.boxAvailable ?? false) || price.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Material(
        color: K.night2,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: const ValueKey('shop-box'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => _buy('detective_box'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 8, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final k in kBoxMarks) Padding(padding: const EdgeInsetsDirectional.only(end: 4), child: ToolGlyph(k, size: 20)),
                ]),
                Text('جعبه‌ی کارآگاه', style: tBody(15, w: FontWeight.w900)),
                Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: K.night3, borderRadius: BorderRadius.circular(12)),
                  child: Text(price, style: tBody(13, w: FontWeight.w900)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// «محبوب کارآگاه‌ها»: four cases this detective has not opened, with what they would cost in coins one by one.
  Widget _popular() {
    final o = Api.i.offers;
    final price = _priceOf('popular_bundle');
    if (o == null || !o.popularAvailable || o.popularCases.isEmpty || price.isEmpty) return const SizedBox.shrink();
    const covers = [Color(0xFF26303A), Color(0xFF3A3226), Color(0xFF23342C), Color(0xFF2E2638)];
    final cases = o.popularCases;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: GestureDetector(
        key: const ValueKey('shop-popular'),
        onTap: () => _buy('popular_bundle'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF34363B))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
              Text('محبوب کارآگاه‌ها', style: tBody(17, w: FontWeight.w900)),
              Text('${fa(cases.length)} پرونده که هنوز باز نکردی', style: tBody(12, color: K.textSoft)),
            ]),
            const SizedBox(height: 12),
            for (var i = 0; i < cases.length; i++)
              Container(
                margin: EdgeInsets.only(top: i == 0 ? 0 : 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: K.night, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 48,
                    decoration: BoxDecoration(
                        color: covers[i % covers.length],
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: K.text.withValues(alpha: 0.18))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(cases[i].title, style: tBody(13.5, w: FontWeight.w700))),
                  if (cases[i].solvePct != null) ...[
                    const SizedBox(width: 8),
                    Text('${fa(cases[i].solvePct!)}٪ حل', style: tBody(11.5, color: K.kraft)),
                  ],
                ]),
              ),
            const SizedBox(height: 12),
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, runSpacing: 8, children: [
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (o.popularCoinsValue > 0)
                  Text('${fa(o.popularCoinsValue)} سکه جدا', style: tBody(12, color: K.textSoft).copyWith(decoration: TextDecoration.lineThrough)),
                Text('هر ${fa(cases.length)} با هم', style: tBody(15, w: FontWeight.w900)),
              ]),
              GoldButton(price, height: 48, size: 15, wide: false),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _starterHero() {
    final api = Api.i;
    if (api.starterOwned) return const SizedBox.shrink(); // bought: nothing to sell here
    const id = 'starter_pack';
    final coins = api.productCoins(id);
    if (coins <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: GestureDetector(
        key: const ValueKey('shop-starter'),
        onTap: () => _buy(id),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF3A2E14), Color(0xFF221E16)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: K.brass, width: 1.5),
            boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 28, offset: Offset(0, 12))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('بسته‌ی شروع', style: tBody(13, color: const Color(0xFFC9A15E), w: FontWeight.w900))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
                child: Text('فقط یک بار', style: tBody(11.5, color: K.ink, w: FontWeight.w900)),
              ),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              const CoinIcon(size: 28),
              Text(fa(coins), style: tBody(30, w: FontWeight.w900).copyWith(height: 1.3)),
            ]),
            if (_cases(coins) > 0) ...[
              const SizedBox(height: 6),
              Text('حدود ${fa(_cases(coins))} پرونده‌ی بایگانی', style: tBody(12.5, color: K.textSoft)),
            ],
            const SizedBox(height: 10),
            Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(14)),
              child: Text(_priceOf(id), style: tBody(16, color: K.ink, w: FontWeight.w900)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _packs() {
    final anyTwice = ['coins_small', 'coins_medium', 'coins_large'].any((id) => Api.i.offers?.x2(id) ?? false);
    final best = anyTwice ? 'coins_medium' : _bestPackId;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: _pack('coins_small', 1, best: best == 'coins_small')),
        const SizedBox(width: 8),
        Expanded(child: _pack('coins_medium', 2, best: best == 'coins_medium')),
        const SizedBox(width: 8),
        Expanded(child: _pack('coins_large', 3, best: best == 'coins_large')),
      ]),
    );
  }

  Widget _pack(String id, int size, {required bool best}) {
    final api = Api.i;
    final base = api.productCoins(id);
    final twice = api.offers?.x2(id) ?? false;
    final shown = twice ? base * 2 : base;
    return GestureDetector(
      key: ValueKey('pack-$id'),
      onTap: () => _buy(id),
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(6, 16, 6, 10),
          decoration: BoxDecoration(
            color: K.night2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: best ? K.brass : const Color(0xFF2B2D31), width: best ? 1.5 : 1),
          ),
          child: Column(children: [
            SizedBox(
              height: 28,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (int i = 0; i < size; i++)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 1), child: CoinIcon(size: 18.0 + i * 3)),
              ]),
            ),
            const SizedBox(height: 4),
            if (twice) Text(fa(base), style: tBody(12, color: K.textSoft).copyWith(decoration: TextDecoration.lineThrough)),
            FittedBox(fit: BoxFit.scaleDown, child: Text(fa(shown), maxLines: 1, style: tBody(19, w: FontWeight.w900))),
            const Spacer(),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: K.night3, borderRadius: BorderRadius.circular(10)),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(_priceOf(id), maxLines: 1, style: tBody(12, w: FontWeight.w900))),
            ),
          ]),
        ),
        if (twice || best)
          Positioned(
            top: -10,
            left: 0,
            right: 0,
            child: Center(
              child: FittedBox(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
                  child: Text(twice ? '×۲ اولین بار' : 'بیشترین ارزش', maxLines: 1, style: tBody(10.5, color: K.ink, w: FontWeight.w900)),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  int _vipDaysLeft() {
    final until = Api.i.profile?.vipUntil;
    if (until == null) return 0;
    final left = until * 1000 - DateTime.now().millisecondsSinceEpoch;
    return left <= 0 ? 0 : (left / Duration.millisecondsPerDay).ceil();
  }

  /// The way into «دفتر کارآگاه», with how far the season is.
  Widget _passBanner() {
    final p = Api.i.seasonPass;
    if (p == null || !p.open) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Material(
        color: K.night2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFF34363B))),
        child: InkWell(
          key: const ValueKey('shop-pass'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PassScreen())),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('دفتر کارآگاه · ${p.title}', style: tBody(16, w: FontWeight.w900)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(value: p.progress, minHeight: 6, backgroundColor: K.night3, color: K.brass),
                  ),
                ]),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.chevron_right_rounded, color: K.textSoft),
            ]),
          ),
        ),
      ),
    );
  }

  /// The VIP card; a first month costs half.
  Widget _vipHero() {
    final o = Api.i.offers;
    final first = (o?.vipFirst ?? false) && _priceOf('vip_first_month').isNotEmpty;
    final vip = Api.i.profile?.vip ?? false;
    final full = o?.vipFull ?? false;
    return GestureDetector(
      key: const ValueKey('shop-vip'),
      onTap: () => showVipSheet(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF34363B))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
            Text('کارآگاه ویژه', style: tBody(17, w: FontWeight.w900)),
            if (first)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFF2B2412), borderRadius: BorderRadius.circular(99)),
                child: Text('ماه اول نصف قیمت', style: tBody(12, color: K.brass, w: FontWeight.w900)),
              ),
          ]),
          const SizedBox(height: 8),
          Text('۱۰ پرونده‌ی بایگانی در ماه · سرنخ اول رایگان · بدون تبلیغ', style: tBody(13, color: K.textSoft).copyWith(height: 1.8)),
          if (vip) ...[
            const SizedBox(height: 6),
            Text(
                [
                  'الان کارآگاه ویژه‌ای',
                  if (_vipDaysLeft() > 0) '${fa(_vipDaysLeft())} روز مانده',
                  if (full) 'کل بایگانی بازه' else if (o != null && o.vipActive) '${fa(o.vipPicksLeft)} انتخاب مانده',
                ].join(' · '),
                style: tBody(12.5, color: K.brass, w: FontWeight.w700)),
          ],
        ]),
      ),
    );
  }

  /// Everything paid with coins, apart from the Toman section: the kit and (from a new server) single tools.
  Widget _tools() {
    final k = Api.i.toolKit;
    if (k == null || !k.enabled || k.price <= 0) return const SizedBox.shrink();
    final prices = Api.i.toolPrices;
    final short = k.price - Api.i.coins;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 22),
      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text('ابزار کارآگاه', style: tBody(17, w: FontWeight.w900)),
        const SizedBox(width: 8),
        Text('با سکه', style: tBody(12, color: K.textSoft)),
      ]),
      const SizedBox(height: 10),
      KitCard(
        key: const ValueKey('kit-card'),
        kit: k,
        onTap: () => _buyTools('kit', 'کیف کارآگاه', k.price, (id) async => Api.i.buyKit(id)),
        action: short > 0
            ? Text('${fa(short)} سکه کم داری', key: const ValueKey('kit-short'), textAlign: TextAlign.center,
                style: tBody(12.5, color: K.inkSoft, w: FontWeight.w900))
            : null,
      ),
      for (final kind in KitCard.order)
        if ((prices[kind] ?? 0) > 0) _toolRow(kind, prices[kind]!),
    ]);
  }

  Widget _toolRow(String kind, int price) {
    final (name, what) = _toolText[kind]!;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        color: K.night2,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('tool-single-$kind'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _buyTools(kind, name, price, (id) => Api.i.buySingleTool(kind, id)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: K.night, shape: BoxShape.circle),
                child: ToolGlyph(kind, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: tBody(14, w: FontWeight.w900).copyWith(height: 1.4)),
                  Text(what, style: tBody(11.5, color: K.textSoft).copyWith(height: 1.5)),
                ]),
              ),
              const SizedBox(width: 8),
              CoinPrice(price, size: 14),
            ]),
          ),
        ),
      ),
    );
  }
}
