import 'package:flutter/material.dart';

import '../models/models.dart';
import '../screens/archive_screen.dart' show unlockQuotedCase;
import '../services/api.dart';
import '../theme.dart';

/// The moment a case closes on its third wrong accusation: nothing but the closed file, the paid second chance (its real
/// price from the server) and «بعداً».
class LostView extends StatefulWidget {
  const LostView({super.key, required this.caseId, required this.onLater});
  final String caseId;
  final VoidCallback onLater;

  @override
  State<LostView> createState() => _LostViewState();
}

class _LostViewState extends State<LostView> {
  CaseRow? _row; // null: offline, or the list does not have it: only «بعداً»
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Api.i.cases().then((c) {
      for (final r in [c.today, c.weekly, ...c.archive]) {
        if (r != null && r.id == widget.caseId && r.failed) {
          if (mounted) setState(() => _row = r);
          return;
        }
      }
    }).catchError((Object e) => debugPrint('cases: $e'));
  }

  Future<void> _again() async {
    final row = _row;
    if (row == null || _busy) return;
    setState(() => _busy = true);
    final ok = await unlockQuotedCase(context, row, confirmed: true);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(); // back on the case, with three fresh tries
  }

  @override
  Widget build(BuildContext context) {
    final row = _row;
    return Scaffold(
      key: const ValueKey('lost-view'),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              IconButton(
                tooltip: 'برگشت',
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(backgroundColor: K.night2, minimumSize: const Size(44, 44)),
                icon: const Icon(Icons.arrow_forward_rounded, color: K.text, size: 20),
              ),
              const Spacer(),
              const Plaques(count: 0, size: 20),
            ]),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: const BoxDecoration(
                        color: Color(0xFF241A1A), shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0xFF1E1718), spreadRadius: 10)]),
                    child: const Icon(Icons.search_rounded, color: K.stamp, size: 58),
                  ),
                  const SizedBox(height: 24),
                  Text('پرونده بسته شد', textAlign: TextAlign.center, style: tBody(28, w: FontWeight.w900)),
                  const SizedBox(height: 14),
                  Text('مقصر هنوز آزاده.', textAlign: TextAlign.center, style: tBody(14, color: K.textSoft)),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (row != null) ...[
                GestureDetector(
                  key: const ValueKey('lost-again'),
                  onTap: _again,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 72),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: K.brass,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(color: K.brass.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 10))],
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('فرصت دوباره', style: tBody(18, color: K.ink, w: FontWeight.w900)),
                      Text('${fa(row.unlockCost)} سکه · سه فرصت تازه', textAlign: TextAlign.center, style: tBody(14, color: K.ink, w: FontWeight.w900)),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextButton(
                key: const ValueKey('lost-later'),
                onPressed: widget.onLater,
                style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: Text('بعداً', style: tBody(14, color: K.textSoft)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
