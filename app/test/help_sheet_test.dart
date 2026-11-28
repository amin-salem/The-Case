import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_case/models/tools.dart';
import 'package:the_case/widgets/help_sheet.dart';

HelpOption _o(String id, int price, {bool plaque = false, bool free = false, int stock = 0, bool locked = false, bool done = false}) =>
    HelpOption(id: id, icon: Icons.search_rounded, title: 'T-$id', what: 'W-$id', price: price, plaque: plaque, free: free, stock: stock, locked: locked, done: done);

HelpOption _h(int i, int price) => HelpOption(
    id: 'hint${i + 1}', icon: Icons.lightbulb_rounded, title: 'H$i', what: 'W', price: price, plaque: i >= 1, hintIndex: i);

Future<void> _open(WidgetTester t, List<HelpOption> opts, void Function(HelpOption?) got, {String? pre, KitOffer? kit}) async {
  await t.pumpWidget(MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            key: const ValueKey('go'),
            onPressed: () async => got(await showHelpSheet(c, options: opts, hintsTaken: 1, coins: 100, preselect: pre, kit: kit)),
            child: const Text('go'),
          ),
        ),
      ),
    ),
  ));
  await t.tap(find.byKey(const ValueKey('go')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('sheet: only the next hint is drawn, a plaque cost says so, confirm returns the choice', (t) async {
    HelpOption? got;
    await _open(t, [_o('magnifier', 35), _h(0, 40), _h(1, 80), _h(2, 120)], (o) => got = o);
    expect(find.byKey(const ValueKey('help-opt-magnifier')), findsOneWidget);
    expect(find.byKey(const ValueKey('help-opt-hint2')), findsOneWidget);
    expect(find.byKey(const ValueKey('help-opt-hint1')), findsNothing);
    expect(find.byKey(const ValueKey('help-opt-hint3')), findsNothing);
    expect(find.text('−۱ پلاک'), findsOneWidget);
    expect(find.byKey(const ValueKey('help-confirm')), findsNothing);
    await t.tap(find.byKey(const ValueKey('help-opt-hint2')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('help-confirm')));
    await t.pumpAndSettle();
    expect(got?.id, 'hint2');
  });

  testWidgets('sheet: done rows cannot be chosen; preselect works', (t) async {
    HelpOption? got;
    await _open(t, [_o('magnifier', 35, done: true), _o('camera', 100)], (o) => got = o, pre: 'camera');
    await t.tap(find.byKey(const ValueKey('help-opt-magnifier')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('help-confirm')));
    await t.pumpAndSettle();
    expect(got?.id, 'camera');
  });

  testWidgets('sheet: the kit card shows its contents and returns the kit', (t) async {
    HelpOption? got;
    await _open(t, [_o('camera', 100)], (o) => got = o,
        kit: KitOffer({'enabled': true, 'price': 280, 'singles': 335, 'items': {'magnifier': 3, 'fingerprint': 2, 'camera': 1}}));
    expect(find.text('۶ ابزار با هم، ارزان‌تر'), findsOneWidget);
    expect(find.text('×۳'), findsOneWidget);
    expect(find.text('۲۸۰'), findsOneWidget);
    expect(find.text('۳۳۵'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('help-kit')));
    await t.pumpAndSettle();
    expect(got?.id, 'kit');
  });
}
