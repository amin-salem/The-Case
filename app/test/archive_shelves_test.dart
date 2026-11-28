import 'package:flutter_test/flutter_test.dart';
import 'package:the_case/models/models.dart';
import 'package:the_case/widgets/archive_shelves.dart';

CaseRow _row(String id, int n, {int difficulty = 3, bool solved = false, bool failed = false, bool locked = true, bool weekend = false, bool started = false, int rated = 0}) =>
    CaseRow({'id': id, 'number': n, 'difficulty': difficulty, 'solved': solved, 'failed': failed, 'locked': locked,
      'weekend': weekend, 'started': started, 'rating_count': rated, 'rating_avg': rated > 0 ? 4.5 : 0,
      'publish': '2026-10-${n.toString().padLeft(2, '0')}'});

void main() {
  test('only an open, unfinished case is «نیمه‌کاره», newest first', () {
    final rows = [
      _row('a', 1, locked: false, started: true),
      _row('b', 2, locked: false, started: true, solved: true),
      _row('c', 3, started: true), // locked
      _row('d', 4, locked: false, started: true, failed: true),
      _row('e', 5, locked: false, started: true),
      _row('f', 6, locked: false),
    ];
    expect(unfinishedCases(rows).map((r) => r.id), ['e', 'a']);
    expect(CaseRow({}).started, isFalse); // an old server
  });

  test('shelves: easiest first, popular only rated, weekends apart, nothing solved, empty shelves hidden', () {
    final rows = [
      _row('hard', 1, difficulty: 5, rated: 9),
      _row('easy', 2, difficulty: 1),
      _row('done', 3, difficulty: 1, solved: true, rated: 20),
      _row('w', 4, weekend: true),
    ];
    final s = {for (final x in archiveShelves(rows, const [])) x.id: x.rows.map((r) => r.id).toList()};
    expect(s['start'], ['easy', 'hard']);
    expect(s['popular'], ['hard']);
    expect(s['weekend'], ['w']);
    expect(archiveShelves([_row('done', 1, solved: true)], const []), isEmpty);
  });

  test('preview numbers are optional', () {
    final p = CasePreview({'intro': 'x', 'faces': [{'gender': 'm'}], 'suspect_count': 1, 'evidence_count': 9});
    expect(p.solveRate, isNull);
    expect(p.typicalMinutes, isNull);
    expect(p.faces.length, 1);
    expect(CasePreview({'solve_rate': 60, 'typical_minutes': 17}).typicalMinutes, 17);
  });
}
