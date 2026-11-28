import 'dart:math';

import 'account_sheets.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api.dart';
import '../services/billing.dart';
import '../services/shop_value.dart';
import '../theme.dart';
import '../widgets/glyphs.dart';
import '../widgets/kit_card.dart';
import '../widgets/offline.dart';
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
      await showNeedCoins(context, price, what: title, starter: true);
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
        await showNeedCoins(context, e.need > 0 ? e.need : price, what: title, starter: true);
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

  Future<void> _buy(String productId, String title) async {
    if (!needOnline(context)) return;
    if (!await offerSecure(context, afterSolve: false)) return;
    if (!mounted) return;
    _lastId = productId;
    _lastTitle = title;
    setState(() => _busy = true);
    try {
      final (result, added) = await Billing.i.buy(productId);
      if (!mounted) return;
      switch (result) {
        case BuyResult.granted:
          toast(context, added > 0 ? '${fa(added)} سکه اضافه شد!' : 'خرید انجام شد!');
        case BuyResult.pending:
          toast(context, 'پرداخت انجام شد؛ به‌محض وصل شدن اینترنت، خریدت اضافه می‌شه.');
        case BuyResult.cancelled:
          break;
        case BuyResult.unavailable:
          await _explainProblem();
        case BuyResult.failed:
          toast(context, 'خرید انجام نشد. اگه پولی کم شده، نگران نباش؛ برمی‌گرده یا خریدت اضافه می‌شه.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Tells WHY the purchase could not start (not just "install Bazaar"): missing, too old, no answer, other.
  Future<void> _explainProblem() async {
    final problem = Billing.i.problem;
    final text = billingProblemText(problem) ?? billingProblemText(BillingProblem.other)!;
    final openStore = problem == BillingProblem.notInstalled || problem == BillingProblem.tooOld;
    final retry = problem == BillingProblem.timeout || problem == BillingProblem.other;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: K.night,
          title: Text('خرید شروع نشد', style: tDisplay(18)),
          content: Text(text),
          actions: [
            if (openStore) TextButton(onPressed: () => Navigator.pop(ctx, 'store'), child: Text('باز کردن $kStoreName')),
            if (retry) TextButton(onPressed: () => Navigator.pop(ctx, 'retry'), child: const Text('دوباره امتحان کن')),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن')),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'store') {
      for (final u in ['bazaar://details?id=com.farsitel.bazaar', 'https://cafebazaar.ir/app/com.farsitel.bazaar']) {
        try {
          if (await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication)) break;
        } catch (_) {}
      }
    } else if (choice == 'retry') {
      await _buyAgain();
    }
  }

  String? _lastId, _lastTitle;
  Future<void> _buyAgain() async {
    if (_lastId != null) await _buy(_lastId!, _lastTitle ?? '');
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
                    ListenableBuilder(listenable: api, builder: (_, __) => _starterHero()),
                    const SizedBox(height: 18),
                    Text('سکه', style: tBody(17, w: FontWeight.w900)),
                    const SizedBox(height: 14),
                    ListenableBuilder(listenable: Listenable.merge([api, Billing.i]), builder: (_, __) => _packs()),
                    const SizedBox(height: 18),
                    ListenableBuilder(listenable: api, builder: (_, __) => _vipHero()),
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
                      Text('پرداخت امن از $kStoreName', style: tBody(11.5, color: K.textSoft)),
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

  String _priceOf(String id) => Billing.i.price(id) ?? Api.i.price(id);

  String _priceOf(String id) => Billing.i.price(id) ?? Api.i.price(id);

  /// The bag with the most coins per toman (real prices); null when unknown or tied.
  String? get _bestPackId => ShopValue.bestValueId({
        for (final id in ['coins_small', 'coins_medium', 'coins_large']) id: (coins: Api.i.productCoins(id), toman: _toman(_priceOf(id))),
      });

  /// Archive cases a coin amount opens at the middle difficulty price (150).
  int _cases(int coins) => ShopValue.cases(coins);

  Widget _starterHero() {
    final api = Api.i;
    if (api.profile?.noAds ?? false) return const SizedBox.shrink(); // bought (or VIP): nothing to sell here
    const id = 'starter_pack';
    final coins = api.productCoins(id);
    if (coins <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: GestureDetector(
        key: const ValueKey('shop-starter'),
        onTap: () => _buy(id, 'بسته‌ی شروع'),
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
              Text('+ بدون تبلیغ', style: tBody(13)),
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
    final best = _bestPackId;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: _pack('coins_small', 'کیسه‌ی کوچیک', 1, best: best == 'coins_small')),
        const SizedBox(width: 8),
        Expanded(child: _pack('coins_medium', 'کیسه‌ی بزرگ', 2, best: best == 'coins_medium')),
        const SizedBox(width: 8),
        Expanded(child: _pack('coins_large', 'گاوصندوق', 3, best: best == 'coins_large')),
      ]),
    );
  }

  Widget _pack(String id, String title, int size, {required bool best}) {
    final api = Api.i;
    return GestureDetector(
      key: ValueKey('pack-$id'),
      onTap: () => _buy(id, title),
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
            FittedBox(fit: BoxFit.scaleDown, child: Text(fa(api.productCoins(id)), maxLines: 1, style: tBody(19, w: FontWeight.w900))),
            Text(title, textAlign: TextAlign.center, maxLines: 2, style: tBody(11.5, color: K.textSoft)),
            if (_cases(api.productCoins(id)) > 0)
              Text('≈ ${fa(_cases(api.productCoins(id)))} پرونده', textAlign: TextAlign.center, style: tBody(11, color: const Color(0xFFC9A15E))),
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
        if (best)
          Positioned(
            top: -10,
            left: 0,
            right: 0,
            child: Center(
              child: FittedBox(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
                  child: Text('بیشترین ارزش', maxLines: 1, style: tBody(10.5, color: K.ink, w: FontWeight.w900)),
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

  /// The 30-day VIP card.
  Widget _vipHero() {
    const id = 'vip_monthly';
    final vip = Api.i.profile?.vip ?? false;
    return GestureDetector(
      key: const ValueKey('shop-vip'),
      onTap: () => _buy(id, 'کارآگاه ویژه'),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF34363B))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('کارآگاه ویژه', style: tBody(17, w: FontWeight.w900))),
            Text('۳۰ روز', style: tBody(12, color: K.textSoft)),
          ]),
          const SizedBox(height: 6),
          Text('کل بایگانی باز، بدون سکه', style: tBody(13)),
          Text('سرنخ اول هر پرونده رایگان', style: tBody(13)),
          if (vip) ...[
            const SizedBox(height: 4),
            Text('الان کارآگاه ویژه‌ای${_vipDaysLeft() > 0 ? ' · ${fa(_vipDaysLeft())} روز مانده' : ''}؛ با خرید دوباره ۳۰ روز اضافه می‌شه.',
                style: tBody(12.5, color: K.brass, w: FontWeight.w700)),
          ],
          const SizedBox(height: 10),
          Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: K.brass, width: 1.5)),
            child: Text(_priceOf(id), style: tBody(15, color: K.brass, w: FontWeight.w900)),
          ),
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
