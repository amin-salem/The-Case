import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:the_case/screens/dialogs.dart';
import 'package:the_case/screens/shop_screen.dart';
import 'package:the_case/services/api.dart';
import 'package:the_case/theme.dart';
import 'package:the_case/widgets/case_actions.dart';

import 'home_fixtures.dart';

const _prices = {
  'starter_pack': '۴۹٬۰۰۰ تومان', 'coins_small': '۳۹٬۰۰۰ تومان', 'coins_medium': '۹۹٬۰۰۰ تومان', 'coins_large': '۲۴۹٬۰۰۰ تومان',
  'detective_box': '۱۹٬۰۰۰ تومان', 'daily_offer': '۲۹٬۰۰۰ تومان', 'popular_bundle': '۵۹٬۰۰۰ تومان',
  'vip_monthly': '۱۴۹٬۰۰۰ تومان', 'vip_first_month': '۷۴٬۵۰۰ تومان',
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

Future<void> _seed() async {
  await seedHome();
  Api.i.config = {
    'prices': _prices,
    'economy': {'products': {'starter_pack': {'coins': 1000}, 'coins_small': {'coins': 400}, 'coins_medium': {'coins': 1300}, 'coins_large': {'coins': 3600}}},
  };
  Api.i.httpClient = MockClient((r) async {
    if (r.url.path == '/v1/shop/offers') return jsonResponse(_offers());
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

void main() {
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
      expect(find.text('۷۴٬۵۰۰ تومان'), findsOneWidget);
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

    testWidgets('stuck: the help button lights up with its full name (x$scale)', (t) async {
      _phone(t, const Size(360, 400));
      await t.pumpWidget(_app(Scaffold(body: CaseActions(glow: true, onHelp: () {}, onAccuse: () {}, tools: const [('magnifier', 2)])), scale));
      expect(find.text('کمک کارآگاه'), findsOneWidget);
      expect(find.text('متهم کن'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
