import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app is right to left and Flutter mirrors direction icons there. A forward chevron is `chevron_right` (it shows «<»)
/// and a back arrow is `arrow_back` (it shows «→», pointing right, as Amin wants; checked on screenshots 2 Dec 2026).
/// `arrow_forward` shows «←» in RTL and was wrongly used for back buttons, so this test refuses it and the left names.
void main() {
  test('no left/back icon names that would point the wrong way in RTL', () {
    // `chevron_left` is allowed only where it truly means «previous» (the step back inside the accusation wizard).
    const allowedChevronLeft = {'accuse_screen.dart'};
    final bad = <String>[];
    for (final f in Directory('lib').listFiles()) {
      final text = f.readAsStringSync();
      final name = f.path.split('/').last;
      if (RegExp(r'Icons\.(arrow_forward|arrow_forward_ios|keyboard_arrow_right|arrow_right)\w*').hasMatch(text)) bad.add('$name: arrow_forward (back must be arrow_back)');
      if (!allowedChevronLeft.contains(name) && RegExp(r'Icons\.chevron_left').hasMatch(text)) bad.add('$name: chevron_left (use chevron_right)');
    }
    expect(bad, isEmpty);
  });
}

extension on Directory {
  Iterable<File> listFiles() => listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
}
