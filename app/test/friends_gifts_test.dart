import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:the_case/screens/leaderboard_screen.dart';
import 'package:the_case/screens/shop_screen.dart';
import 'package:the_case/services/api.dart';
import 'package:the_case/services/reminders.dart';
import 'package:the_case/theme.dart';
import 'package:the_case/widgets/compare_card.dart';
import 'package:the_case/widgets/friends_sheet.dart';
import 'package:the_case/widgets/gift_card.dart';

import 'home_fixtures.dart';

final _posts = <(String, Map<String, dynamic>)>[];
bool _paid = false;
int _fail = 0; // how many gift purchases answer 502

Map<String, dynamic> _friends({bool request = true}) => {
      'code': 'KD-7316',
      'friends': 0,
      'requests': [
        if (request) {'pid': 'm1', 'nickname': 'مهسا', 'avatar_id': '', 'avatar_frame': ''},
      ],
    };

Map<String, dynamic> _row(String pid, String name, int rank, {bool me = false}) =>
    {'pid': pid, 'rank': rank, 'nickname': name, 'avatar': 0, 'value': rank == 0 ? 0 : 400 + rank * 60, 'stars': rank == 0 ? 0 : 3, 'me': me};

Future<void> _seed({bool on = true}) async {
  await seedHome();
  _posts.clear();
  _paid = false;
  _fail = 0;
  Api.i.config = {
    'economy': {'friends': on, 'gifts': on}
  };
  addTearDown(() => Api.i.config = const {});
  Api.i.httpClient = MockClient((r) async {
    final path = r.url.path;
    if (r.method == 'POST') {
      _posts.add((path, r.body.isEmpty ? <String, dynamic>{} : (jsonDecode(r.body) as Map).cast<String, dynamic>()));
    }
    if (path == '/v1/friends') return jsonResponse(_friends());
    if (path == '/v1/friends/request') return jsonResponse({'status': 'sent', ..._friends()});
    if (path == '/v1/friends/m1/accept') return jsonResponse(_friends(request: false));
    if (path.startsWith('/v1/friends/compare/')) {
      return jsonResponse({
        'rows': [
          {'pid': 's', 'nickname': 'سارا', 'stars': 3, 'seconds': 475, 'me': false, 'behind': false},
          {'pid': 'p', 'nickname': 'آرش', 'stars': 2, 'seconds': 580, 'me': true, 'behind': false},
          {'pid': 'a', 'nickname': 'علی', 'stars': 3, 'seconds': 680, 'me': false, 'behind': true},
        ]
      });
    }
    if (path == '/v1/gifts/quote') {
      return jsonResponse({'case': {'id': 'c9', 'title': 'شیشه‌ی شکسته', 'scene': 'office'}, 'price': 150, 'code': _paid ? 'HD-ABCD2345' : null, 'choices': <Object>[]});
    }
    if (path == '/v1/gifts') {
      if (_fail > 0) {
        _fail--;
        return jsonResponse({'detail': 'x'}, 502);
      }
      _paid = true;
      return jsonResponse({'code': 'HD-ABCD2345', 'paid': true, 'coins': 350});
    }
    if (path == '/v1/leaderboard' && r.url.queryParameters['scope'] == 'friends') {
      return jsonResponse({'period': 'daily', 'title': 't', 'top': [_row('s', 'سارا', 1), _row('p', 'آرش', 2, me: true), _row('r', 'رضا', 0)], 'me': null});
    }
    return jsonResponse(path.startsWith('/v1/leaderboard') ? {'period': 'daily', 'title': 't', 'top': <Object>[], 'me': null} : <String, dynamic>{});
  });
}

Widget _app(Widget home, [double scale = 1]) => MaterialApp(
      theme: buildTheme(),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(textDirection: TextDirection.rtl, child: child!)),
      home: home,
    );

Future<void> _frames(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void _phone(WidgetTester t, [Size size = const Size(360, 780)]) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(() async {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
    await t.pumpWidget(const SizedBox());
  });
}

void main() {
  for (final scale in [1.0, 1.6]) {
    testWidgets('friends board: the filter shows plain rows; who has no result is «—»; the first filter sits on the right (x$scale)', (t) async {
      _phone(t);
      await _seed();
      await t.pumpWidget(_app(const LeaderboardScreen(), scale));
      await _frames(t);
      expect(find.byKey(const ValueKey('lb-request-dot')), findsOneWidget);
      expect(t.getCenter(find.byKey(const ValueKey('lb-everyone'))).dx, greaterThan(t.getCenter(find.byKey(const ValueKey('lb-friends'))).dx));
      await t.tap(find.byKey(const ValueKey('lb-friends')));
      await _frames(t);
      expect(find.byKey(const ValueKey('friend-row-s')), findsOneWidget);
      expect(find.text('تو'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('friends sheet: answer a request, send a code, close in one tap (x$scale)', (t) async {
      _phone(t);
      await _seed();
      await t.pumpWidget(_app(Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => showFriendsSheet(c), child: const Text('go')))), scale));
      await t.tap(find.text('go'));
      await _frames(t);
      expect(find.text('می‌خواد دوستت بشه'), findsOneWidget);
      expect(find.text('KD-7316'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('accept-m1')));
      await _frames(t);
      expect(find.byKey(const ValueKey('request-m1')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('friend-code')), 'KD-4821');
      await t.tap(find.byKey(const ValueKey('friend-send')));
      await _frames(t);
      expect(_posts.last.$1, '/v1/friends/request');
      expect(_posts.last.$2['code'], 'KD-4821');
      expect(find.text('درخواست رفت'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.byKey(const ValueKey('friends-close')));
      await _frames(t);
      expect(find.byKey(const ValueKey('friends-sheet')), findsNothing);
    });

    testWidgets('compare: friends\' times and the invite button (x$scale)', (t) async {
      _phone(t);
      await _seed();
      await t.pumpWidget(_app(const Scaffold(body: SingleChildScrollView(child: CompareCard(caseId: 'c9'))), scale));
      await _frames(t);
      expect(find.byKey(const ValueKey('compare-card')), findsOneWidget);
      expect(find.text('سارا'), findsOneWidget);
      expect(find.text('تو'), findsOneWidget);
      expect(find.text('دعوت یه دوست به رقابت'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('gift: the board texts; a lost answer repeats the same request id; once paid it is only sent again (x$scale)', (t) async {
      _phone(t, const Size(360, 900));
      await _seed();
      _fail = 1;
      await t.pumpWidget(_app(const Scaffold(body: SingleChildScrollView(child: GiftCard(caseId: 'c9'))), scale));
      await _frames(t);
      expect(find.text('این پرونده رو هدیه بده'), findsOneWidget);
      expect(find.text('دوستت بدون سکه بازش می‌کنه'), findsOneWidget);
      expect(find.text('هدیه · ۱۵۰'), findsOneWidget);
      expect(find.text(giftMessage('شیشه‌ی شکسته')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('gift-buy')));
      await _frames(t);
      Api.i.online = true; // the 502 marked the server away
      await t.tap(find.byKey(const ValueKey('gift-buy')));
      await _frames(t);
      final buys = [for (final p in _posts) if (p.$1 == '/v1/gifts') p.$2];
      expect(buys, hasLength(2));
      expect(buys[0]['request_id'], buys[1]['request_id']);
      expect(buys[0]['expected_price'], 150);
      expect(find.text('فرستادن'), findsOneWidget);
      expect(find.text('کد هدیه: HD-ABCD2345'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('shop: «هدیه به دوست» opens the gift card; switched off (or an old server) shows nothing of it', (t) async {
    _phone(t, const Size(360, 4000));
    await _seed();
    await t.pumpWidget(_app(const ShopScreen()));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('shop-gift')));
    await _frames(t);
    expect(find.byKey(const ValueKey('gift-card')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _seed(on: false);
    await t.pumpWidget(_app(const ShopScreen()));
    await _frames(t);
    expect(find.byKey(const ValueKey('shop-gift')), findsNothing);
    await t.pumpWidget(_app(const LeaderboardScreen()));
    await _frames(t);
    expect(find.byKey(const ValueKey('lb-friends')), findsNothing);
    expect(find.byKey(const ValueKey('lb-add-friend')), findsNothing);
  });

  test('teaser: one an hour before each coming case; the streak warning keeps tonight to itself', () {
    final next = DateTime(2026, 12, 5, 21);
    final plan = [
      for (var d = 0; d < 3; d++)
        {'kind': 'nightly', 'at': next.add(Duration(days: d)).millisecondsSinceEpoch ~/ 1000, 'teaser': 'سرنخ $d'},
      {'kind': 'weekend', 'at': next.millisecondsSinceEpoch ~/ 1000, 'teaser': 'نه'},
    ];
    final calm = Reminders.teaserSlots(nextCaseAt: next, tonightSolved: true, streak: 4, plan: plan);
    expect([for (final s in calm) s.$3], ['سرنخ 0', 'سرنخ 1', 'سرنخ 2']);
    expect(calm.first.$2, DateTime(2026, 12, 5, 20));
    expect({for (final s in calm) s.$1}, hasLength(3));
    final risk = Reminders.teaserSlots(nextCaseAt: next, tonightSolved: false, streak: 4, plan: plan);
    expect([for (final s in risk) s.$3], ['سرنخ 1', 'سرنخ 2']);
    expect(Reminders.teaserSlots(nextCaseAt: next, tonightSolved: true, streak: 0, plan: const []), isEmpty);
  });
}
