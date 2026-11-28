import 'package:flutter/material.dart';

import '../models/models.dart';
import '../screens/shop_screen.dart';
import '../services/api.dart';
import '../services/starter_offer.dart';
import '../theme.dart';
import 'character.dart';
import 'case_actions.dart';
import 'glyphs.dart';
import 'scene.dart';
import 'starter_sheet.dart';

/// The sheet before opening a locked case: its scene, the opening lines, how hard it is and what is inside.
/// Returns true when the player pressed «باز کن» (the price is on the button; the caller does the unlock).
Future<bool> showCasePreview(BuildContext context, CaseRow row) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CasePreviewSheet(row: row),
  );
  return ok == true;
}

class CasePreviewSheet extends StatefulWidget {
  const CasePreviewSheet({super.key, required this.row});
  final CaseRow row;

  @override
  State<CasePreviewSheet> createState() => _CasePreviewSheetState();
}

class _CasePreviewSheetState extends State<CasePreviewSheet> {
  late final Future<CasePreview?> _load = Api.i.casePreview(widget.row.id);

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    return Container(
      key: const ValueKey('case-preview'),
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: K.night2, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      child: SafeArea(
        top: false,
        child: FutureBuilder<CasePreview?>(
          future: _load,
          builder: (context, snap) {
            final p = snap.data;
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _head(row),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (snap.connectionState != ConnectionState.done)
                          const SizedBox(height: 126, child: Center(child: CircularProgressIndicator(color: K.brass)))
                        else if (p != null && p.intro.isNotEmpty)
                          _intro(p.intro),
                        const SizedBox(height: 14),
                        _tiles(row, p),
                        if (p != null) ...[const SizedBox(height: 14), _inside(p)],
                      ]),
                    ),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: ListenableBuilder(listenable: Api.i, builder: (_, __) => _button(row)),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _head(CaseRow row) => SizedBox(
        height: 200,
        child: Stack(fit: StackFit.expand, children: [
          AnimatedScene(scene: row.scene, height: 200),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00202124), K.night2], stops: [0.35, 1]),
            ),
          ),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                  width: 40, height: 4, decoration: BoxDecoration(color: const Color(0x99E6E2DA), borderRadius: BorderRadius.circular(99))),
            ),
          ),
          Positioned(
            top: 14,
            left: 14,
            child: IconButton(
              key: const ValueKey('preview-close'),
              tooltip: 'بستن',
              style: IconButton.styleFrom(backgroundColor: const Color(0xB3111214)),
              onPressed: () => Navigator.pop(context, false),
              icon: const Icon(Icons.close_rounded, color: K.text, size: 18),
            ),
          ),
          Positioned(
            top: 18,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(color: const Color(0xD917181A), borderRadius: BorderRadius.circular(10)),
              child: Text('شماره‌ی ${fa(row.number)}', style: tBody(11.5, w: FontWeight.w900)),
            ),
          ),
          Positioned(
            right: 16,
            left: 16,
            bottom: 6,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(row.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: tBody(25, w: FontWeight.w900).copyWith(height: 1.3)),
              if (row.location.isNotEmpty)
                Text(row.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: tBody(12, color: K.textSoft)),
            ]),
          ),
        ]),
      );

  /// The first lines on paper, fading out: enough to want the rest.
  Widget _intro(String text) => Container(
        constraints: const BoxConstraints(maxHeight: 126),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: K.paper, borderRadius: BorderRadius.circular(16)),
        child: Stack(children: [
          SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(text, style: tBody(14, color: K.ink).copyWith(height: 1.95)),
            ),
          ),
          const Positioned(
            right: 0,
            left: 0,
            bottom: 0,
            height: 34,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00E9E4D8), K.paper]),
              ),
            ),
          ),
        ]),
      );

  Widget _tile(Widget top, String label, {Color color = K.textSoft}) => Expanded(
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFF26272B), borderRadius: BorderRadius.circular(12)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            top,
            const SizedBox(height: 3),
            FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: tBody(11.5, color: color, w: FontWeight.w700).copyWith(height: 1.4))),
          ]),
        ),
      );

  /// Difficulty always; the typical time and the solve rate only when the server has enough detectives to say.
  Widget _tiles(CaseRow row, CasePreview? p) {
    final level = clampDifficulty(row.difficulty);
    final minutes = p?.typicalMinutes, rate = p?.solveRate ?? row.solveRate;
    final number = tBody(16, w: FontWeight.w900).copyWith(height: 1.3);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _tile(DifficultyBar(level, compact: true), kDifficultyLabels[level - 1], color: kDifficultyColors[level - 1]),
        if (minutes != null) ...[const SizedBox(width: 6), _tile(Text('${fa(minutes)}′', style: number), 'زمان معمول')],
        if (rate != null) ...[const SizedBox(width: 6), _tile(Text('${fa(rate)}٪', style: number), 'کارآگاه‌ها حلش کردن')],
      ]),
    );
  }

  Widget _inside(CasePreview p) {
    final faces = p.faces.take(8).toList();
    return Row(children: [
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final f in faces)
                Align(
                  widthFactor: 0.8,
                  child: ColorFiltered(
                    colorFilter: SuspectRing.grey,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: K.night2, shape: BoxShape.circle),
                      child: SuspectPortrait(f, size: 34, circle: true),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
            ]),
          ),
        ),
      ),
      Text('${fa(p.suspectCount)} مظنون · ${fa(p.evidenceCount)} مدرک', style: tBody(12.5, color: K.textSoft)),
    ]);
  }

  Widget _button(CaseRow row) {
    final cost = row.unlockCost;
    final short = cost - Api.i.coins;
    Widget big({required Key key, required Color color, required VoidCallback onTap, required Widget child}) => Material(
          color: color,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: SizedBox(height: 56, child: Center(child: child)),
          ),
        );
    if (cost > 0 && short > 0) {
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        big(
          key: const ValueKey('preview-buy-coins'),
          color: K.brass,
          onTap: _buyCoins,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const CoinIcon(size: 18),
            const SizedBox(width: 8),
            Text('خرید سکه', style: tBody(17, color: K.ink, w: FontWeight.w900)),
          ]),
        ),
        const SizedBox(height: 8),
        Text('${fa(short)} سکه کم داری · قیمت این پرونده ${fa(cost)}',
            textAlign: TextAlign.center, style: tBody(12.5, color: K.textSoft)),
      ]);
    }
    return big(
      key: const ValueKey('preview-open'),
      color: K.stamp,
      onTap: () => Navigator.pop(context, true),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(cost == 0 ? 'باز کن · رایگان' : 'باز کن', style: tBody(17, color: const Color(0xFFFFF6EE), w: FontWeight.w900)),
        if (cost > 0) ...[
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(99)),
            child: CoinPrice(cost, size: 15, color: const Color(0xFFFFF6EE)),
          ),
        ],
      ]),
    );
  }

  /// Short of coins: the starter pack when it may be offered, else the shop.
  Future<void> _buyCoins() async {
    final short = widget.row.unlockCost - Api.i.coins;
    if (short <= 0) return;
    if (await maybeShowStarterSheet(context, StarterMoment.lackCoins, need: widget.row.unlockCost, what: 'باز کردن این پرونده')) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()));
  }
}
