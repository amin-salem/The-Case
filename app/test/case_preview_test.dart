import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_case/models/models.dart';
import 'package:the_case/services/api.dart';
import 'package:the_case/theme.dart';
import 'package:the_case/widgets/case_preview.dart';

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(utf8.encode(jsonEncode(body)), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

final _row = CaseRow({'id': 'c047', 'number': 47, 'title': 'شمع روی قفسه', 'location': 'کاشان', 'scene': 'office',
  'difficulty': 4, 'locked': true, 'unlock_cost': 180});

Future<void> _open(WidgetTester t, {required int coins, required void Function(bool) got, bool oldServer = false}) async {
  SharedPreferences.setMockInitialValues({'player': 'p', 'secret': 's', 'token': 't',
    'token_exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 86400});
  await Api.i.init();
  Api.i.online = true;
  Api.i.profile = Profile({'player_id': 'p', 'coins': coins});
  Api.i.httpClient = MockClient((r) async => !oldServer && r.url.path == '/v1/cases/c047/preview'
      ? _json({'id': 'c047', 'intro': 'سه‌شنبه شب آژیر دود به صدا درآمد.', 'faces': [{'gender': 'm'}, {'gender': 'f'}],
          'suspect_count': 5, 'evidence_count': 9, 'solve_rate': 60, 'typical_minutes': 17})
      : _json({'detail': 'none'}, 404));
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    builder: (context, c) => Directionality(textDirection: TextDirection.rtl, child: c!),
    home: Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () async => got(await showCasePreview(c, _row)), child: const Text('go')))),
  ));
  await t.tap(find.text('go'));
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  testWidgets('the sheet shows the opening, the numbers and the price; «باز کن» confirms', (t) async {
    bool? got;
    await _open(t, coins: 500, got: (v) => got = v);
    expect(find.text('شمع روی قفسه'), findsOneWidget);
    expect(find.textContaining('آژیر دود'), findsOneWidget);
    expect(find.text('۱۷′'), findsOneWidget);
    expect(find.text('۶۰٪'), findsOneWidget);
    expect(find.text('۵ مظنون · ۹ مدرک'), findsOneWidget);
    expect(find.text('۱۸۰'), findsOneWidget);
    expect(find.byKey(const ValueKey('preview-buy-coins')), findsNothing);
    await t.tap(find.byKey(const ValueKey('preview-open')));
    await t.pump(const Duration(milliseconds: 600));
    expect(got, isTrue);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('short of coins: «خرید سکه» with the shortfall; closing buys nothing', (t) async {
    bool? got;
    await _open(t, coins: 140, got: (v) => got = v);
    expect(find.byKey(const ValueKey('preview-open')), findsNothing);
    expect(find.byKey(const ValueKey('preview-buy-coins')), findsOneWidget);
    expect(find.text('۴۰ سکه کم داری · قیمت این پرونده ۱۸۰'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('preview-close')));
    await t.pump(const Duration(milliseconds: 600));
    expect(got, isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('an old server: the sheet still opens with what the list knows', (t) async {
    await _open(t, coins: 500, got: (_) {}, oldServer: true);
    expect(find.byKey(const ValueKey('preview-open')), findsOneWidget);
    expect(find.text('زمان معمول'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
