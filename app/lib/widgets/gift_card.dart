import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../screens/dialogs.dart';
import '../services/api.dart';
import '../theme.dart';
import 'offline.dart';

/// «این پرونده رو هدیه بده» (board 8): the case, one button with the price, and the message the friend gets. A gift already
/// paid and not used is only sent again. [pickable]: opened from the shop, a tap on the case chooses another solved one.
class GiftCard extends StatefulWidget {
  const GiftCard({super.key, this.caseId, this.pickable = false, this.margin = EdgeInsets.zero});
  final String? caseId;
  final bool pickable;
  final EdgeInsetsGeometry margin;

  @override
  State<GiftCard> createState() => _GiftCardState();
}

class _GiftCardState extends State<GiftCard> {
  GiftQuote? _q;
  bool _asked = false, _busy = false;
  String? _requestId; // kept until the server answered: a retry after a lost answer never pays twice

  @override
  void initState() {
    super.initState();
    if (Api.i.giftsOn) unawaited(_load(widget.caseId));
  }

  Future<void> _load(String? caseId) async {
    final q = await Api.i.giftQuote(caseId);
    if (!mounted) return;
    setState(() {
      _asked = true;
      if (q != null) _q = q;
    });
  }

  String _newId() {
    final rng = Random.secure();
    return List.generate(16, (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[rng.nextInt(36)]).join();
  }

  Future<void> _share(String title, String code) => SharePlus.instance.share(ShareParams(text: giftShareText(title, code, Api.i.shareUrl)));

  Future<void> _tap(GiftQuote q) async {
    if (_busy) return;
    if (q.code != null) return _share(q.title, q.code!);
    if (!needOnline(context)) return;
    if (Api.i.coins < q.price) {
      await showNeedCoins(context, q.price, what: 'هدیه به دوست', starter: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final code = await Api.i.buyGift(q.caseId, _requestId ??= _newId(), q.price);
      _requestId = null;
      await _load(q.caseId);
      if (mounted) await _share(q.title, code);
    } on ApiException catch (e) {
      if (e.status < 500) _requestId = null; // a refusal paid nothing; after a server error the same id is sent again
      if (!mounted) return;
      if (e.code == 'not_enough_coins') {
        await showNeedCoins(context, q.price, what: 'هدیه به دوست', starter: true);
      } else {
        toast(context, Api.friendly(e));
        await _load(q.caseId);
      }
    } catch (e) {
      if (mounted) toast(context, Api.friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(GiftQuote q) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: K.night2,
      builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.symmetric(vertical: 8), children: [
        for (final (id, title) in q.choices) ListTile(key: ValueKey('gift-choice-$id'), title: Text(title, style: tBody(14.5)), onTap: () => Navigator.pop(ctx, id)),
      ]),
    );
    if (id != null && mounted) {
      _requestId = null;
      await _load(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _q;
    if (q == null || q.caseId.isEmpty) {
      return widget.pickable && _asked && q != null
          ? Text('اول یه پرونده حل کن؛ بعد می‌تونی هدیه‌اش بدی.', key: const ValueKey('gift-empty'), textAlign: TextAlign.center, style: tBody(14, color: K.textSoft))
          : const SizedBox.shrink();
    }
    return Padding(
      padding: widget.margin,
      child: Column(key: const ValueKey('gift-card'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const GiftTile(size: 52, icon: 26),
              const SizedBox(width: 12),
              Expanded(child: Text('این پرونده رو هدیه بده', style: tBody(17, w: FontWeight.w900))),
            ]),
            const SizedBox(height: 16),
            GestureDetector(
              key: const ValueKey('gift-case'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.pickable && q.choices.length > 1 ? () => _pick(q) : null,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: K.night, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Container(
                    width: 56,
                    height: 74,
                    decoration: BoxDecoration(color: const Color(0xFF2E3238), borderRadius: BorderRadius.circular(7), border: Border.all(color: const Color(0xFF4A4E55))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(q.title, style: tBody(15, w: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text('دوستت بدون سکه بازش می‌کنه', style: tBody(12, color: K.textSoft)),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('gift-buy'),
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54), backgroundColor: K.brass, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _busy ? null : () => _tap(q),
              child: q.code != null
                  ? Text('فرستادن', style: tBody(16, color: K.night, w: FontWeight.w900))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('هدیه · ${fa(q.price)}', style: tBody(16, color: K.night, w: FontWeight.w900)),
                      const SizedBox(width: 6),
                      const CoinIcon(size: 18),
                    ]),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF1E2A22), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF2E4434))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('پیامی که دوستت می‌گیره', style: tBody(12, color: const Color(0xFF8FB79A), w: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(giftMessage(q.title), style: tBody(14).copyWith(height: 1.9)),
            if (q.code != null) Text('کد هدیه: ${q.code}', key: const ValueKey('gift-code'), style: tBody(14, w: FontWeight.w900)),
          ]),
        ),
      ]),
    );
  }
}

/// The gold gift box in its dark square (board 5 row and board 8 title).
class GiftTile extends StatelessWidget {
  const GiftTile({super.key, required this.size, required this.icon});
  final double size, icon;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: const Color(0xFF2B2412), borderRadius: BorderRadius.circular(size < 50 ? 14 : 16)),
        child: Icon(Icons.card_giftcard_rounded, color: K.brass, size: icon),
      );
}

/// The shop's «هدیه به دوست»: the same card, for any case already solved.
class GiftScreen extends StatelessWidget {
  const GiftScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: K.night, title: Text('هدیه به دوست', style: tBody(19, w: FontWeight.w900))),
        body: GrainBackground(
          child: SafeArea(top: false, child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 28), children: const [GiftCard(pickable: true)])),
        ),
      );
}
