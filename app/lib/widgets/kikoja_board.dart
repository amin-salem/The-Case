import 'package:flutter/material.dart';

import '../screens/main_shell.dart';
import '../services/api.dart';
import '../services/board_text.dart';
import '../theme.dart';
import 'avatar_frame.dart';
import 'kikoja_flame.dart';
import 'state_view.dart';

/// docs/design-system/kikoja-canvas/Board.dc.html: who solved today's «کی کجا؟», one level at a time. Plaques first, then time.
class KikojaBoard extends StatefulWidget {
  const KikojaBoard({super.key, required this.friends, required this.onFriends});
  final bool friends;
  final ValueChanged<bool> onFriends;

  @override
  State<KikojaBoard> createState() => _KikojaBoardState();
}

class _KikojaBoardState extends State<KikojaBoard> with AutomaticKeepAliveClientMixin {
  static const _levels = {'easy': 'آسان', 'medium': 'متوسط', 'hard': 'سخت'};
  String _level = 'easy';
  final List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic>? _me;
  int _total = 0;
  int? _next;
  Object? _error;
  bool _loading = true;
  int _serial = 0; // only the newest request may change the screen

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant KikojaBoard old) {
    super.didUpdateWidget(old);
    if (old.friends != widget.friends) _load();
  }

  Future<void> _load({int offset = 0}) async {
    final mine = ++_serial;
    _loading = true;
    _error = null;
    if (offset == 0) _rows.clear();
    try {
      final j = await Api.i.kikojaBoard(_level, friends: widget.friends, offset: offset);
      if (!mounted || mine != _serial) return;
      setState(() {
        final have = {for (final r in _rows) r['pid']};
        _rows.addAll([for (final r in (j['rows'] as List? ?? const [])) (r as Map).cast<String, dynamic>()].where((r) => !have.contains(r['pid'])));
        _me = (j['me'] as Map?)?.cast<String, dynamic>();
        _total = (j['total'] as num?)?.toInt() ?? 0;
        _next = (j['next_offset'] as num?)?.toInt();
        _loading = false;
      });
    } catch (e) {
      if (!mounted || mine != _serial) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Widget _pill(Key key, String label, bool on, VoidCallback tap) => Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: SizedBox(
            height: 44,
            child: Center(
              widthFactor: 1,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: on ? K.night3 : null, borderRadius: BorderRadius.circular(99), border: Border.all(color: on ? K.text : K.locked)),
                child: Text(label, maxLines: 1, style: Ts.body.copyWith(height: 1.2, color: on ? K.text : K.textSoft, fontWeight: on ? FontWeight.w700 : null)),
              ),
            ),
          ),
        ),
      );

  Widget _row(Map<String, dynamic> r) {
    final me = r['me'] == true, rank = (r['rank'] as num?)?.toInt() ?? 0;
    final color = me ? K.brass : K.text;
    return Container(
      key: ValueKey('kk-row-${r['pid']}'),
      constraints: const BoxConstraints(minHeight: 56),
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: me ? K.brassDim : null, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        SizedBox(
            width: 28,
            child: FittedBox(
                fit: BoxFit.scaleDown, child: Text(fa(rank), style: Ts.bodyStrong.copyWith(fontWeight: FontWeight.w900, color: me || rank == 1 ? K.brass : K.textSoft)))),
        const SizedBox(width: 8),
        AvatarWithFrame(avatar: '${r['avatar_id'] ?? ''}', frame: '${r['avatar_frame'] ?? ''}', size: 36),
        const SizedBox(width: 12),
        Expanded(child: Text(me ? 'تو' : '${r['nickname'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Ts.bodyStrong.copyWith(color: color))),
        KikojaDots((r['stars'] as num?)?.toInt() ?? 0),
        const SizedBox(width: 12),
        ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44),
            child: Text(boardTime((r['secs'] as num?)?.toInt() ?? 0), textAlign: TextAlign.end, style: Ts.bodyStrong.copyWith(fontWeight: FontWeight.w900, color: color))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final me = _me;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Row(children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final l in _levels.entries) ...[
                      _pill(ValueKey('kk-level-${l.key}'), l.value, _level == l.key, () {
                        setState(() => _level = l.key);
                        _load();
                      }),
                      const SizedBox(width: 8),
                    ],
                  ]),
                ),
              ),
            ),
            if (Api.i.friendsOn) _pill(const ValueKey('kk-friends'), 'دوستان', widget.friends, () => widget.onFriends(!widget.friends)),
          ]),
        ),
      ),
      Expanded(
        child: RefreshIndicator(
          color: K.brass,
          onRefresh: _load,
          child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
            for (final r in _rows) _row(r),
            if (me != null && _rows.isNotEmpty && !_rows.any((r) => r['me'] == true)) _row(me), // my own place, further down
            if (_loading)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: K.brass)))
            else if (_error != null)
              SizedBox(height: 400, child: StateView.forError(_error!, onRetry: () => _load()))
            else if (_rows.isEmpty)
              StateView.empty(
                key: const ValueKey('kk-empty'),
                icon: Icons.emoji_events_outlined,
                title: 'جدول هنوز خالیه',
                body: widget.friends ? 'هنوز هیچ‌کدوم از دوستات این معما رو حل نکردن.' : 'اولین کارآگاه باش!',
                primaryLabel: 'برو سراغ «کی کجا؟»',
                onPrimary: () => MainShell.tab.value = MainShell.home,
              )
            else if (_next != null)
              TextButton(
                  key: const ValueKey('kk-more'),
                  onPressed: () {
                    final offset = _next!;
                    setState(() => _loading = true);
                    _load(offset: offset);
                  },
                  child: Text('بیشتر نشون بده', style: Ts.body.copyWith(color: K.textSoft))),
          ]),
        ),
      ),
      if (_total > 0 && !widget.friends)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Text('${fa(_total)} کارآگاه امروز حلش کردن · فردا ساعت ۹ از نو', textAlign: TextAlign.center, style: Ts.caption.copyWith(color: K.textSoft)),
        ),
    ]);
  }
}
