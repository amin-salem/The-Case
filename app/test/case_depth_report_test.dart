// Diagnosis (Amin, 3 Dec 2026): solves arrive with «مدرک ۰ · سؤال ۰» although the detective opened every card and asked
// every suspect. These tests walk the real case screen and check what CaseClock (the depth report) holds.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_case/models/models.dart';
import 'package:the_case/screens/case_screen.dart';
import 'package:the_case/services/api.dart';
import 'package:the_case/services/case_clock.dart';
import 'package:the_case/theme.dart';

http.Response response(Object body, [int status = 200]) => http.Response.bytes(utf8.encode(jsonEncode(body)), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

Map<String, dynamic> suspect(String id) => {
      'id': id, 'name': 'مظنون $id', 'role': 'نقش', 'intro': 'کسی که اینجاست', 'age': 30, 'avatar': <String, dynamic>{},
      'statement': 'حرف $id', 'appears_chapter': 0,
      'questions': [{'q': 'سؤال یک $id', 'a': 'جواب یک'}, {'q': 'سؤال دو $id', 'a': 'جواب دو'}],
    };

Map<String, dynamic> caseJson() => {
      'id': 'c900', 'number': 900, 'title': 'پرونده‌ی شبانه', 'location': 'جایی', 'scene': 'office', 'intro': 'مقدمه',
      'category': '', 'difficulty': 3,
      'suspects': [suspect('s1'), suspect('s2')],
      'evidence': [
        {'id': 'e1', 'type': 'document', 'title': 'مدرک e1', 'text': 'متن'},
        {'id': 'e2', 'type': 'cctv', 'title': 'مدرک e2', 'text': 'متن'},
      ],
    };

final List<String> calls = [];

void serve({int attempts = 1}) {
  calls.clear();
  Api.i.httpClient = MockClient((r) async {
    calls.add('${r.method} ${r.url.path} ${r.body}');
    if (r.method == 'GET' && r.url.path == '/v1/cases/c900') {
      return response({'case': caseJson(), 'progress': {'attempts': attempts, 'attempts_left': 3}, 'today': true});
    }
    if (r.url.path.endsWith('/tick')) return response({'active_seconds': 30});
    if (r.url.path.endsWith('/seen')) return response({'seen': 1, 'total': 2});
    return response({'detail': 'none'}, 404);
  });
}

Future<void> pump(WidgetTester t, [int times = 4]) async {
  for (int i = 0; i < times; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

Future<void> investigate(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('case-tab-1')));
  await pump(t);
  await t.tap(find.text('مدرک e1'));
  await pump(t);
  await t.tap(find.text('مدرک e2'));
  await pump(t);
  await t.tap(find.byKey(const ValueKey('case-tab-2')));
  await pump(t);
  await t.tap(find.text('مظنون s1').first);
  await pump(t, 6);
  await t.tap(find.text('سؤال یک s1'));
  await pump(t, 6);
  await t.tap(find.text('سؤال دو s1'));
  await pump(t, 6);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'player': 'p', 'secret': 's', 'token': 't',
      'token_exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 86400});
    await Api.i.init();
    Api.i.online = true;
    Api.i.profile = Profile({'player_id': 'p', 'coins': 500, 'cases_solved': 5});
  });

  Future<void> open(WidgetTester t, {int attempts = 1}) async {
    serve(attempts: attempts);
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: const CaseScreen(caseId: 'c900')));
    await pump(t);
  }

  void report(String label) {
    // ignore: avoid_print
    print('DEPTH[$label] on=${CaseClock.i.isOn('c900')} cards=${CaseClock.i.cards} asks=${CaseClock.i.asks}');
  }

  testWidgets('a case already started: cards and questions are counted', (t) async {
    await open(t);
    await investigate(t);
    report('started');
    expect(CaseClock.i.isOn('c900'), isTrue);
    expect(CaseClock.i.cards.toSet(), {'e1', 'e2'});
    expect(CaseClock.i.asks.toSet(), {'s1:0', 's1:1'});
  });

  testWidgets('a fresh case through the intro and the first guess: cards and questions are counted', (t) async {
    await open(t, attempts: 0);
    await t.tap(find.text('شروع تحقیقات'));
    await pump(t, 6);
    if (find.byKey(const ValueKey('guess-skip')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const ValueKey('guess-skip')));
      await pump(t, 6);
    }
    await investigate(t);
    report('fresh');
    expect(CaseClock.i.isOn('c900'), isTrue);
    expect(CaseClock.i.cards.toSet(), {'e1', 'e2'});
    expect(CaseClock.i.asks.toSet(), {'s1:0', 's1:1'});
  });

  testWidgets('the app goes to the background and comes back: the counts stay', (t) async {
    await open(t);
    await investigate(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await pump(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pump(t);
    report('resumed');
    expect(CaseClock.i.isOn('c900'), isTrue);
    expect(CaseClock.i.asks.toSet(), {'s1:0', 's1:1'});
  });

  testWidgets('what really goes to the server: the tick and the accusation carry the cards and the questions', (t) async {
    await open(t);
    await investigate(t);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1600))); // real time for the stopwatch
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused); // reports now
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await pump(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.runAsync(() async {
      try {
        await Api.i.accuse('c900', 's1', 'e1'); // the fake server answers 404: only the request body matters here
      } catch (_) {}
    });
    final ticks = calls.where((c) => c.contains('/tick')).toList();
    final acc = calls.where((c) => c.contains('/accuse')).toList();
    // ignore: avoid_print
    print('CALLS\n${calls.join('\n')}');
    expect(ticks, isNotEmpty);
    final tick = jsonDecode(ticks.last.split(' ').skip(2).join(' ')) as Map;
    expect((tick['cards'] as List).toSet(), {'e1', 'e2'});
    expect((tick['asks'] as List).toSet(), {'s1:0', 's1:1'});
    expect(acc, isNotEmpty);
    final a = jsonDecode(acc.last.split(' ').skip(2).join(' ')) as Map;
    expect((a['cards'] as List).toSet(), {'e1', 'e2'});
    expect((a['asks'] as List).toSet(), {'s1:0', 's1:1'});
  });
}
