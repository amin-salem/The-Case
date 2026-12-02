import 'dart:async';

import 'package:flutter/material.dart';
import '../widgets/state_view.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/archive_logic.dart';
import '../services/archive_picks.dart';
import '../services/sound.dart';
import '../theme.dart';
import '../widgets/category.dart';
import '../widgets/rate_card.dart' show faRating;
import '../widgets/gift_case.dart';
import '../widgets/kikoja_archive.dart';
import '../widgets/offline.dart';
import '../widgets/archive_shelves.dart';
import '../widgets/case_preview.dart';
import '../widgets/glyphs.dart';
import '../widgets/scene.dart';
import 'album_screen.dart';
import 'case_screen.dart';
import 'dialogs.dart';
import 'main_shell.dart';
import 'shop_screen.dart';

/// Opens a case from a list: an old locked case is unlocked with coins first (after asking).
/// Returns once the player leaves the case.
Future<void> openCaseRow(BuildContext context, CaseRow row, {bool openHelp = false}) async {
  if (row.locked) {
    // a new locked case is first shown (preview sheet, its button names the price); a lost one keeps the confirm dialog
    var confirmed = false;
    if (!row.failed) {
      if (!needOnline(context)) return;
      confirmed = await showCasePreview(context, row);
      if (!context.mounted || !confirmed) return;
    }
    final unlocked = await unlockQuotedCase(context, row, confirmed: confirmed);
    if (!context.mounted || !unlocked) return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CaseScreen(caseId: row.id, openHelp: openHelp)));
  Sfx.i.ambient('amb_home', volume: Sfx.homeVolume);
}

/// The amount the player confirms is the amount sent to the server. A changed
/// quote always gets a new explicit confirmation; no silent retry/debit.
/// [confirmed]: the player already pressed a button that names this price (the preview sheet).
Future<bool> unlockQuotedCase(BuildContext context, CaseRow row, {bool confirmed = false}) async {
  if (!needOnline(context)) return false;
  var quote = row.unlockCost;
  var changed = false;
  final account = Api.i.account;
  for (var tries = 0; tries < 5; tries++) {
    if (!context.mounted || Api.i.account != account) return false;
    final rewards = row.baseSolveRewards;
    final rewardText = rewards.isEmpty ? '' : '\nپاداش پایه‌ی حل: ${fa(rewards[1] ?? 0)} تا ${fa(rewards[3] ?? 0)} سکه؛ بسته به پلاک‌ها.';
    final lost = row.failed;
    // free because of the ten monthly picks of the VIP card, not because of a gift: say so, and how many are left
    var picks = 0;
    if (quote == 0 && !lost && row.freeUntil == null && (Api.i.profile?.vip ?? false)) {
      final o = Api.i.offers ?? await Api.i.shopOffers();
      if (o != null && o.vipActive && !o.vipFull) picks = o.vipPicksLeft;
      if (!context.mounted) return false;
    }
    final ok = confirmed && !changed || await confirm(context,
        changed ? 'قیمت پرونده تغییر کرده' : lost ? 'فرصت دوباره' : row.weekend ? 'باز کردن پرونده‌ی آخر هفته' : 'باز کردن پرونده‌ی قدیمی',
        lost
            ? (row.weekend
                ? 'این پرونده رو باختی و بسته شده. با ${fa(quote)} سکه دوباره باز می‌شه و ${fa(3)} فرصت تازه داری؛ این دور تو جدول هفته حساب نمی‌شه.$rewardText'
                : 'این پرونده رو باختی و بسته شده. با ${fa(quote)} سکه (دو برابر قیمت عادی) دوباره باز می‌شه و ${fa(3)} فرصت تازه داری؛ این دور تو رتبه‌بندی شبانه حساب نمی‌شه.$rewardText')
            : picks > 0
                ? 'یکی از انتخاب‌های ماهانه‌ی کارآگاه ویژه. ${fa(picks)} انتخاب برات مونده.$rewardText'
            : quote == 0
                ? 'این پرونده برای کارآگاه‌های تازه، برای چند ساعت رایگانه. بازش کن و دنبال مجرم بگرد.$rewardText'
                : '${row.weekend ? 'همه‌ی فصل‌های این پرونده‌ی بسته‌شده با هم باز می‌شن.' : 'این پرونده مال روزهای قبله.'} با ${fa(quote)} سکه بازش کن.$rewardText',
        lost ? 'دوباره باز کن · ${fa(quote)} سکه' : quote == 0 ? 'باز کن · رایگان' : 'باز کن · ${fa(quote)} سکه');
    if (!ok || !context.mounted || Api.i.account != account) return false;
    try {
      await Api.i.unlockCase(row.id, expectedCost: quote);
      if (picks > 0) unawaited(Api.i.shopOffers());
      return true;
    } on ApiException catch (e) {
      if (!context.mounted) return false;
      if (e.code == 'price_changed' && e.need >= 0) {
        quote = e.need;
        changed = true;
        continue;
      }
      if (e.code == 'not_enough_coins') {
        await showNeedCoins(context, e.need > 0 ? e.need : quote, what: 'باز کردن این پرونده', starter: true);
      } else {
        toast(context, Api.friendly(e));
      }
      return false;
    } catch (e) {
      if (context.mounted) toast(context, Api.friendly(e));
      return false;
    }
  }
  if (context.mounted) toast(context, 'قیمت دوباره تغییر کرد؛ فهرست پرونده‌ها رو تازه کن.');
  return false;
}

/// Every earlier case: a progress header, filters and sorting, and wide cards with the scene, the state
/// (stars / price / lost) and the detectives' rating.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key, this.embedded = false});

  /// True inside the bottom navigation: the tab keeps its filters and reloads each time it is opened.
  final bool embedded;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  List<CaseRow>? _rows;
  List<ArchivePick> _picks = const []; // the server's suggestions lead the «برای شروع» shelf; empty = none
  Object? _error; // why the list could not load (null = fine)
  ArchiveFilter _filter = ArchiveFilter.unsolved; // the list opens on what is left to solve
  ArchiveSort _sort = ArchiveSort.newest;
  String _cat = ''; // topic filter ('' = all topics)
  String _query = ''; // search text
  final _searchCtl = TextEditingController();
  bool _kikojaOn = false; // «کی کجا؟» is shown to this player (testers first): the archive gets a second tab
  bool _kk = false; // the «کی کجا؟» tab is the open one

  @override
  void dispose() {
    if (widget.embedded) MainShell.tab.removeListener(_onTab);
    _searchCtl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
    _checkKikoja();
    if (widget.embedded) MainShell.tab.addListener(_onTab);
  }

  void _onTab() {
    if (MainShell.tab.value == MainShell.archive && mounted) {
      _load();
      _checkKikoja();
    }
  }

  Future<void> _checkKikoja() async {
    final on = (await Api.i.kikojaToday()) != null;
    if (mounted && on != _kikojaOn) {
      setState(() {
        _kikojaOn = on;
        if (!on) _kk = false;
      });
    }
  }

  Widget _tabs() => Container(
        key: const ValueKey('archive-tabs'),
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: K.night2, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          for (final (i, label) in ['پرونده‌ها', 'کی کجا؟'].indexed)
            Expanded(
              child: GestureDetector(
                key: ValueKey('archive-tab-$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _kk = i == 1),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: (i == 1) == _kk ? K.night3 : Colors.transparent, borderRadius: BorderRadius.circular(11)),
                  child: Text(label, style: tBody(14.5, color: (i == 1) == _kk ? K.brass : K.textSoft, w: (i == 1) == _kk ? FontWeight.w900 : FontWeight.w700)),
                ),
              ),
            ),
        ]),
      );

  Future<void> _load() async {
    try {
      final c = await Api.i.cases();
      if (mounted) {
        setState(() {
          _rows = c.archive;
          _error = null;
          // a topic that vanished from the list must not leave an invisible filter behind
          if (_cat.isNotEmpty && !c.archive.any((r) => r.category == _cat)) _cat = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
      return;
    }
    // the suggestions come after the list and never block it; any failure just leaves the row out
    final picks = await Api.i.archivePicks();
    if (mounted) setState(() => _picks = picks);
  }

  Future<void> _refresh() async {
    if (!Api.i.online) await Api.i.reconnect();
    await _load();
  }

  Future<void> _open(CaseRow row, {bool openHelp = false}) async {
    await openCaseRow(context, row, openHelp: openHelp);
    if (mounted) _load();
  }

  List<CaseRow> _shown(List<CaseRow> rows) => archiveSorted(
        archiveVisible(rows, filter: _filter, category: _cat, query: _query),
        _sort,
      );

  /// the three chips above the list
  static const _chips = [ArchiveFilter.unsolved, ArchiveFilter.solved, ArchiveFilter.all];

  bool get _narrowed => _filter != ArchiveFilter.all || _cat.isNotEmpty || _query.trim().isNotEmpty;

  void _clearFilters() {
    _searchCtl.clear();
    setState(() {
      _filter = ArchiveFilter.all;
      _cat = '';
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: K.night,
        title: Text('بایگانی', style: tDisplay(20)),
        actions: [
          IconButton(
            key: const ValueKey('open-album'),
            tooltip: 'آلبوم مجرم‌ها',
            icon: const Icon(Icons.collections_bookmark_rounded, color: K.brass),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AlbumScreen())),
          ),
          ListenableBuilder(
            listenable: Api.i,
            builder: (_, __) => Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Center(
                child: CoinChip(
                  coins: Api.i.profile?.coins ?? 0,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen())),
                ),
              ),
            ),
          ),
        ],
      ),
      body: GrainBackground(
        child: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: _refresh,
            color: K.stamp,
            child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
              const SliverToBoxAdapter(child: OfflineBanner(margin: EdgeInsets.fromLTRB(16, 10, 16, 0))),
              if (!_kk && rows != null && rows.isNotEmpty) SliverToBoxAdapter(child: _giftPin(rows)),
              if (!_kk && rows != null && rows.isNotEmpty) SliverToBoxAdapter(child: _summary(rows)),
              if (_kikojaOn) SliverToBoxAdapter(child: _tabs()),
              if (_kk) const SliverToBoxAdapter(child: KikojaArchiveView()) else ...[
              if (rows != null && _nudgeVisible(rows)) SliverToBoxAdapter(child: _rateNudge(rows)),
              if (rows != null && rows.isNotEmpty) SliverToBoxAdapter(child: _unfinished(rows)),
              if (rows != null && rows.isNotEmpty) SliverToBoxAdapter(child: _shelves(rows)),
              if (rows != null && rows.isNotEmpty) SliverToBoxAdapter(child: _listHead(rows)),
              if (rows != null && rows.isNotEmpty && _extraNarrowed) SliverToBoxAdapter(child: _summaryLine(rows)),
              if (rows == null && _error == null)
                const SliverToBoxAdapter(
                  child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: K.brass))),
                )
              else if (rows == null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: StateView.forError(_error!, key: const ValueKey('archive-state'), onRetry: _refresh),
                  ),
                )
              else
                _list(_shown(rows)),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  // ---- gentle nudge to rate older solved cases (only on the phone: at most once per few days, one tap closes)
  static const _nudgeKey = 'rate_nudge_at';
  static const _nudgeEvery = Duration(days: 3);
  bool _nudgeHidden = false;

  int _unratedSolved(List<CaseRow> rows) => rows.where((r) => r.solved && r.myRating == 0).length;

  bool _nudgeVisible(List<CaseRow> rows) {
    if (_nudgeHidden || _unratedSolved(rows) == 0) return false;
    final last = Api.i.intPref(_nudgeKey);
    return DateTime.now().millisecondsSinceEpoch - last > _nudgeEvery.inMilliseconds;
  }

  void _closeNudge({bool showList = false}) {
    Api.i.setIntPref(_nudgeKey, DateTime.now().millisecondsSinceEpoch);
    setState(() {
      _nudgeHidden = true;
      if (showList) {
        _filter = ArchiveFilter.unrated; // the list of solved cases the player has not rated yet
        _sort = ArchiveSort.newest;
        _cat = '';
        _query = '';
        _searchCtl.clear();
      }
    });
  }

  Widget _rateNudge(List<CaseRow> rows) => Container(
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 10),
        decoration: BoxDecoration(
          color: K.night2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: K.stamp.withValues(alpha: 0.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.only(top: 6), child: Icon(Icons.star_rounded, color: K.brass, size: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('پرونده‌های قبلی رو هم امتیاز بده؛ نظرت کمک می‌کنه پرونده‌های بهتری بسازیم',
                    style: tBody(13.5, w: FontWeight.w700)),
              ),
            ),
            IconButton(
              tooltip: 'بستن',
              onPressed: _closeNudge,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.close_rounded, color: K.textSoft, size: 20),
            ),
          ]),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _closeNudge(showList: true),
              icon: const Icon(Icons.star_border_rounded, color: K.brass, size: 20),
              label: Text('${fa(_unratedSolved(rows))} پرونده منتظر امتیازته؛ نشونم بده',
                  style: tBody(13.5, color: K.brass, w: FontWeight.w900)),
            ),
          ),
        ]),
      );

  /// The promo case that is free for this new detective, pinned above everything else (the same card as on the home page).
  Widget _giftPin(List<CaseRow> rows) {
    final c = giftCase(rows, DateTime.now());
    if (c == null) return const SizedBox.shrink();
    return GiftCaseCard(row: c, onOpen: () => _open(c), margin: const EdgeInsets.fromLTRB(16, 10, 16, 0));
  }

  /// How much of the archive is done: one big number and one bar.
  Widget _summary(List<CaseRow> rows) {
    final solved = rows.where((r) => r.solved).length;
    return Padding(
      key: const ValueKey('archive-progress'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(fa(solved), style: tBody(26, color: K.brass, w: FontWeight.w900)),
          const SizedBox(width: 6),
          Expanded(child: Text('از ${fa(rows.length)} پرونده', style: tBody(13, color: K.textSoft))),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
              value: rows.isEmpty ? 0 : solved / rows.length, minHeight: 7, backgroundColor: K.night3, color: K.brass),
        ),
      ]),
    );
  }

  /// Cases opened and left in the middle: one tap back in, or straight to the first hint.
  Widget _unfinished(List<CaseRow> rows) {
    final list = unfinishedCases(rows);
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: const ValueKey('archive-unfinished'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('نیمه‌کاره', style: tBody(17, w: FontWeight.w900)),
        const SizedBox(height: 10),
        for (final r in list.take(2))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: UnfinishedCard(row: r, onContinue: () => _open(r), onHint: () => _open(r, openHelp: true)),
          ),
      ]),
    );
  }

  Widget _shelves(List<CaseRow> rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final shelf in archiveShelves(rows, _picks))
          ArchiveShelf(key: ValueKey('shelf-${shelf.id}'), title: shelf.title, rows: shelf.rows, onOpen: _open),
      ]);

  /// «همه‌ی پرونده‌ها»: three chips and one button for sorting, topics and search.
  Widget _listHead(List<CaseRow> rows) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('همه‌ی پرونده‌ها', style: tBody(17, w: FontWeight.w900)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final f in _chips)
                  Semantics(
                    button: true,
                    selected: _filter == f,
                    child: InkWell(
                      key: ValueKey('archive-chip-${f.name}'),
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => setState(() => _filter = f),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(color: _filter == f ? K.brass : K.night2, borderRadius: BorderRadius.circular(99)),
                        child: Text(archiveFilterLabels[f]!,
                            style: tBody(13, color: _filter == f ? K.ink : K.text, w: _filter == f ? FontWeight.w900 : FontWeight.w700)),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 8),
            _filterButton(rows),
          ]),
        ]),
      );

  /// what is set inside the sheet (the three chips show themselves)
  int get _activeCount => (_chips.contains(_filter) ? 0 : 1) + (_cat.isNotEmpty ? 1 : 0) + (_sort != ArchiveSort.newest ? 1 : 0);

  bool get _extraNarrowed => _activeCount > 0 || _query.trim().isNotEmpty;

  Widget _filterButton(List<CaseRow> rows) {
    final n = _activeCount;
    return Stack(clipBehavior: Clip.none, children: [
      Semantics(
        button: true,
        label: 'مرتب‌سازی و موضوع',
        child: InkWell(
          key: const ValueKey('archive-filter-button'),
          onTap: () => _openFilterSheet(rows),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: K.night2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: n > 0 ? K.brass : K.night2, width: 1.5),
            ),
            child: const Icon(Icons.filter_list_rounded, color: K.text, size: 20),
          ),
        ),
      ),
      if (n > 0)
        PositionedDirectional(
          end: -7,
          top: -7,
          child: Container(
            key: const ValueKey('archive-filter-badge'),
            constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: K.brass, borderRadius: BorderRadius.circular(999)),
            child: Text(fa(n), style: tBody(11, color: K.ink, w: FontWeight.w900).copyWith(height: 1.2)),
          ),
        ),
    ]);
  }

  /// «N پرونده · filter · topic · order»: shown only when something besides the chips narrows or reorders the list.
  Widget _summaryLine(List<CaseRow> rows) {
    final parts = [
      if (!_chips.contains(_filter)) archiveFilterLabels[_filter]!,
      if (_cat.isNotEmpty) categoryName(_cat),
      if (_query.trim().isNotEmpty) '«${_query.trim()}»',
      archiveSortLabels[_sort]!,
    ];
    return Padding(
      key: const ValueKey('archive-summary-line'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Text('${fa(_shown(rows).length)} پرونده · ${parts.join(' · ')}', style: tBody(12.5, color: K.textSoft, w: FontWeight.w700)),
    );
  }

  Future<void> _openFilterSheet(List<CaseRow> rows) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: K.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        void upd(VoidCallback f) {
          setState(f);
          setSheet(() {});
        }

        final all = _rows ?? rows;
        final fCounts = archiveFilterCounts(all, category: _cat, query: _query);
        final cCounts = archiveCategoryCounts(all, filter: _filter, query: _query);
        final present = {for (final r in all) r.category}..remove('');

        Widget chip(String key, String label, bool on, VoidCallback tap) => InkWell(
              key: ValueKey(key),
              onTap: tap,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? K.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: on ? K.ink : K.paperDark.withValues(alpha: 0.9)),
                ),
                child: Text(label, style: tBody(13, color: on ? K.paper : K.ink, w: FontWeight.w800).copyWith(height: 1.3)),
              ),
            );

        Widget group(String title, List<Widget> chips) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: tBody(13, color: K.inkSoft, w: FontWeight.w900)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: chips),
              const SizedBox(height: 14),
            ]);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text('فیلتر', style: tBody(17, color: K.ink, w: FontWeight.w900))),
                TextButton(
                  key: const ValueKey('archive-filter-clear'),
                  onPressed: !_extraNarrowed
                      ? null
                      : () => upd(() {
                            _filter = ArchiveFilter.unsolved;
                            _cat = '';
                            _sort = ArchiveSort.newest;
                            _query = '';
                            _searchCtl.clear();
                          }),
                  child: Text('پاک کردن همه', style: tBody(13, color: K.stamp, w: FontWeight.w900)),
                ),
              ]),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _searchBox((v) => upd(() => _query = v)),
                    const SizedBox(height: 14),
                    group('اصلی', [
                      for (final f in ArchiveFilter.values)
                        // an option that would show nothing is hidden, except «همه» and the one that is on
                        if (f == ArchiveFilter.all || f == _filter || (fCounts[f] ?? 0) > 0)
                          chip('filter-chip-${f.name}', archiveFilterLabels[f]!, _filter == f, () => upd(() => _filter = f)),
                    ]),
                    if (present.isNotEmpty)
                      group('موضوعی', [
                        chip('cat-chip-all', 'همه', _cat.isEmpty, () => upd(() => _cat = '')),
                        for (final e in kCategories.entries)
                          if (present.contains(e.key) && ((cCounts[e.key] ?? 0) > 0 || _cat == e.key))
                            chip('cat-chip-${e.key}', e.value.name, _cat == e.key, () => upd(() => _cat = e.key)),
                      ]),
                    group('ترتیب', [
                      for (final e in archiveSortLabels.entries)
                        chip('sort-chip-${e.key.name}', e.value, _sort == e.key, () => upd(() => _sort = e.key)),
                    ]),
                  ]),
                ),
              ),
              InkWell(
                key: const ValueKey('archive-filter-show'),
                onTap: () => Navigator.of(ctx).pop(),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: K.ink, borderRadius: BorderRadius.circular(14)),
                  child: Text('نشان بده · ${fa(_shown(all).length)} پرونده', style: tBody(15, color: K.paper, w: FontWeight.w900)),
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Widget _searchBox(ValueChanged<String> changed) => TextField(
        key: const ValueKey('archive-search'),
        controller: _searchCtl,
        textInputAction: TextInputAction.search,
        style: tBody(14, color: K.ink),
        onChanged: changed,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'جست‌وجو در نام، مکان یا شماره',
          hintStyle: tBody(13, color: K.inkSoft),
          prefixIcon: const Icon(Icons.search_rounded, color: K.inkSoft, size: 20),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'پاک کردن',
                  icon: const Icon(Icons.close_rounded, color: K.inkSoft, size: 18),
                  onPressed: () {
                    _searchCtl.clear();
                    changed('');
                  },
                ),
          filled: true,
          fillColor: K.paperDark,
          contentPadding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
        ),
      );

  Widget _list(List<CaseRow> rows) {
    if (rows.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _filter == ArchiveFilter.unsolved && !_extraNarrowed && (_rows?.isNotEmpty ?? false)
              ? StateView.empty(
                  key: const ValueKey('archive-empty'),
                  title: 'همه رو حل کردی',
                  body: 'پرونده‌ی حل‌نشده‌ای تو بایگانی نمونده.',
                  primaryLabel: 'دیدن همه',
                  onPrimary: _clearFilters)
              : _narrowed && (_rows?.isNotEmpty ?? false)
              ? StateView.empty(
                  key: const ValueKey('archive-empty'),
                  icon: Icons.search_off_rounded,
                  title: 'چیزی پیدا نشد',
                  body: 'پرونده‌ای با این فیلتر و جست‌وجو نیست؛ فیلترها رو پاک کن تا همه‌ی پرونده‌ها برگردن.',
                  primaryLabel: 'پاک کردن فیلترها',
                  onPrimary: _clearFilters)
              : StateView.empty(
                  key: const ValueKey('archive-empty'),
                  title: 'بایگانی هنوز خالیه',
                  body: 'پرونده‌های شب‌های قبل این‌جا جمع می‌شن؛ فعلاً سراغ پرونده‌ی امشب برو.',
                  primaryLabel: 'برو سراغ پرونده‌ی امشب',
                  onPrimary: () {
                    if (!widget.embedded) Navigator.of(context).maybePop();
                    MainShell.tab.value = MainShell.home;
                  }),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      sliver: SliverList.separated(
        itemCount: rows.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _card(rows[i]),
      ),
    );
  }

  Widget _card(CaseRow c) {
    // the banner grows with the system font so the title never overflows
    final double banner = 104 + 28 * (MediaQuery.textScalerOf(context).scale(10) / 10 - 1).clamp(0.0, 1.0).toDouble();
    return GestureDetector(
      key: ValueKey('archive-card-${c.id}'),
      onTap: () => _open(c),
      child: Container(
        decoration: BoxDecoration(
          color: K.night2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.solved ? K.brass.withValues(alpha: 0.55) : const Color(0xFF2B2D31)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: banner,
            child: Stack(fit: StackFit.expand, children: [
              Opacity(opacity: c.locked ? 0.55 : 0.85, child: AnimatedScene(scene: c.scene, height: banner, animated: false)),
              // darkening toward the bottom, so the title reads on any scene
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x0017181A), Color(0xEB17181A)],
                    stops: [0.3, 1],
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _chip('شماره‌ی ${fa(c.number)}', K.night, K.text),
                  if (c.weekend) ...[const SizedBox(width: 6), _chip('آخر هفته', K.stamp, K.night)],
                ]),
              ),
              if (c.solved)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(color: K.brass, shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, color: K.ink, size: 16),
                  ),
                )
              else if (c.locked)
                const Positioned(top: 8, left: 8, child: LockDot()),
              Positioned(
                right: 12,
                left: 12,
                bottom: 8,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Text(c.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tBody(18, w: FontWeight.w900, color: c.locked ? const Color(0xFFC9C5BC) : K.text)),
                  ),
                  const SizedBox(width: 8),
                  Padding(padding: const EdgeInsets.only(bottom: 6), child: DifficultyBar(c.difficulty, compact: true)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
            child: Row(children: [
              Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: _state(c))),
              if (c.ratingCount > 0) ...[
                const Icon(Icons.star_rounded, color: K.brass, size: 14),
                const SizedBox(width: 4),
                Text(faRating(c.ratingAvg), style: tBody(12.5, color: K.textSoft)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  /// The bottom line of a card: the plaques when solved, the price when locked, the lost state otherwise.
  Widget _state(CaseRow c) {
    if (c.solved) return Plaques(count: c.stars, size: 18);
    if (c.locked) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        if (c.failed) ...[
          Flexible(child: Text('فرصت دوباره', style: tBody(13, color: K.stamp, w: FontWeight.w900))),
          const SizedBox(width: 8),
        ],
        if (c.unlockCost == 0 && !c.failed) const FreePill() else CoinPrice(c.unlockCost),
      ]);
    }
    if (c.failed) return Text('باختی؛ دوباره امتحان کن', style: tBody(12.5, color: K.stamp, w: FontWeight.w900));
    return Text('باز', style: tBody(12.5, color: K.textSoft, w: FontWeight.w700));
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: bg.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: tBody(11, color: fg, w: FontWeight.w900).copyWith(height: 1.4)),
      );
}
