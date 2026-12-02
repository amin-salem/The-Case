/// The Toman offers of the shop as the server sends them (GET /v1/shop/offers). The phone only shows them: contents,
/// limits and countdown ends all come from the server.
class OfferCase {
  OfferCase(Map<String, dynamic> j)
      : id = '${j['id']}',
        title = '${j['title'] ?? ''}',
        cost = (j['cost'] as num?)?.toInt() ?? 0,
        solvePct = (j['solve_pct'] as num?)?.toInt();
  final String id, title;
  final int cost;
  final int? solvePct;
}

class ShopOffers {
  ShopOffers(this.json);
  final Map<String, dynamic> json;

  Map<String, dynamic> _m(String k) => json[k] is Map ? (json[k] as Map).cast<String, dynamic>() : const {};
  static List<OfferCase> _cases(Object? v) =>
      v is List ? [for (final c in v) if (c is Map) OfferCase(c.cast<String, dynamic>())] : const [];
  static DateTime? _at(Object? v) => v is num && v > 0 ? DateTime.fromMillisecondsSinceEpoch(v.toInt() * 1000) : null;

  bool get dailyAvailable => _m('daily')['available'] == true;
  List<OfferCase> get dailyCases => _cases(_m('daily')['cases']);
  DateTime? get dailyEndsAt => _at(_m('daily')['ends_at']);

  bool get popularAvailable => _m('popular')['available'] == true;
  List<OfferCase> get popularCases => _cases(_m('popular')['cases']);
  int get popularCoinsValue => (_m('popular')['coins_value'] as num?)?.toInt() ?? 0;

  bool get boxAvailable => _m('box')['available'] == true;

  /// The first purchase of this coin pack gives double.
  bool x2(String productId) => _m('x2')[productId] == true;

  bool get vipFirst => json['vip_first'] == true;
  bool get vipActive => _m('vip')['active'] == true;
  bool get vipFull => _m('vip')['full'] == true;
  int get vipPicksLeft => (_m('vip')['picks_left'] as num?)?.toInt() ?? 0;

  bool get starterOwned => json['starter_owned'] == true;

  /// When the home card of the starter pack goes away; null = no card.
  DateTime? get starterEndsAt => _m('starter')['available'] == true ? _at(_m('starter')['ends_at']) : null;
}
