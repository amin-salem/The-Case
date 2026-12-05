import 'dart:async';

import 'package:flutter/material.dart';

import '../screens/leaderboard_screen.dart';
import '../services/api.dart';
import '../services/board_text.dart';
import '../theme.dart';
import 'avatar_frame.dart';
import 'mini_plaques.dart';

/// After a solve (board 11): my time among my friends' and «دعوت یه دوست به رقابت» (the friends board).
class CompareCard extends StatefulWidget {
  const CompareCard({super.key, required this.caseId});
  final String caseId;

  @override
  State<CompareCard> createState() => _CompareCardState();
}

class _CompareCardState extends State<CompareCard> {
  List<CompareRow>? _rows;

  @override
  void initState() {
    super.initState();
    if (Api.i.friendsOn) unawaited(_load());
  }

  Future<void> _load() async {
    final r = await Api.i.compareFriends(widget.caseId);
    if (mounted && r != null) setState(() => _rows = r);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    if (rows == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (rows.isNotEmpty) ...[
          Container(
            key: const ValueKey('compare-card'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(18)),
            child: Column(children: [
              for (var i = 0; i < rows.length; i++) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 8), child: _row(rows[i])),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          key: const ValueKey('compare-invite'),
          style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56), backgroundColor: K.brass, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen(initialFriends: true))),
          child: Text('دعوت یه دوست به رقابت', style: tBody(16, color: K.night, w: FontWeight.w900)),
        ),
      ]),
    );
  }

  Widget _row(CompareRow r) {
    final ahead = !r.me && !r.behind;
    return Opacity(
      opacity: r.behind ? 0.55 : 1,
      child: Row(key: ValueKey('compare-${r.face.pid}'), children: [
        AvatarWithFrame(avatar: r.face.avatarId, frame: r.face.avatarFrame, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Text(r.me ? 'تو' : r.face.nickname,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: tBody(14, w: r.behind ? FontWeight.w700 : FontWeight.w900)),
        ),
        MiniPlaques(r.stars),
        const SizedBox(width: 10),
        SizedBox(
          width: 52,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(boardTime(r.seconds), maxLines: 1, style: tBody(14, color: ahead ? K.brass : K.text, w: r.behind ? FontWeight.w500 : FontWeight.w900)),
          ),
        ),
      ]),
    );
  }
}
