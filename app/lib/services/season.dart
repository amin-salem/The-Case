/// «دفتر کارآگاه», the season pass, as the server sends it (GET /v1/pass).
class PassReward {
  PassReward(Map<String, dynamic> j)
      : kind = '${j['kind']}',
        id = '${j['id'] ?? ''}',
        tool = '${j['tool'] ?? ''}',
        n = (j['n'] as num?)?.toInt() ?? 1,
        value = (j['value'] as num?)?.toInt() ?? 0;
  final String kind, id, tool; // tools | coins | look | case | retry
  final int n, value;
}

class PassLevel {
  PassLevel(Map<String, dynamic> j)
      : n = (j['n'] as num).toInt(),
        free = PassReward((j['free'] as Map).cast<String, dynamic>()),
        paid = PassReward((j['paid'] as Map).cast<String, dynamic>()),
        freeClaimed = j['free_claimed'] == true,
        paidClaimed = j['paid_claimed'] == true;
  final int n;
  final PassReward free, paid;
  final bool freeClaimed, paidClaimed;
}

class SeasonPass {
  SeasonPass(this.json);
  final Map<String, dynamic> json;

  int _i(String k) => (json[k] as num?)?.toInt() ?? 0;

  bool get enabled => json['enabled'] == true;
  bool get open => json['open'] == true;
  bool get premium => json['premium'] == true;
  String get title => '${json['title'] ?? ''}';
  String get name => '${json['name'] ?? ''}';
  /// The running month's own frame (the last paid reward), e.g. `frame_m140509`; empty from an old server.
  String get frame => '${json['frame'] ?? ''}';
  int get daysLeft => _i('days_left');
  int get level => _i('level'); // levels completed
  int get inLevel => _i('in_level');
  int get step => _i('step') <= 0 ? 100 : _i('step');
  int get levelCost => _i('level_cost');
  int get paidValue => _i('paid_value');
  List<PassLevel> get levels =>
      [for (final l in (json['levels'] as List? ?? const [])) PassLevel((l as Map).cast<String, dynamic>())];

  /// The level being worked on (the last one once everything is done).
  int get current => levels.isEmpty ? 1 : (level + 1).clamp(1, levels.length);

  /// How far the whole book is, 0..1.
  double get progress {
    final total = levels.length * step;
    if (total == 0) return 0;
    return ((level * step + (level >= levels.length ? 0 : inLevel)) / total).clamp(0.0, 1.0);
  }
}
