import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../screens/case_screen.dart';
import '../services/api.dart';
import '../theme.dart';
import 'avatar_frame.dart';
import 'offline.dart';

/// «دوستان» (board 10): requests waiting for me, a friend's code, and my own code. A gift code («HD-…») goes in the same
/// field and opens its case. One tap closes.
Future<void> showFriendsSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF1E1F22),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => const FriendsSheet(),
    );

class FriendsSheet extends StatefulWidget {
  const FriendsSheet({super.key});

  @override
  State<FriendsSheet> createState() => _FriendsSheetState();
}

class _FriendsSheetState extends State<FriendsSheet> {
  final _code = TextEditingController();
  FriendsState? _state;
  bool _busy = false;
  String _note = ''; // the answer to the last action, shown under the field (a toast would hide behind the sheet)

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await Api.i.friendsState();
    if (mounted && s != null) setState(() => _state = s);
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_busy || !needOnline(context)) return;
    setState(() {
      _busy = true;
      _note = '';
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _note = Api.friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => _run(() async {
        final text = _code.text.trim();
        if (text.isEmpty) return;
        if (text.toUpperCase().startsWith('HD')) {
          final (caseId, _) = await Api.i.redeemGift(text);
          if (!mounted) return;
          final nav = Navigator.of(context);
          nav.pop();
          unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => CaseScreen(caseId: caseId))));
          return;
        }
        final (status, state) = await Api.i.askFriend(text);
        if (!mounted) return;
        _code.clear();
        setState(() {
          _state = state;
          _note = switch (status) {
            'accepted' => 'حالا دوستین',
            'already' => 'از قبل دوستین',
            _ => 'درخواست رفت',
          };
        });
      });

  Future<void> _answer(FriendFace f, bool yes) => _run(() async {
        final state = await Api.i.answerFriend(f.pid, yes);
        if (mounted) setState(() => _state = state);
      });

  @override
  Widget build(BuildContext context) {
    final s = _state;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const ValueKey('friends-sheet'),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0xFF34363B), borderRadius: BorderRadius.circular(3))),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Text('دوستان', style: tBody(20, w: FontWeight.w900))),
              IconButton(
                key: const ValueKey('friends-close'),
                tooltip: 'بستن',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                style: IconButton.styleFrom(backgroundColor: K.night3),
                icon: const Icon(Icons.close_rounded, size: 18, color: K.textSoft),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ]),
            for (final f in s?.requests ?? const <FriendFace>[]) ...[const SizedBox(height: 16), _request(f)],
            const SizedBox(height: 16),
            Text('کد کارآگاهی دوستت', style: tBody(12.5, color: K.textSoft)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('friend-code'),
                  controller: _code,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                  maxLength: 24,
                  onSubmitted: (_) => _send(),
                  style: tBody(15),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'KD-4821',
                    hintTextDirection: TextDirection.ltr,
                    filled: true,
                    fillColor: K.night,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _gold('درخواست', _send, const ValueKey('friend-send'), height: 50),
            ]),
            if (_note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(_note, key: const ValueKey('friend-note'), style: tBody(12.5, color: K.brass, w: FontWeight.w700)),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: K.night, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Text('کد تو', style: tBody(13, color: K.textSoft)),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      child: Text(s?.code ?? '…',
                          key: const ValueKey('my-friend-code'), textDirection: TextDirection.ltr, style: tBody(15, w: FontWeight.w900).copyWith(letterSpacing: 1)),
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('friend-share'),
                  style: TextButton.styleFrom(
                      minimumSize: const Size(44, 40), backgroundColor: K.night3, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: s == null
                      ? null
                      : () => SharePlus.instance.share(ShareParams(text: 'کد کارآگاهی من توی «پرونده»: ${s.code}\n${Api.i.shareUrl}')),
                  child: Text('فرستادن', style: tBody(13, w: FontWeight.w700)),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _gold(String label, VoidCallback onTap, Key key, {double height = 44}) => FilledButton(
        key: key,
        style: FilledButton.styleFrom(
            minimumSize: Size(44, height), backgroundColor: K.brass, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        onPressed: _busy ? null : onTap,
        child: Text(label, style: tBody(14, color: K.night, w: FontWeight.w900)),
      );

  Widget _request(FriendFace f) => Container(
        key: ValueKey('request-${f.pid}'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF5A4820))),
        child: Row(children: [
          AvatarWithFrame(avatar: f.avatarId, frame: f.avatarFrame, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: tBody(15, w: FontWeight.w900)),
              Text('می‌خواد دوستت بشه', style: tBody(12, color: K.textSoft)),
            ]),
          ),
          IconButton(
            key: ValueKey('reject-${f.pid}'),
            tooltip: 'رد',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            style: IconButton.styleFrom(backgroundColor: K.night3, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            icon: const Icon(Icons.close_rounded, size: 18, color: K.textSoft),
            onPressed: _busy ? null : () => _answer(f, false),
          ),
          const SizedBox(width: 8),
          _gold('قبول', () => _answer(f, true), ValueKey('accept-${f.pid}')),
        ]),
      );
}
