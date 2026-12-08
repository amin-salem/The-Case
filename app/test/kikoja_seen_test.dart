import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_case/data/guide_topics.dart';
import 'package:the_case/data/whats_new.dart';
import 'package:the_case/screens/home_screen.dart';
import 'package:the_case/screens/kikoja_streak_screen.dart';
import 'package:the_case/screens/leaderboard_screen.dart';
import 'package:the_case/screens/welcome_screen.dart';
import 'package:the_case/services/api.dart';
import 'package:the_case/services/whats_new.dart';
import 'package:the_case/theme.dart';
import 'package:the_case/widgets/guide_tour.dart';

import 'home_fixtures.dart';

Map<String, dynamic> _level(String l, {bool open = true, bool solved = false}) =>
    {'level': l, 'id': 'x', 'title': 'شمعدان', 'open': open, 'solved': solved, 'failed': false, 'price': open ? 0 : 30, 'n': 4, 'T': 4};

Map<String, dynamic> _today({bool oldServer = false}) => {
      'visible': true, 'coins': 500, 'next_at': DateTime.now().add(const Duration(hours: 5)).toIso8601String(),
      'levels': [_level('easy', solved: true), _level('medium', open: false), _level('hard', open: false)],
      if (!oldServer) ...{'streak': 4, 'solvers': 18, 'friends_rank': 3},
    };

Map<String, dynamic> _row(String pid, int rank, int stars, int secs, {bool me = false}) =>
    {'pid': pid, 'nickname': 'نام $pid', 'avatar_id': '', 'avatar_frame': '', 'rank': rank, 'stars': stars, 'secs': secs, 'me': me};

final _asked = <Uri>[];

/// The home fixtures plus a server that shows «کی کجا؟» and friends.
Future<void> _seed({bool oldServer = false, int casesSolved = 5}) async {
  await seedHome(casesSolved: casesSolved);
  _asked.clear();
  Api.i.kikojaOn = false;
  Api.i.config = {
    'economy': {'friends': true}
  };
  addTearDown(() {
    Api.i.config = const {};
    Api.i.kikojaOn = false;
  });
  Api.i.httpClient = MockClient((r) async {
    _asked.add(r.url);
    final q = r.url.queryParameters;
    return switch (r.url.path) {
      '/v1/kikoja' => jsonResponse(_today(oldServer: oldServer)),
      '/v1/friends' => jsonResponse({'code': 'KD-1', 'friends': 1, 'requests': <Object>[]}),
      '/v1/kikoja/board' => jsonResponse(q['level'] == 'hard'
          ? {'rows': <Object>[], 'me': null, 'total': 0, 'next_offset': null}
          : {
              'rows': [if (q['scope'] == 'all') _row('a', 1, 3, 58), _row('p', q['scope'] == 'all' ? 2 : 1, 3, 102, me: true)],
              'me': _row('p', 2, 3, 102, me: true), 'total': 22, 'next_offset': null,
            }),
      '/v1/kikoja/streak' => jsonResponse({
          'streak': 5, 'solved': 23,
          'week': [for (final n in 'شیدسچپج'.split('')) {'name': n, 'done': n == 'ش' || n == 'ی', 'today': n == 'د'}],
          'badges': [
            for (final b in ['هفت روز پشت‌سرهم', 'اولین معمای سخت', 'ده بار سه پلاک', 'زیر یک دقیقه']) {'id': b, 'title': b, 'got': b == 'زیر یک دقیقه'}
          ],
        }),
      '/v1/cases' => jsonResponse(casesBody()),
      '/v1/missions' => jsonResponse(missionsBody()),
      _ => jsonResponse({}),
    };
  });
}

Widget _app(Widget home) => MaterialApp(
    theme: buildTheme(), builder: (_, c) => Directionality(textDirection: TextDirection.rtl, child: c!), home: home);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  tearDown(() async {
    SharedPreferences.setMockInitialValues({'player': 'p'});
    await WhatsNew.i.init(newFeatures: const []);
  });

  group('home card', () {
    testWidgets('the flame, one line of numbers, and the streak page behind the flame', (t) async {
      await _seed();
      await pumpApp(t, size: const Size(390, 2000));
      expect(find.text('۱۸ کارآگاه امروز حلش کردن · سوم بین دوستان'), findsOneWidget);
      expect(t.getSize(find.byKey(const ValueKey('kikoja-streak'))).shortestSide, greaterThanOrEqualTo(44));
      await t.tap(find.byKey(const ValueKey('kikoja-streak')));
      await _settle(t);
      expect(find.byType(KikojaStreakScreen), findsOneWidget);
    });

    testWidgets('an older server: the card is what it was', (t) async {
      await _seed(oldServer: true);
      await pumpApp(t, size: const Size(390, 2000));
      expect(find.byKey(const ValueKey('kikoja-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('kikoja-streak')), findsNothing);
      expect(find.byKey(const ValueKey('kikoja-seen-by')), findsNothing);
      expect(Api.i.kikojaOn, isFalse);
    });

    for (final scale in [1.0, 1.3]) {
      testWidgets('360 wide at font $scale: nothing overflows', (t) async {
        await _seed();
        await pumpApp(t, scale: scale, size: const Size(360, 2000));
        expect(t.takeException(), isNull);
      });
    }
  });

  testWidgets('streak page: the number, the days done and the badges', (t) async {
    await _seed();
    await t.pumpWidget(_app(const KikojaStreakScreen()));
    await _settle(t);
    expect(t.widget<Text>(find.byKey(const ValueKey('kk-streak'))).data, '۵');
    expect(find.byKey(const ValueKey('kk-day-ش')), findsOneWidget);
    expect(find.byKey(const ValueKey('kk-day-س')), findsNothing);
    // the first day of the week is on the right
    expect(t.getCenter(find.text('ش')).dx, greaterThan(t.getCenter(find.text('ج')).dx));
    expect(find.text('زیر یک دقیقه'), findsOneWidget);
    expect(find.text('۲۳'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('leaderboard tab', () {
    testWidgets('plaques and time per level, and the friends filter', (t) async {
      await _seed();
      Api.i.kikojaOn = true;
      await t.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(const LeaderboardScreen()));
      await _settle(t);
      await t.tap(find.text('کی کجا؟'));
      await _settle(t);
      expect(find.text('۰:۵۸'), findsOneWidget);
      expect(find.text('تو'), findsOneWidget);
      expect(find.text('۲۲ کارآگاه امروز حلش کردن · فردا ساعت ۹ از نو'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('kk-friends')));
      await _settle(t);
      expect(find.text('۰:۵۸'), findsNothing);
      expect(_asked.last.queryParameters['scope'], 'friends');
      await t.tap(find.byKey(const ValueKey('kk-level-hard')));
      await _settle(t);
      expect(find.byKey(const ValueKey('kk-empty')), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('no tab when the game is hidden', (t) async {
      await _seed();
      await t.pumpWidget(_app(const LeaderboardScreen()));
      await _settle(t);
      expect(find.text('کی کجا؟'), findsNothing);
      expect(find.byKey(const ValueKey('lb-tab-3')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('guide', () {
    final total = kGuideTopics.expand((x) => x.steps).length;

    for (var leave = 0; leave <= total; leave++) {
      testWidgets(leave == total ? 'a new install: every step to the end, then never again' : 'a new install: «رد کردن» works at step ${leave + 1}', (t) async {
        await _seed(casesSolved: 0);
        await Api.i.setFlag('invite_asked'); // only the guide is tested here
        await pumpApp(t, size: const Size(390, 844));
        expect(find.byKey(const ValueKey('welcome')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('welcome-start')));
        await _settle(t);
        for (var i = 0; i < leave; i++) {
          expect(find.byKey(const ValueKey('guide-skip')), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('guide-next')));
          await _settle(t);
        }
        if (leave < total) {
          await t.tap(find.byKey(const ValueKey('guide-skip')));
          await _settle(t);
        }
        expect(find.byKey(const ValueKey('guide-tour')), findsNothing);
        expect(Api.i.flag('intro_done'), isTrue);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(shellApp()); // the next start
        await _settle(t);
        expect(find.byKey(const ValueKey('welcome')), findsNothing);
      });
    }

    testWidgets('the welcome page itself can be skipped', (t) async {
      await _seed(casesSolved: 0);
      await pumpApp(t);
      await t.tap(find.byKey(const ValueKey('welcome-skip')));
      await _settle(t);
      expect(find.byKey(const ValueKey('welcome')), findsNothing);
      expect(find.byKey(const ValueKey('guide-tour')), findsNothing);
    });

    testWidgets('the «کی کجا؟» tour: once, and never for who already knows the game', (t) async {
      await _seed();
      late BuildContext ctx;
      await t.pumpWidget(_app(Builder(builder: (c) {
        ctx = c;
        return const Scaffold();
      })));
      var done = maybeShowKikojaTour(ctx, 'easy');
      await _settle(t);
      expect(find.text('«کی کجا؟» هر صبح'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('guide-skip')));
      await _settle(t);
      await done;
      done = maybeShowKikojaTour(ctx, 'easy');
      await _settle(t);
      expect(find.byKey(const ValueKey('guide-tour')), findsNothing);
      await done;
      await Api.i.setFlag('tour_kikoja', false); // kikoja_guide_seen is set now: an old hand
      done = maybeShowKikojaTour(ctx, 'easy');
      await _settle(t);
      expect(find.byKey(const ValueKey('guide-tour')), findsNothing);
      await done;
    });

    testWidgets('the welcome page: a few group rows; a row left out is not played', (t) async {
      await _seed(casesSolved: 0);
      await Api.i.setFlag('invite_asked');
      await pumpApp(t, size: const Size(390, 844));
      await _settle(t);
      for (final g in GuideGroup.values) {
        expect(find.byKey(ValueKey('guide-group-${g.name}')), findsOneWidget, reason: g.name);
      }
      expect(find.byKey(const ValueKey('guide-topic-tonight')), findsNothing); // topics are grouped, not listed one by one
      await t.tap(find.byKey(const ValueKey('guide-group-cases'))); // leave out «حل یه پرونده»
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('welcome-start')));
      await _settle(t);
      expect(find.text(guideTopicsOf(GuideGroup.kikoja).first.steps.first.title), findsOneWidget);
      expect(find.text(kGuideTopics.first.steps.first.title), findsNothing);
      await t.tap(find.byKey(const ValueKey('guide-skip')));
      await _settle(t);
      expect(find.byKey(const ValueKey('guide-tour')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('every row left out: nothing to start', (t) async {
      await _seed(casesSolved: 0);
      await Api.i.setFlag('invite_asked');
      await pumpApp(t, size: const Size(390, 844));
      await _settle(t);
      for (final g in GuideGroup.values) {
        await t.tap(find.byKey(ValueKey('guide-group-${g.name}')));
        await _settle(t);
      }
      expect(t.widget<FilledButton>(find.byKey(const ValueKey('welcome-start'))).onPressed, isNull);
      await t.tap(find.byKey(const ValueKey('welcome-skip')));
      await _settle(t);
      expect(find.byKey(const ValueKey('welcome')), findsNothing);
    });

    testWidgets('Settings → «راهنما»: every topic, one tap plays just that one', (t) async {
      await _seed();
      await pumpApp(t, size: const Size(390, 2400)); // tall: the list builds every row
      await _settle(t);
      unawaited(openWelcome(t.element(find.byType(HomeScreen)), replay: true));
      await _settle(t);
      for (final x in kGuideTopics) {
        expect(find.byKey(ValueKey('guide-topic-${x.id}')), findsOneWidget, reason: x.id);
      }
      final coins = kGuideTopics.firstWhere((x) => x.id == 'coins');
      await t.scrollUntilVisible(find.byKey(const ValueKey('guide-topic-coins')), 200, scrollable: find.descendant(of: find.byKey(const ValueKey('welcome')), matching: find.byType(Scrollable)).first);
      await t.tap(find.byKey(const ValueKey('guide-topic-coins')));
      await _settle(t);
      await _settle(t);
      for (final s in coins.steps) {
        expect(find.text(s.title), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('guide-next')));
        await _settle(t);
      }
      expect(find.byKey(const ValueKey('guide-tour')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('a gated topic is hidden while its feature is off', (t) async {
      await seedHome(casesSolved: 0); // no «کی کجا؟», no friends
      Api.i.kikojaOn = false;
      t.view.physicalSize = const Size(390, 2400); // tall: the list builds every row
      t.view.devicePixelRatio = 1.0;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      await t.pumpWidget(_app(const WelcomeScreen(replay: true)));
      await _settle(t);
      for (final x in kGuideTopics) {
        expect(find.byKey(ValueKey('guide-topic-${x.id}')), x.needs == GuideNeeds.nothing ? findsOneWidget : findsNothing, reason: x.id);
      }
      await t.pumpWidget(_app(const WelcomeScreen()));
      await _settle(t);
      expect(find.byKey(const ValueKey('guide-group-kikoja')), findsNothing);
      expect(find.byKey(const ValueKey('guide-group-cases')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('every step points at something really on the home screen', (t) async {
      await _seed();
      await pumpApp(t, size: const Size(390, 844));
      await _settle(t);
      expect(Api.i.kikojaOn, isTrue);
      for (final x in kGuideTopics) {
        for (final s in x.steps) {
          final box = guideKeys[s.target]!.currentContext?.findRenderObject();
          expect(box is RenderBox && box.hasSize && box.size.width > 0 && box.size.height > 0, isTrue, reason: '${x.id}: ${s.target}');
        }
      }
    });

    test('every topic: 2 to 5 steps, at most two sentences a step, a group with a title', () {
      expect({for (final x in kGuideTopics) x.id}.length, kGuideTopics.length);
      for (final x in kGuideTopics) {
        expect(x.steps.length, inInclusiveRange(x.id == 'tonight' ? 1 : 2, 5), reason: x.id);
        expect(kGuideGroupTitles[x.group], isNotNull);
        for (final s in x.steps) {
          final sentences = s.body.replaceAll(RegExp(r'«[^»]*»'), '').split(RegExp(r'[.!؟?]')).where((p) => p.trim().isNotEmpty).length;
          expect(sentences, lessThanOrEqualTo(2), reason: s.body);
          expect(RegExp(r'[0-9]').hasMatch('${s.title}${s.body}'), isFalse, reason: 'Persian digits: ${s.title}');
        }
      }
      for (final t in kGuideGroupTitles.values) {
        expect(t.contains('نفر'), isFalse);
      }
    });

    test('texts: short, no «نفر»', () {
      for (final s in [...kGuideTopics.expand((x) => x.steps), ...kNewFeatures.map((f) => f.step)]) {
        expect('${s.title} ${s.body}'.contains('نفر'), isFalse);
        expect(s.body.length, lessThan(130), reason: s.title);
        expect(s.title.contains('نفر'), isFalse);
      }
    });
  });

  group('new features', () {
    testWidgets('after an update: one note each, once', (t) async {
      await _seed();
      await WhatsNew.i.init(list: const [], newFeatures: kNewFeatures);
      await pumpApp(t, size: const Size(390, 844));
      await _settle(t);
      expect(find.text('تازه'), findsOneWidget);
      expect(find.text(kNewFeatures[0].step.title), findsOneWidget);
      // the note stands beside the card it talks about, never on it
      final card = t.getRect(find.byKey(const ValueKey('kikoja-card')));
      final title = t.getRect(find.text(kNewFeatures[0].step.title)), button = t.getRect(find.byKey(const ValueKey('guide-next')));
      expect(title.top >= card.bottom || button.bottom <= card.top, isTrue, reason: '$card $title $button');
      expect(find.byKey(const ValueKey('guide-skip')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('guide-next')));
      await _settle(t);
      expect(find.text(kNewFeatures[1].step.title), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('guide-next')));
      await _settle(t);
      expect(find.byKey(const ValueKey('guide-tour')), findsNothing);
      await WhatsNew.i.init(list: const [], newFeatures: kNewFeatures); // the next start
      expect(WhatsNew.i.unseenFeatures, isEmpty);
    });

    test('a fresh install never sees them, not even at its second start', () async {
      SharedPreferences.setMockInitialValues({});
      await WhatsNew.i.init(list: const [], newFeatures: kNewFeatures);
      expect(WhatsNew.i.unseenFeatures, isEmpty);
      (await SharedPreferences.getInstance()).setString('player', 'p');
      await WhatsNew.i.init(list: const [], newFeatures: kNewFeatures);
      expect(WhatsNew.i.unseenFeatures, isEmpty);
    });
  });
}
