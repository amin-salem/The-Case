import 'package:flutter/material.dart';

import '../models/tools.dart';
import '../theme.dart';
import 'glyphs.dart';

/// «کیف کارآگاه»: the tool bundle with what is inside it, the same card in the shop and in the help sheet.
class KitCard extends StatelessWidget {
  const KitCard({super.key, required this.kit, this.onTap, this.action, this.selected = false});
  final KitOffer kit;
  final VoidCallback? onTap;

  /// Extra line under the contents (a shortfall note or a button).
  final Widget? action;
  final bool selected;

  static const order = ['magnifier', 'fingerprint', 'camera'];

  int get total => kit.items.values.fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final saving = kit.singles > kit.price;
    return Semantics(
      button: onTap != null,
      label: 'کیف کارآگاه، ${fa(kit.price)} سکه',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: K.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? K.brass : K.paper, width: 2.5),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('کیف کارآگاه', style: tBody(16, w: FontWeight.w900, color: K.ink)),
                  Text('${fa(total)} ابزار با هم${saving ? '، ارزان‌تر' : ''}', style: tBody(12, color: K.inkSoft)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (saving) CoinPrice(kit.singles, size: 11.5, color: K.inkSoft, struck: true),
                CoinPrice(kit.price, size: 17, color: K.ink),
              ]),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              for (final (i, k) in order.where((k) => (kit.items[k] ?? 0) > 0).indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    key: ValueKey('kit-item-$k'),
                    height: 40,
                    decoration: BoxDecoration(color: const Color(0xFFD9D2C2), borderRadius: BorderRadius.circular(10)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      ToolGlyph(k, size: 20, color: K.ink),
                      const SizedBox(width: 6),
                      Text('×${fa(kit.items[k]!)}', style: tBody(14, w: FontWeight.w900, color: K.ink)),
                    ]),
                  ),
                ),
              ],
            ]),
            if (action != null) ...[const SizedBox(height: 10), action!],
          ]),
        ),
      ),
    );
  }
}
