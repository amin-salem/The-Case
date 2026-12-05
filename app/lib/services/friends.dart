/// «دوستان» and «هدیه به دوست» as the server sends them. The phone only shows; every rule is on the server.
String _s(Object? v) => v is String ? v : '';
int _i(Object? v) => v is num ? v.toInt() : 0;

class FriendFace {
  FriendFace(Map<String, dynamic> j)
      : pid = _s(j['pid']),
        nickname = _s(j['nickname']),
        avatarId = _s(j['avatar_id']),
        avatarFrame = _s(j['avatar_frame']);
  final String pid, nickname, avatarId, avatarFrame;
}

class FriendsState {
  FriendsState(Map<String, dynamic> j)
      : code = _s(j['code']),
        requests = [for (final r in (j['requests'] as List? ?? const [])) FriendFace((r as Map).cast<String, dynamic>())];
  final String code;
  final List<FriendFace> requests;
}

class CompareRow {
  CompareRow(Map<String, dynamic> j)
      : face = FriendFace(j),
        stars = _i(j['stars']),
        seconds = _i(j['seconds']),
        me = j['me'] == true,
        behind = j['behind'] == true;
  final FriendFace face;
  final int stars, seconds;
  final bool me, behind;
}

class GiftQuote {
  GiftQuote(Map<String, dynamic> j)
      : caseId = j['case'] is Map ? _s((j['case'] as Map)['id']) : '',
        title = j['case'] is Map ? _s((j['case'] as Map)['title']) : '',
        price = _i(j['price']),
        code = j['code'] is String ? j['code'] as String : null,
        choices = [for (final c in (j['choices'] as List? ?? const [])) (_s((c as Map)['id']), _s(c['title']))];
  final String caseId, title;
  final int price;
  final String? code; // already paid and not used yet: send it again, free
  final List<(String, String)> choices;
}

/// The ready message (board 8); the code and the way to use it follow once the gift is paid.
String giftMessage(String title) => 'یه پرونده برات باز کردم: «$title». ببینیم تو زودتر حلش می‌کنی یا من.';

String giftShareText(String title, String code, String url) =>
    '${giftMessage(title)}\nکد هدیه: $code (توی «برترها»، دکمه‌ی دوستان، واردش کن)\n$url';
