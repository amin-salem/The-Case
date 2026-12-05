import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:the_case/screens/dialogs.dart';
import 'package:the_case/screens/leaderboard_screen.dart';
import 'package:the_case/widgets/friends_sheet.dart';
import 'package:the_case/widgets/gift_card.dart';
import 'package:the_case/screens/result_screen.dart';
import 'package:the_case/models/models.dart';
import 'package:the_case/widgets/vip_sheet.dart';
import 'package:the_case/screens/pass_screen.dart';
import 'package:the_case/screens/shop_screen.dart';
import 'package:the_case/services/api.dart';
import 'package:the_case/theme.dart';
import 'package:the_case/widgets/case_actions.dart';

import 'home_fixtures.dart';

const _prices = {
  'starter_pack': '۴۹٬۰۰۰ تومان', 'coins_small': '۳۹٬۰۰۰ تومان', 'coins_medium': '۹۹٬۰۰۰ تومان', 'coins_large': '۲۴۹٬۰۰۰ تومان',
  'detective_box': '۱۹٬۰۰۰ تومان', 'daily_offer': '۲۹٬۰۰۰ تومان', 'popular_bundle': '۵۹٬۰۰۰ تومان',
  'vip_monthly': '۱۴۹٬۰۰۰ تومان', 'vip_first_month': '۷۴٬۵۰۰ تومان', 'season_pass': '۷۹٬۰۰۰ تومان',
};

Map<String, dynamic> _offers() {
  final end = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
  Map<String, dynamic> c(String id, String title) => {'id': id, 'title': title, 'cost': 130, 'solve_pct': 90};
  return {
    'enabled': true,
    'daily': {'available': true, 'cases': [c('a', 'قطار تبریز'), c('b', 'شب بارانی نوشهر')], 'ends_at': end},
    'popular': {'available': true, 'cases': [for (var i = 0; i < 4; i++) c('p$i', 'پرونده‌ی محبوب $i')], 'coins_value': 520},
    'box': {'available': true},
    'x2': {'coins_small': true, 'coins_medium': true, 'coins_large': false},
    'vip_first': true,
    'vip': {'active': false, 'full': false, 'picks_left': 0},
    'starter_owned': false,
    'starter': {'available': true, 'ends_at': end},
  };
}

Map<String, dynamic> _pass() => {
      'enabled': true, 'open': true, 'premium': false, 'title': 'فصل آذر', 'name': 'شهر بی‌خواب', 'days_left': 18, 'level': 3,
      'in_level': 60, 'step': 100, 'level_cost': 60, 'paid_value': 4180,
      'levels': [
        for (var n = 1; n <= 10; n++)
          {
            'n': n,
            'free': {'kind': 'tools', 'tool': 'magnifier', 'n': 1, 'value': 0},
            'paid': n == 10 ? {'kind': 'look', 'id': 'frame_moon', 'value': 1600} : {'kind': 'case', 'value': 150},
            'free_claimed': n == 1,
            'paid_claimed': false,
          },
      ],
    };

Map<String, dynamic>? _social(String path, String? scope) {
  Map<String, dynamic> row(String pid, String name, int rank, int stars, int secs, {bool me = false}) =>
      {'pid': pid, 'rank': rank, 'nickname': name, 'avatar': 0, 'value': secs, 'stars': stars, 'me': me};
  if (path == '/v1/friends') {
    return {'code': 'KD-7316', 'friends': 3, 'requests': [{'pid': 'm', 'nickname': 'مهسا', 'avatar_id': '', 'avatar_frame': ''}]};
  }
  if (path.startsWith('/v1/friends/compare/')) {
    return {'rows': [
      {'pid': 's', 'nickname': 'سارا', 'stars': 3, 'seconds': 475, 'me': false, 'behind': false},
      {'pid': 'p', 'nickname': 'آرش', 'stars': 2, 'seconds': 580, 'me': true, 'behind': false},
      {'pid': 'a', 'nickname': 'علی', 'stars': 3, 'seconds': 680, 'me': false, 'behind': true},
    ]};
  }
  if (path == '/v1/gifts/quote') {
    return {'case': {'id': 'c9', 'title': 'شیشه‌ی شکسته به سمت باغ', 'scene': 'office'}, 'price': 150, 'code': null, 'choices': <Object>[]};
  }
  if (path == '/v1/leaderboard' && scope == 'friends') {
    return {'period': 'daily', 'title': 'پرونده‌ی امروز', 'top': [row('s', 'سارا', 1, 3, 475), row('p', 'آرش', 2, 2, 580, me: true), row('a', 'علی', 3, 3, 680), row('r', 'رضا', 0, 0, 0)], 'me': null};
  }
  return null;
}

Future<void> _seed({bool social = false}) async {
  await seedHome();
  Api.i.config = {
    'prices': _prices,
    'economy': {'products': {'starter_pack': {'coins': 1000}, 'coins_small': {'coins': 400}, 'coins_medium': {'coins': 1300}, 'coins_large': {'coins': 3600}}, if (social) 'friends': true, if (social) 'gifts': true},
  };
  Api.i.httpClient = MockClient((r) async {
    if (r.url.path == '/v1/shop/offers') return jsonResponse(_offers());
    if (r.url.path == '/v1/pass') return jsonResponse(_pass());
    if (social) {
      final s = _social(r.url.path, r.url.queryParameters['scope']);
      if (s != null) return jsonResponse(s);
    }
    return jsonResponse(r.url.path == '/v1/cases' ? casesBody() : r.url.path == '/v1/missions' ? missionsBody() : <String, dynamic>{});
  });
  addTearDown(() => Api.i.config = const {});
}

Widget _app(Widget home, double scale) => MaterialApp(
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

void _phone(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(() async {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
    await t.pumpWidget(const SizedBox());
  });
}

/// PNG previews to compare with the boards (only with --dart-define=REVENUE_PREVIEWS=true; CI uploads them).
const _previews = bool.fromEnvironment('REVENUE_PREVIEWS');
final _boundary = GlobalKey();

Future<void> _fonts() async {
  final loader = FontLoader('Vazirmatn');
  for (final w in ['Regular', 'Bold', 'Black']) {
    loader.addFont(rootBundle.load('assets/fonts/Vazirmatn-$w.ttf'));
  }
  await loader.load();
  var dir = File(Platform.resolvedExecutable).parent;
  final roots = <String>[if (Platform.environment['FLUTTER_ROOT'] case final String r) r];
  for (var i = 0; i < 8; i++) {
    roots.add(dir.path);
    dir = dir.parent;
  }
  final icons = FontLoader('MaterialIcons');
  icons.addFont(File(roots.map((r) => '$r/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').firstWhere((f) => File(f).existsSync()))
      .readAsBytes()
      .then((b) => b.buffer.asByteData(b.offsetInBytes, b.lengthInBytes)));
  await icons.load();
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200))); // pictures decode
  await t.pump(const Duration(milliseconds: 100));
  await t.runAsync(() async {
    final render = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('test_previews').create(recursive: true);
    await File('test_previews/rev_$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void _previewTests() {
  final screens = <(String, Size, Widget Function())>[
    ('shop', const Size(390, 1700), () => const ShopScreen()),
    ('pass', const Size(390, 1250), () => const PassScreen()),
    ('vip', const Size(390, 844), () => Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => showVipSheet(c), child: const Text('go'))))),
    ('low', const Size(390, 844), () => Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => showNeedCoins(c, 565, what: 'اثر انگشت', tools: true), child: const Text('go'))))),
    ('failed', const Size(390, 844), () => ResultScreen(
        caseData: CaseData({'id': 'a1', 'title': 'پرونده', 'scene': 'office', 'suspects': <Object>[], 'evidence': <Object>[]}),
        result: AccuseResult({'result': 'failed'}))),
    ('stuck', const Size(390, 200), () => Scaffold(body: Align(alignment: Alignment.bottomCenter, child: Padding(
        padding: const EdgeInsets.all(16), child: CaseActions(glow: true, onHelp: () {}, onAccuse: () {}, tools: const [('magnifier', 2), ('fingerprint', 1)]))))),
    ('friends', const Size(390, 844), () => Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen(initialFriends: true))), child: const Text('go'))))),
    ('addfriend', const Size(390, 844), () => Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => showFriendsSheet(c), child: const Text('go'))))),
    ('compare', const Size(390, 1500), () => ResultScreen(
        caseData: CaseData({'id': 'c9', 'title': 'شیشه‌ی شکسته به سمت باغ', 'scene': 'office', 'suspects': <Object>[], 'evidence': <Object>[]}),
        result: AccuseResult({'result': 'solved', 'stars': 2, 'reward': 40, 'seconds': 580}))),
    ('gift', const Size(390, 600), () => const GiftScreen()),
  ];
  for (final (name, size, build) in screens) {
    testWidgets('preview $name', (t) async {
      _phone(t, size);
      await _seed(social: true);
      await t.pumpWidget(RepaintBoundary(key: _boundary, child: _app(build(), 1)));
      await _frames(t);
      if (find.text('go').evaluate().isNotEmpty) {
        await t.tap(find.text('go'));
        await _frames(t);
      }
      await t.pump(const Duration(seconds: 6));
      await _shot(t, name);
    });
  }
  testWidgets('preview home', (t) async {
    await _seed();
    await pumpApp(t, size: const Size(390, 844), boundary: _boundary);
    await _shot(t, 'home');
  });
}

void main() {
  if (_previews) {
    setUpAll(_fonts);
    _previewTests();
    return;
  }
  for (final scale in [1.0, 1.6]) {
    testWidgets('shop: the offers of the server with real prices, double packs, no promise about ads in the starter (x$scale)', (t) async {
      _phone(t, const Size(360, 4000));
      await _seed();
      await t.pumpWidget(_app(const ShopScreen(), scale));
      await _frames(t);
      for (final k in ['shop-daily', 'shop-starter', 'shop-box', 'shop-popular', 'shop-vip', 'pack-coins_small']) {
        expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
      }
      expect(find.text('قطار تبریز · شب بارانی نوشهر'), findsOneWidget);
      expect(find.text('×۲ اولین بار'), findsNWidgets(2));
      expect(find.text('۸۰۰'), findsOneWidget);
      expect(find.text('۵۲۰ سکه جدا'), findsOneWidget);
      expect(find.text('ماه اول نصف قیمت'), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const ValueKey('shop-pass')), 200, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const ValueKey('shop-pass')), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const ValueKey('shop-vip')), 200, scrollable: find.byType(Scrollable).first);
      await t.tap(find.byKey(const ValueKey('shop-vip')));
      await _frames(t);
      expect(find.text('ماه اول ۷۴٬۵۰۰ تومان'), findsOneWidget);
      expect(find.text('ردیف ویژه‌ی دفتر کارآگاه'), findsOneWidget);
      expect(find.text('تمدید خودکار نیست'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('vip-x')));
      await _frames(t);
      expect(find.byKey(const ValueKey('vip-sheet')), findsNothing);
      expect(find.textContaining('+ بدون تبلیغ'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('short of a tool: the box and the smallest covering pack; one tap closes (x$scale)', (t) async {
      _phone(t, const Size(360, 780));
      await _seed();
      await t.pumpWidget(_app(
          Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => showNeedCoins(c, 565, what: 'اثر انگشت', tools: true), child: const Text('go')))),
          scale));
      await t.tap(find.text('go'));
      await _frames(t);
      expect(find.text('سکه کمه'), findsOneWidget);
      expect(find.text('۵۰۰ داری · اثر انگشت ۵۶۵'), findsOneWidget);
      expect(find.byKey(const ValueKey('need-box')), findsOneWidget);
      expect(find.byKey(const ValueKey('need-pack-coins_small')), findsOneWidget);
      expect(find.text('۸۰۰ سکه'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.byKey(const ValueKey('need-x')));
      await _frames(t);
      expect(find.byKey(const ValueKey('need-coins')), findsNothing);
    });

    testWidgets('home: the starter card with its countdown; the ✕ closes it for good (x$scale)', (t) async {
      await _seed();
      await pumpApp(t, scale: scale, size: const Size(360, 2000));
      expect(find.byKey(const ValueKey('home-starter')), findsOneWidget);
      expect(find.text('۴۹٬۰۰۰ ت'), findsOneWidget);
      expect(find.textContaining('بسته‌ی شروع · '), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('home-starter-x')));
      await _frames(t);
      expect(find.byKey(const ValueKey('home-starter')), findsNothing);
    });

    testWidgets('season pass: two columns, the level being worked on, the price of the paid one (x$scale)', (t) async {
      _phone(t, const Size(360, 5000));
      await _seed();
      await t.pumpWidget(_app(const PassScreen(), scale));
      await _frames(t);
      expect(find.text('شهر بی‌خواب'), findsOneWidget);
      expect(find.text('۱۸ روز مانده'), findsOneWidget);
      expect(find.text('۶۰ / ۱۰۰'), findsOneWidget);
      expect(find.text('باز کردن ستون ویژه · ۷۹٬۰۰۰ تومان'), findsOneWidget);
      expect(find.text('عقب افتادی؟ هر مرحله با ۶۰ سکه'), findsOneWidget);
      // the free column is on the right
      expect(t.getCenter(find.byKey(const ValueKey('pass-free-1'))).dx, greaterThan(t.getCenter(find.byKey(const ValueKey('pass-paid-1'))).dx));
      expect(t.takeException(), isNull);
    });

    testWidgets('home: the missions card carries the season line (x$scale)', (t) async {
      await _seed();
      await pumpApp(t, scale: scale, size: const Size(360, 2200));
      expect(find.byKey(const ValueKey('home-pass')), findsOneWidget);
      expect(find.text('مرحله‌ی ۴'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('stuck: the help button lights up with its full name (x$scale)', (t) async {
      _phone(t, const Size(360, 400));
      await t.pumpWidget(_app(Scaffold(body: CaseActions(glow: true, onHelp: () {}, onAccuse: () {}, tools: const [('magnifier', 2)])), scale));
      expect(find.text('کمک کارآگاه'), findsOneWidget);
      expect(find.text('متهم کن'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
