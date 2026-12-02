import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/starter_offer.dart';
import '../theme.dart';
import 'shop_buy.dart';

/// The home page's one offer slot (only while there is no gift case): the starter pack for the first 24 hours (no countdown shown: the pack
/// stays in the shop, so a ticking clock would be fake urgency). The ✕ closes it for good; the shop keeps selling the pack.
class StarterHomeCard extends StatelessWidget {
  const StarterHomeCard({super.key, required this.end, required this.onOpen, required this.onClose});
  final DateTime end;
  final VoidCallback onOpen, onClose;

  static String closedFlag() => 'starter_card_closed_${Api.i.playerId}';

  /// When the card should go, or null when it must not show.
  static DateTime? visibleUntil(DateTime now) {
    final end = Api.i.offers?.starterEndsAt;
    if (end == null || !end.isAfter(now) || Api.i.starterOwned || Api.i.flag(closedFlag())) return null;
    if (Api.i.productCoins(kStarterId) <= 0 || productPrice(kStarterId).isEmpty) return null;
    return end;
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          key: const ValueKey('home-starter'),
          decoration: kOfferCard,
          child: Material(
            color: Colors.transparent,
            child: Row(children: [
              Expanded(
                child: InkWell(
                  key: const ValueKey('home-starter-open'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: onOpen,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 4, 14),
                    child: Row(children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: K.night, borderRadius: BorderRadius.circular(16)),
                        child: const CoinIcon(size: 34),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Text('${fa(Api.i.productCoins(kStarterId))} سکه', style: tBody(16, w: FontWeight.w900)),
                          Text('بسته‌ی شروع · فقط یک بار', style: tBody(12, color: K.kraft)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 110),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: GoldButton(productPrice(kStarterId).replaceAll('تومان', 'ت'), height: 40, size: 13, wide: false)),
                      ),
                    ]),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('home-starter-x'),
                tooltip: 'بستن',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, color: K.textSoft, size: 18),
              ),
            ]),
          ),
        ),
      );
}
