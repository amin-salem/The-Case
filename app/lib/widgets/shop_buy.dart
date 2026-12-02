import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../screens/account_sheets.dart';
import '../services/api.dart';
import '../services/billing.dart';
import '../theme.dart';
import 'offline.dart';

/// One Toman purchase, the same everywhere (shop, home card, «سکه کمه»): secure the account first, pay through the
/// store, say what happened. Returns true when the purchase was delivered.
Future<bool> buyProduct(BuildContext context, String productId) async {
  if (!needOnline(context)) return false;
  if (!await offerSecure(context, afterSolve: false)) return false;
  while (context.mounted) {
    final (result, added) = await Billing.i.buy(productId);
    if (!context.mounted) return result == BuyResult.granted;
    switch (result) {
      case BuyResult.granted:
        toast(context, added > 0 ? '${fa(added)} سکه اضافه شد!' : 'خرید انجام شد!');
        return true;
      case BuyResult.pending:
        toast(context, 'پرداخت انجام شد؛ به‌محض وصل شدن اینترنت، خریدت اضافه می‌شه.');
        return false;
      case BuyResult.cancelled:
        return false;
      case BuyResult.unavailable:
        if (!await _explainProblem(context)) return false;
      case BuyResult.failed:
        toast(context, 'خرید انجام نشد. اگه پولی کم شده، نگران نباش؛ برمی‌گرده یا خریدت اضافه می‌شه.');
        return false;
    }
  }
  return false;
}

/// The price the player reads for a product: the store's own when it can tell us, else the server's text; '' = unknown.
String productPrice(String id) => Billing.i.price(id) ?? Api.i.price(id);

/// Tells WHY the purchase could not start (not just "install Bazaar"): missing, too old, no answer, other.
/// True: the player asked to try again.
Future<bool> _explainProblem(BuildContext context) async {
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
  if (choice == 'store') {
    for (final u in ['bazaar://details?id=com.farsitel.bazaar', 'https://cafebazaar.ir/app/com.farsitel.bazaar']) {
      try {
        if (await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication)) break;
      } catch (_) {}
    }
  }
  return choice == 'retry';
}

/// The four marks of «جعبه‌ی کارآگاه»: three magnifiers and one fingerprint.
const List<String> kBoxMarks = ['magnifier', 'magnifier', 'magnifier', 'fingerprint'];

/// «۰۹:۴۱:۲۲» until [end], never negative; ticks by itself.
class OfferCountdown extends StatefulWidget {
  const OfferCountdown(this.end, {super.key, this.prefix = '', this.style, this.onDone});
  final DateTime end;
  final String prefix;
  final TextStyle? style;
  final VoidCallback? onDone;

  static String text(Duration left) {
    final s = left.isNegative ? 0 : left.inSeconds;
    String two(int n) => fa(n).padLeft(2, fa(0));
    return '${two(s ~/ 3600)}:${two(s % 3600 ~/ 60)}:${two(s % 60)}';
  }

  @override
  State<OfferCountdown> createState() => _OfferCountdownState();
}

class _OfferCountdownState extends State<OfferCountdown> {
  Timer? _t;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!_done && !widget.end.isAfter(DateTime.now())) {
        _done = true;
        widget.onDone?.call();
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Text('${widget.prefix}${OfferCountdown.text(widget.end.difference(DateTime.now()))}', style: widget.style);
}

/// The gold filled button of the offers.
class GoldButton extends StatelessWidget {
  const GoldButton(this.label, {super.key, this.height = 50, this.size = 16, this.wide = true});
  final String label;
  final double height, size;
  final bool wide;

  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(minHeight: height, minWidth: wide ? double.infinity : 0),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(14)),
        child: Center(
          widthFactor: wide ? null : 1,
          heightFactor: 1,
          child: Text(label, textAlign: TextAlign.center, style: tBody(size, color: K.ink, w: FontWeight.w900)),
        ),
      );
}

/// The dark gold-edged card of the main offer.
const BoxDecoration kOfferCard = BoxDecoration(
  gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF3A2E14), Color(0xFF221E16)]),
  borderRadius: BorderRadius.all(Radius.circular(20)),
  border: Border.fromBorderSide(BorderSide(color: K.brass, width: 1.5)),
);
