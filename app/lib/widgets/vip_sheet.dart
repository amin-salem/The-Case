import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/billing.dart';
import '../theme.dart';
import 'shop_buy.dart';

/// «کارآگاه ویژه» (board 7): the three benefits, the real price (first month half) and one button. Not renewed by itself.
Future<void> showVipSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1E1F22),
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => const VipSheet(),
    );

class VipSheet extends StatefulWidget {
  const VipSheet({super.key});

  @override
  State<VipSheet> createState() => _VipSheetState();
}

class _VipSheetState extends State<VipSheet> {
  bool _busy = false;

  Future<void> _buy(String id) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await buyProduct(context, id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  Widget _benefit(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: const Color(0xFF2B2412), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: K.brass, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: tBody(15, w: FontWeight.w700))),
        ]),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: ListenableBuilder(
            listenable: Listenable.merge([Api.i, Billing.i]),
            builder: (context, _) {
              final first = (Api.i.offers?.vipFirst ?? false) && productPrice('vip_first_month').isNotEmpty;
              final id = first ? 'vip_first_month' : 'vip_monthly';
              final price = productPrice(id);
              final full = productPrice('vip_monthly').replaceAll('تومان', '').trim();
              return Padding(
                key: const ValueKey('vip-sheet'),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0xFF34363B), borderRadius: BorderRadius.circular(3)))),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: Text('کارآگاه ویژه', style: tBody(22, w: FontWeight.w900))),
                    IconButton(
                      key: const ValueKey('vip-x'),
                      tooltip: 'بستن',
                      onPressed: () => Navigator.pop(context),
                      style: IconButton.styleFrom(backgroundColor: K.night3, minimumSize: const Size(44, 44)),
                      icon: const Icon(Icons.close_rounded, color: K.textSoft, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _benefit(Icons.lock_outline_rounded, '۱۰ پرونده‌ی بایگانی در ماه، انتخاب خودت'),
                  _benefit(Icons.lightbulb_outline_rounded, 'سرنخ اول هر پرونده رایگان'),
                  _benefit(Icons.search_rounded, 'ردیف ویژه‌ی دفتر کارآگاه'),
                  if (price.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(color: K.night, borderRadius: BorderRadius.circular(14)),
                      child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, children: [
                        if (first && full.isNotEmpty)
                          Text(full, style: tBody(13, color: K.textSoft).copyWith(decoration: TextDecoration.lineThrough)),
                        Text(first ? 'ماه اول $price' : '۳۰ روز · $price', style: tBody(13, w: FontWeight.w900)),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      key: const ValueKey('vip-buy'),
                      onTap: () => _buy(id),
                      child: GoldButton(first ? 'ماه اول نصف قیمت' : 'کارآگاه ویژه شو', height: 60, size: 17),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text('تمدید خودکار نیست', textAlign: TextAlign.center, style: tBody(12, color: K.textSoft)),
                ]),
              );
            },
          ),
        ),
      );
}
