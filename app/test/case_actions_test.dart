import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_case/widgets/case_actions.dart';

Future<void> _pump(WidgetTester t, List<(String, int)> tools, {double width = 360}) => t.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: CaseActions(tools: tools, onHelp: () {}, onAccuse: () {})),
          ),
        ),
      ),
    ));

void main() {
  testWidgets('help button shows each tool mark with its count', (t) async {
    await _pump(t, const [('magnifier', 3), ('fingerprint', 2), ('camera', 1)]);
    for (final k in ['magnifier', 'fingerprint', 'camera']) {
      expect(find.byKey(ValueKey('help-tool-$k')), findsOneWidget);
    }
    expect(find.text('۳'), findsOneWidget);
    expect(find.text('۲'), findsOneWidget);
    expect(find.text('۱'), findsOneWidget);
  });

  testWidgets('two-digit counts stay on one line and the help button is wider than accuse', (t) async {
    await _pump(t, const [('magnifier', 12), ('fingerprint', 10), ('camera', 11)], width: 330);
    expect(tester(t), isNull);
    final row = t.getSize(find.byKey(const ValueKey('help-tools')));
    expect(row.height, lessThan(30), reason: 'one line, nothing wrapped under another');
    expect(find.text('۱۲'), findsOneWidget);
    final help = t.getSize(find.bySemanticsLabel('کمک کارآگاه'));
    final accuse = t.getSize(find.text('متهم کن').first);
    expect(help.width, greaterThan(accuse.width));
  });

  testWidgets('no tools in hand: a lamp and the word, no chips', (t) async {
    await _pump(t, const []);
    expect(find.byIcon(Icons.lightbulb_outline_rounded), findsOneWidget);
    expect(find.byKey(const ValueKey('help-tool-magnifier')), findsNothing);
  });
}

Object? tester(WidgetTester t) => t.takeException();
