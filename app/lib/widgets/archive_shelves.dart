import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/archive_logic.dart';
import '../services/archive_picks.dart';
import '../theme.dart';
import 'glyphs.dart';
import 'scene.dart';

/// Cases opened and not finished, newest first.
List<CaseRow> unfinishedCases(List<CaseRow> rows) =>
    archiveSorted([for (final r in rows) if (r.started && !r.locked && !r.solved && !r.failed) r], ArchiveSort.newest);

const int kShelfLength = 8;

/// The shelves above the full list. Only cases still to solve; an empty shelf is not shown.
/// «برای شروع»: the server's suggestions first, then the easiest ones. «محبوب کارآگاه‌ها»: by the weighted rating (by the
/// number of solvers when nobody rated yet). «آخر هفته‌ها»: the closed weekend cases.
List<({String id, String title, List<CaseRow> rows})> archiveShelves(List<CaseRow> rows, List<ArchivePick> picks) {
  final open = [for (final r in rows) if (!r.solved && !r.failed && !r.today) r];
  final first = <CaseRow>[for (final p in showablePicks(picks, rows)) p.row];
  final ids = {for (final r in first) r.id};
  for (final r in archiveSorted([for (final r in open) if (!r.weekend) r], ArchiveSort.easiest)) {
    if (first.length >= kShelfLength) break;
    if (ids.add(r.id)) first.add(r);
  }
  var popular = archiveSorted([for (final r in open) if (r.ratingCount > 0) r], ArchiveSort.popular);
  if (popular.isEmpty) {
    popular = [for (final r in open) if (r.solvers > 0) r]..sort((a, b) => b.solvers != a.solvers ? b.solvers - a.solvers : b.number - a.number);
  }
  final weekends = archiveSorted([for (final r in open) if (r.weekend) r], ArchiveSort.newest);
  return [
    (id: 'start', title: 'برای شروع', rows: first),
    (id: 'popular', title: 'محبوب کارآگاه‌ها', rows: popular.take(kShelfLength).toList()),
    (id: 'weekend', title: 'آخر هفته‌ها', rows: weekends.take(kShelfLength).toList()),
  ].where((s) => s.rows.isNotEmpty).toList();
}

class LockDot extends StatelessWidget {
  const LockDot({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), shape: BoxShape.circle),
        child: Icon(Icons.lock_rounded, color: K.brass, size: size / 2, semanticLabel: 'قفل'),
      );
}

class FreePill extends StatelessWidget {
  const FreePill({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(99)),
        child: Text('رایگان', style: tBody(11.5, color: K.ink, w: FontWeight.w900).copyWith(height: 1.5)),
      );
}

/// One shelf: a title and a row of small cards, the first one on the right.
class ArchiveShelf extends StatelessWidget {
  const ArchiveShelf({super.key, required this.title, required this.rows, required this.onOpen});
  final String title;
  final List<CaseRow> rows;
  final void Function(CaseRow) onOpen;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(title, style: tBody(17, w: FontWeight.w900))),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (i, r) in rows.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  _ShelfCard(row: r, onTap: () => onOpen(r)),
                ],
              ]),
            ),
          ]),
        ),
      );
}

class _ShelfCard extends StatelessWidget {
  const _ShelfCard({required this.row, required this.onTap});
  final CaseRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return GestureDetector(
      key: ValueKey('shelf-card-${row.id}'),
      onTap: onTap,
      child: Container(
        width: 136,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: K.night2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2B2D31)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 88,
            child: Stack(fit: StackFit.expand, children: [
              Opacity(opacity: row.locked ? 0.6 : 1, child: AnimatedScene(scene: row.scene, height: 88, animated: false)),
              if (row.locked) const Positioned(top: 7, left: 7, child: LockDot(size: 26)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                height: 40 * scale,
                child: Text(row.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: tBody(13, w: FontWeight.w900).copyWith(height: 1.45)),
              ),
              const SizedBox(height: 7),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                DifficultyBar(row.difficulty, compact: true),
                if (row.locked)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: row.unlockCost == 0 ? const FreePill() : CoinPrice(row.unlockCost, size: 12),
                    ),
                  ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The red-framed card of a case left in the middle: «ادامه», or «جهت فکر» to go straight to the first hint.
class UnfinishedCard extends StatelessWidget {
  const UnfinishedCard({super.key, required this.row, required this.onContinue, required this.onHint});
  final CaseRow row;
  final VoidCallback onContinue, onHint;

  Widget _button(Key key, Color color, VoidCallback onTap, Widget child, {Color? border}) => Expanded(
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(11),
            onTap: onTap,
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), border: border == null ? null : Border.all(color: border)),
              child: FittedBox(fit: BoxFit.scaleDown, child: child),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: GestureDetector(
          onTap: onContinue,
          child: Container(
            key: ValueKey('unfinished-${row.id}'),
            height: 132,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: K.night2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: K.stamp, width: 1.5),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(width: 120, child: AnimatedScene(scene: row.scene, height: 132, animated: false)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(row.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tBody(15, w: FontWeight.w900)),
                    const SizedBox(height: 6),
                    DifficultyBar(row.difficulty, compact: true),
                    const Spacer(),
                    Row(children: [
                      _button(ValueKey('continue-${row.id}'), K.stamp, onContinue,
                          Text('ادامه', style: tBody(13.5, color: const Color(0xFFFFF6EE), w: FontWeight.w900))),
                      const SizedBox(width: 8),
                      _button(
                          ValueKey('hint-${row.id}'),
                          K.night3,
                          onHint,
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.lightbulb_outline_rounded, color: K.brass, size: 16),
                            const SizedBox(width: 6),
                            Text('جهت فکر', style: tBody(13.5, w: FontWeight.w900)),
                          ]),
                          border: K.brass),
                    ]),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}
