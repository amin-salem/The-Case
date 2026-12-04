import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_case/models/avatars.dart';
import 'package:the_case/models/models.dart';
import 'package:the_case/widgets/avatar_frame.dart';

void main() {
  test('catalog parses owned, locked and shop items', () {
    final c = AvatarCatalog({
      'coins': 500,
      'avatar': 'ex_cat',
      'frame': 'frame_neon',
      'avatars': [
        {'id': 'det_01', 'title': 'a', 'how': 'free', 'owned': true},
        {'id': 'ex_rookie', 'title': 'b', 'how': 'goal', 'owned': false, 'goal': 'g', 'target': 10, 'progress': 4},
        {'id': 'ex_gold', 'title': 'c', 'how': 'shop', 'rarity': 'legendary', 'price': 2500, 'owned': false},
      ],
      'frames': [
        {'id': 'frame_brass', 'title': 'd', 'how': 'free', 'owned': true},
      ],
    });
    expect(c.avatar, 'ex_cat');
    expect(c.avatars[1].fraction, 0.4);
    expect(c.avatars[2].isShop && c.avatars[2].legendary, true);
    expect(c.frames.single.isFrame, true);
  });

  test('old profiles without avatar_id fall back to the numbered portrait', () {
    expect(detId(0), 'det_01');
    expect(detId(11), 'det_02');
  });

  testWidgets('every frame draws, still and animated', (tester) async {
    const frames = [
      'frame_brass', 'frame_bronze', 'frame_silver', 'frame_gold', 'frame_ember', 'frame_tape', 'frame_loupe',
      'frame_fingerprint', 'frame_blinds', 'frame_cuffs', 'frame_stamp', 'frame_neon', 'frame_royal',
      'frame_blaze', 'frame_inferno', 'frame_eternal', 'frame_album', 'frame_album_noir', 'frame_piano', 'frame_laurel', 'frame_persian', 'frame_siren',
      'frame_ice', 'frame_moon', 'frame_chain', 'frame_scroll', null,
    ];
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.rtl,
      child: Wrap(children: [
        for (final f in frames) AvatarWithFrame(avatar: 'ex_missing', frame: f, size: 80, animate: true),
      ]),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AvatarWithFrame), findsNWidgets(frames.length));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('monthly frame ids are read, bad ones are not', () {
    expect(monthFrameOf('frame_m140509'), (1405, 9));
    expect(monthFrameOf('frame_m140601'), (1406, 1));
    for (final bad in [null, '', 'frame_moon', 'frame_m140513', 'frame_m140500', 'frame_m14059', 'frame_m1405091']) {
      expect(monthFrameOf(bad), isNull, reason: '$bad');
    }
    expect(monthFrameAsset(9), 'assets/frames/frame_month_09.webp');
  });

  testWidgets('a monthly frame writes the Persian year on its plate, only when big enough', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.rtl,
      child: Column(children: [
        AvatarWithFrame(avatar: 'ex_missing', frame: 'frame_m140509', size: 120, key: ValueKey('big')),
        AvatarWithFrame(avatar: 'ex_missing', frame: 'frame_m140509', size: 56, key: ValueKey('small')),
        AvatarWithFrame(avatar: 'ex_missing', frame: 'frame_m140601', size: 100, key: ValueKey('next-year')),
      ]),
    ));
    await tester.pump();
    expect(find.descendant(of: find.byKey(const ValueKey('big')), matching: find.text('۱۴۰۵')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('small')), matching: find.byKey(const ValueKey('month-frame-year'))), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('next-year')), matching: find.text('۱۴۰۶')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
