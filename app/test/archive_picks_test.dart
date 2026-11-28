import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:the_case/models/models.dart';
import 'package:the_case/screens/main_shell.dart';
import 'package:the_case/services/api.dart';
import 'package:the_case/services/archive_picks.dart';
import 'home_fixtures.dart';

CaseRow _row(String id, int n, {bool solved = false, bool failed = false, bool locked = true, int cost = 150, String cat = 'medical'}) =>
    CaseRow({'id': id, 'number': n, 'title': 'پرونده‌ی $id', 'category': cat, 'difficulty': 2, 'unlock_cost': cost,
      'locked': locked, 'solved': solved, 'failed': failed});

Map<String, dynamic> _body() => {
      'picks': [
        {'case_id': 'a1', 'reason': 'easy', 'solve_rate': 89, 'players': 40, 'unlock_cost': 150},
        {'case_id': 'a2', 'reason': 'popular', 'rating_avg': 4.6, 'rating_count': 25},
        {'case_id': 'a3', 'reason': 'taste', 'category': 'medical', 'category_solved': 3},
      ]
    };

void main() {
  group('parsing', () {
    test('keeps the three reasons and their real numbers', () {
      final p = ArchivePick.parseAll(_body());
      expect(p.map((e) => e.label), ['آسان', 'پرطرفدار', 'سلیقه‌ی تو']);
      expect(p[0].explanation, contains('۸۹٪ کارآگاه‌ها حلش کردن'));
      expect(p[1].explanation, contains('۴٫۶'));
      expect(p[1].explanation, contains('۲۵ امتیاز'));
      expect(p[2].explanation, contains('۳ پرونده‌ی «پزشکی»'));
    });

    test('a strange or empty answer gives no picks and never throws', () {
      for (final b in [null, 5, 'x', {}, {'picks': 'no'}, {'picks': []}, {'picks': [5, {'reason': 'easy'}, {'case_id': 'a', 'reason': 'weird'}]}]) {
        expect(ArchivePick.parseAll(b), isEmpty, reason: '$b');
      }
    });

    test('at most three, one per case; a reason without numbers does not invent any', () {
      final many = {'picks': [for (var i = 0; i < 5; i++) {'case_id': 'a${i % 4}', 'reason': 'easy'}]};
      final p = ArchivePick.parseAll(many);
      expect(p.length, 3);
      expect(p.map((e) => e.caseId).toSet().length, 3);
      expect(p.first.explanation, isNot(contains('٪')));
    });

    test('only unsolved, not lost, not tonight\'s cases in the list can be shown', () {
      final picks = ArchivePick.parseAll({'picks': [for (final id in ['a1', 'a2', 'a3', 'gone']) {'case_id': id, 'reason': 'easy'}]});
      final rows = [_row('a1', 1), _row('a2', 2, solved: true), _row('a3', 3, failed: true)];
      expect(showablePicks(picks, rows).map((e) => e.row.id), ['a1']);
    });
  });

  group('the archive tab and the weekend tab', () {
    late List<String> events;
    late bool picksFail;

    Future<void> setup(WidgetTester t, {Map<String, dynamic>? picks, bool fail = false}) async {
      await seedHome();
      events = [];
      picksFail = fail;
      Api.i.httpClient = MockClient((r) async {
        if (r.url.path == '/v1/cases') return jsonResponse(casesBody());
        if (r.url.path == '/v1/cases/picks') {
          if (picksFail) return jsonResponse({'detail': 'none'}, 404);
          return jsonResponse(picks ?? _body());
        }
        if (r.url.path == '/v1/events') {
          for (final e in (jsonDecode(r.body)['events'] as List)) {
            events.add('${e['name']}|${jsonEncode(e['props'])}');
          }
          return jsonResponse({'stored': 1});
        }
        if (r.url.path == '/v1/missions') return jsonResponse(missionsBody());
        return jsonResponse({});
      });
      MainShell.resetWeekendTabLog();
      await pumpApp(t);
    }

    Future<void> goTo(WidgetTester t, String label) async {
      await t.tap(find.text(label).last);
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    Finder inShelf(String id) => find.descendant(of: find.byKey(const ValueKey('shelf-start')), matching: find.byKey(ValueKey('shelf-card-$id')));

    testWidgets('the server\'s suggestion leads the «برای شروع» shelf, from the right', (t) async {
      await setup(t, picks: {'picks': [{'case_id': 'a3', 'reason': 'easy'}]});
      await goTo(t, 'بایگانی');
      expect(find.byKey(const ValueKey('shelf-start')), findsOneWidget);
      expect(t.getTopLeft(inShelf('a3')).dx, greaterThan(t.getTopLeft(inShelf('a1')).dx));
      expect(inShelf('a0'), findsNothing); // a solved case is never suggested
    });

    testWidgets('an old server (404) on the suggestions: the shelf still shows the unsolved cases', (t) async {
      await setup(t, fail: true);
      await goTo(t, 'بایگانی');
      expect(inShelf('a1'), findsOneWidget);
      expect(find.byKey(const ValueKey('archive-unfinished')), findsNothing);
    });

    testWidgets('opening the weekend page logs one event per launch, with no props', (t) async {
      await setup(t);
      MainShell.tab.value = MainShell.weekend;
      await t.pump(const Duration(milliseconds: 400));
      await goTo(t, 'میز کار');
      MainShell.tab.value = MainShell.weekend;
      await t.pump(const Duration(milliseconds: 400));
      expect(events.where((e) => e.startsWith('weekend_tab_open')).toList(), ['weekend_tab_open|{}']);
    });
  });
}
