import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/billing.dart';
import '../widgets/glyphs.dart';
import '../widgets/shop_buy.dart';
import '../theme.dart';
import '../widgets/offline.dart';
import '../services/starter_offer.dart';
import '../widgets/starter_sheet.dart';
import 'shop_screen.dart';

/// "Not enough coins" at the moment of need: what is missing, the detective box when a tool was wanted, and the smallest
/// coin pack that covers it. Closes in one tap and never blocks anything.
Future<void> showNeedCoins(BuildContext context, int need, {String? what, bool starter = false, bool tools = false}) async {
  // for a hint, tool or archive case the starter pack (at most twice per account, closes in one tap) takes this moment when it may; it carries the ad route too
  if (starter && await maybeShowStarterSheet(context, StarterMoment.lackCoins, need: need, what: what)) return;
  if (!context.mounted) return;
  unawaited(Api.i.shopOffers());
  final r = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: const Color(0xFF1E1F22),
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => NeedCoinsSheet(need: need, what: what, tools: tools),
  );
  if (!context.mounted) return;
  if (r == 'shop') await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()));
  if (r == 'ad' && context.mounted) await watchAd(context);
}

class NeedCoinsSheet extends StatefulWidget {
  const NeedCoinsSheet({super.key, required this.need, this.what, this.tools = false});
  final int need;
  final String? what;
  final bool tools;

  /// The smallest coin pack (with its first-purchase double) that covers the shortfall; the biggest when none does.
  static String? packFor(int short) {
    String? last;
    for (final id in const ['coins_small', 'coins_medium', 'coins_large']) {
      final c = Api.i.productCoins(id);
      if (c <= 0 || productPrice(id).isEmpty) continue;
      last = id;
      if (c * ((Api.i.offers?.x2(id) ?? false) ? 2 : 1) >= short) return id;
    }
    return last;
  }

  @override
  State<NeedCoinsSheet> createState() => _NeedCoinsSheetState();
}

class _NeedCoinsSheetState extends State<NeedCoinsSheet> {
  bool _busy = false;

  Future<void> _buy(String id) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await buyProduct(context, id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: ListenableBuilder(listenable: Listenable.merge([Api.i, Billing.i]), builder: (context, _) => _body(context)),
        ),
      );

  Widget _body(BuildContext context) {
    final api = Api.i;
    final boxPrice = productPrice('detective_box');
    final box = widget.tools && (api.offers?.boxAvailable ?? false) && boxPrice.isNotEmpty;
    final pack = NeedCoinsSheet.packFor(widget.need - api.coins);
    final twice = pack != null && (api.offers?.x2(pack) ?? false);
    final base = pack == null ? 0 : api.productCoins(pack);
    return Padding(
      key: const ValueKey('need-coins'),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0xFF34363B), borderRadius: BorderRadius.circular(3)))),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('سکه کمه', style: tBody(20, w: FontWeight.w900)),
              const SizedBox(height: 4),
              Row(children: [
                const CoinIcon(size: 14),
                const SizedBox(width: 6),
                Flexible(child: Text('${fa(api.coins)} داری · ${widget.what ?? 'لازم'} ${fa(widget.need)}', style: tBody(13, color: K.textSoft))),
              ]),
            ]),
          ),
          IconButton(
            key: const ValueKey('need-x'),
            tooltip: 'بستن',
            onPressed: () => Navigator.pop(context),
            style: IconButton.styleFrom(backgroundColor: K.night3, minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.close_rounded, color: K.textSoft, size: 20),
          ),
        ]),
        if (box) ...[
          const SizedBox(height: 16),
          GestureDetector(
            key: const ValueKey('need-box'),
            onTap: () => _buy('detective_box'),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: kOfferCard,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('جعبه‌ی کارآگاه', style: tBody(17, w: FontWeight.w900)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in kBoxMarks)
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: K.night,
                        borderRadius: BorderRadius.circular(14),
                        border: k == 'fingerprint' ? Border.all(color: K.brass, width: 1.5) : null,
                      ),
                      child: ToolGlyph(k, size: 22),
                    ),
                ]),
                const SizedBox(height: 12),
                GoldButton(boxPrice),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (pack != null)
          Material(
            color: K.night3,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: ValueKey('need-pack-$pack'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => _buy(pack),
              child: Container(
                constraints: const BoxConstraints(minHeight: 58),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(children: [
                  const CoinIcon(size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      if (twice) Text(fa(base), style: tBody(15, color: K.textSoft).copyWith(decoration: TextDecoration.lineThrough)),
                      Text('${fa(twice ? base * 2 : base)} سکه', style: tBody(15, w: FontWeight.w900)),
                      if (twice)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
                          child: Text('×۲ اولین بار', style: tBody(11, color: K.ink, w: FontWeight.w900)),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Text(productPrice(pack), style: tBody(13, color: K.kraft, w: FontWeight.w700)),
                ]),
              ),
            ),
          )
        else
          // nothing is known about the packs: the shop explains why
          GestureDetector(onTap: () => Navigator.pop(context, 'shop'), child: const GoldButton('فروشگاه')),
        if (api.adsEnabled)
          TextButton(
            onPressed: () => Navigator.pop(context, 'ad'),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            child: Text('دیدن تبلیغ و گرفتن سکه', style: tBody(13, color: K.textSoft, w: FontWeight.w800)),
          ),
      ]),
    );
  }
}

/// Shows a (placeholder) rewarded ad, then asks the server for the reward.
/// Replace the waiting part with Tapsell / Adivery later.
Future<void> watchAd(BuildContext context) async {
  if (!needOnline(context)) return;
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _FakeAd(),
  );
  if (ok != true || !context.mounted) return;
  try {
    final added = await Api.i.adReward();
    if (context.mounted) toast(context, '${fa(added)} سکه گرفتی!');
  } on ApiException catch (e) {
    if (context.mounted) toast(context, Api.friendly(e));
  } catch (e) {
    if (context.mounted) toast(context, Api.friendly(e));
  }
}

class _FakeAd extends StatefulWidget {
  const _FakeAd();

  @override
  State<_FakeAd> createState() => _FakeAdState();
}

class _FakeAdState extends State<_FakeAd> {
  int _left = 5;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        Navigator.pop(context, true);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: K.night3,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.ondemand_video_rounded, size: 48, color: K.brass),
          const SizedBox(height: 10),
          Text('تبلیغ آزمایشی', style: tDisplay(18)),
          Text('${fa(_left)} ثانیه...', style: tBody(14, color: K.textSoft)),
        ]),
      );
}

/// Asks "are you sure?" with a stamp-styled confirm button.
Future<bool> confirm(BuildContext context, String title, String body, String yes) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: K.paper,
      scrollable: true, // long texts on a small phone / large font
      title: Text(title, style: tDisplay(20, color: K.ink)),
      content: Text(body, style: tBody(15, color: K.ink)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('نه', style: tBody(15, color: K.inkSoft))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: K.stamp),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yes, style: tBody(15, color: Colors.white, w: FontWeight.w700)),
        ),
      ],
    ),
  );
  return r == true;
}
