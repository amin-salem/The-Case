import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../models/claim_notes.dart';
import '../models/tools.dart';
import '../services/api.dart';
import '../services/case_clock.dart';
import '../services/sound.dart';
import '../theme.dart';
import '../widgets/first_guess.dart';
import '../widgets/case_actions.dart';
import '../widgets/glyphs.dart';
import '../widgets/cast_strip.dart';
import '../widgets/claim_notes.dart';
import '../widgets/category.dart';
import '../widgets/chapter_ui.dart';
import '../widgets/character.dart';
import '../widgets/coach_marks.dart';
import '../widgets/crime_tape.dart';
import '../widgets/engagement.dart';
import '../widgets/fx.dart';
import '../widgets/help_sheet.dart';
import '../widgets/offline.dart';
import '../widgets/partner_card.dart';
import '../widgets/rate_card.dart';
import '../widgets/scene.dart';
import '../widgets/typewriter.dart';
import 'accuse_screen.dart';
import 'archive_screen.dart' show unlockQuotedCase;
import 'dialogs.dart';
import 'result_screen.dart';
import 'suspect_sheet.dart';

IconData evidenceIcon(String type) => switch (type) {
      'cctv' => Icons.videocam_rounded,
      'document' => Icons.description_rounded,
      'forensic' => Icons.biotech_rounded,
      'phone' => Icons.smartphone_rounded,
      'receipt' => Icons.receipt_long_rounded,
      'witness' => Icons.record_voice_over_rounded,
      'object' => Icons.inventory_2_rounded,
      _ => Icons.push_pin_rounded,
    };

String evidenceType(String type) => switch (type) {
      'cctv' => 'دوربین',
      'document' => 'سند',
      'forensic' => 'پزشکی قانونی',
      'phone' => 'گوشی',
      'receipt' => 'فاکتور',
      'witness' => 'شاهد',
      'object' => 'شیء',
      _ => 'مدرک',
    };

/// Notes the player puts on suspects while thinking.
enum SuspectMark { none, suspicious, innocent }

class CaseScreen extends StatefulWidget {
  const CaseScreen({super.key, required this.caseId, this.openHelp = false});
  final String caseId;

  /// «جهت فکر» on the archive's unfinished card: straight into the file with the first hint ready to take.
  final bool openHelp;

  @override
  State<CaseScreen> createState() => _CaseScreenState();
}

class _CaseScreenState extends State<CaseScreen> {
  CaseData? _case;
  Progress? _progress;
  String? _error;
  CaseRow? _lostRow; // set when the server says «locked + lost»: the second-chance price instead of a bare error
  bool _intro = true;
  final Map<String, SuspectMark> _marks = {};
  final Set<String> _pins = {}; // evidence the player has pinned to the board
  final Set<String> _seen = {}; // evidence cards the player has tapped (read)
  List<ClaimLink> _claimLinks = [];
  final Map<String, Set<int>> _asked = {}; // questions already asked, per suspect
  final Set<String> _open = {}; // evidence cards that are unfolded
  late final String? _noteOwner;
  late final int _noteAccount;
  bool _notesInvalid = false;
  bool get _sameNoteOwner => !_notesInvalid && _noteOwner != null && Api.i.playerId == _noteOwner && Api.i.account == _noteAccount;

  // the first-case tutorial: null = not showing, else the step (0..2)
  int? _coach;
  bool _coachChecked = false;
  TabController? _tabs;
  // weekend cases (chapters): what the player has opened, the chapter filter, the «فصل N باز شد» banner
  ChapterSeen? _chSeen;
  int? _chFilter; // null = all chapters
  int _banner = 0; // the chapter whose banner is showing (0 = none)
  Timer? _chapterTimer;
  int _chapterRetries = 0;
  final _evidenceTabKey = GlobalKey();
  final _suspectsTabKey = GlobalKey();
  final _accuseKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _noteOwner = Api.i.playerId;
    _noteAccount = Api.i.account;
    Api.i.addListener(_noteAccountChanged);
    CaseClock.i.start(widget.caseId); // solving time counts only while this screen is open
    _idleTimer = Timer.periodic(const Duration(seconds: 30), (_) => _idleCheck());
    _loadNotes();
    _load();
    unawaited(_loadChapterSeen());
  }

  Future<void> _loadChapterSeen() async {
    final seen = await ChapterSeen.load(widget.caseId);
    if (!mounted) return;
    setState(() => _chSeen = seen);
    _updateBanner();
  }

  /// A weekend case: the banner for the newest chapter, when something in it has not been opened yet.
  void _updateBanner() {
    final c = _case, seen = _chSeen;
    if (c == null || seen == null || !mounted) return;
    final n = bannerChapter(c, seen);
    if (n != _banner) setState(() => _banner = n ?? 0);
  }

  /// The next chapter opens while the player is still in the case: load it again a moment after it opens.
  void _scheduleChapterReload(CaseData c) {
    _chapterTimer?.cancel();
    final at = c.nextChapterAt;
    if (!isChaptered(c) || at == null) return;
    final wait = at.difference(DateTime.now());
    final delay = wait.isNegative ? Duration(seconds: 15 * (_chapterRetries < 4 ? 1 : 4)) : wait + const Duration(seconds: 2);
    if (wait.isNegative) _chapterRetries++;
    _chapterTimer = Timer(delay, () {
      if (mounted) _load();
    });
  }

  void _closeBanner({bool go = false}) {
    final n = _banner;
    if (n == 0) return;
    setState(() {
      _banner = 0;
      if (go) _chFilter = n;
    });
    unawaited(_chSeen?.setBanner(n));
    if (go) _tabs?.animateTo(1);
  }

  @override
  void dispose() {
    _chapterTimer?.cancel();
    _idleTimer?.cancel();
    Api.i.removeListener(_noteAccountChanged);
    CaseClock.i.stop();
    super.dispose();
  }

  /// The player's marks and pins stay on the phone, so leaving the case (or having
  /// no internet) never loses them.
  void _loadNotes() {
    try {
      final n = Api.i.loadNotes(widget.caseId);
      final marks = n['marks'];
      if (marks is Map) {
        final byName = SuspectMark.values.asNameMap();
        for (final e in marks.entries) {
          final m = byName['${e.value}'];
          if (m != null) _marks['${e.key}'] = m;
        }
      }
      final pins = n['pins'];
      if (pins is List) _pins.addAll([for (final p in pins) '$p']);
      final seen = n['seen'];
      if (seen is List) _seen.addAll([for (final p in seen) '$p']);
      _claimLinks = ClaimLink.read(n['links']);
      final asked = n['asked'];
      if (asked is Map) {
        for (final e in asked.entries) {
          if (e.value is List) _asked['${e.key}'] = {for (final i in e.value as List) if (i is int) i};
        }
      }
    } catch (e) {
      debugPrint('notes: $e');
    }
  }

  Future<void> _saveNotes() async {
    if (!_sameNoteOwner) return;
    try {
      await Api.i.saveNotes(widget.caseId, {
      ...Api.i.loadNotes(widget.caseId),
      'marks': {for (final e in _marks.entries) if (e.value != SuspectMark.none) e.key: e.value.name},
      'pins': _pins.toList(),
      'seen': _seen.toList(),
      'links': [for (final link in _claimLinks) link.toJson()],
      'asked': {for (final e in _asked.entries) e.key: e.value.toList()},
    }, owner: _noteOwner);
    } catch (_) {
      if (mounted && _sameNoteOwner) toast(context, 'یادداشت روی گوشی ذخیره نشد؛ دوباره امتحان کن.');
    }
  }

  void _noteAccountChanged() {
    if (!mounted || (Api.i.playerId == _noteOwner && Api.i.account == _noteAccount)) return;
    final route = ModalRoute.of(context);
    setState(() { _notesInvalid = true; _claimLinks = []; _marks.clear(); _pins.clear(); _seen.clear(); _asked.clear(); });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || route == null || !route.isActive) return;
      Navigator.of(context).popUntil((r) => r == route || r.isFirst);
      if (route.isCurrent && !route.isFirst) Navigator.of(context).pop();
    });
  }

  Future<void> _editClaim({ClaimLink? existing, String? claim, String? evidence}) async {
    final c = _case;
    if (!_sameNoteOwner || c == null) return;
    final link = await showClaimNoteEditor(context, caseData: c, existing: existing, claim: claim, evidence: evidence,
      ownerChanges: Api.i, ownerCurrent: () => mounted && _sameNoteOwner);
    if (!mounted || !_sameNoteOwner || link == null) return;
    try {
      setState(() => _claimLinks = putClaimLink(_claimLinks, link, replacing: existing?.id));
      await _saveNotes();
    } on StateError catch (_) {
      if (mounted) toast(context, 'سقف یادداشت‌های این پرونده پر شده؛ یکی رو ویرایش یا حذف کن.');
    }
  }

  void _removeClaim(ClaimLink link) {
    if (!_sameNoteOwner) return;
    setState(() => _claimLinks.removeWhere((l) => l.id == link.id));
    _saveNotes();
  }

  /// 402 `locked` with `lost: true` (3 wrong accusations): the case as a row with the server's second-chance price.
  CaseRow? _lostCase(Object e) {
    if (e is! ApiException || e.status != 402 || e.code != 'locked') return null;
    final d = e.detail;
    if (d is! Map || d['lost'] != true) return null;
    return CaseRow({
      'id': widget.caseId,
      'unlock_cost': d['cost'],
      'failed': true,
      'locked': true,
      'weekend': widget.caseId.startsWith('w'),
    });
  }

  /// The same confirm flow as the archive: price (and price_changed), not enough coins -> the shop.
  Future<void> _secondChance() async {
    final row = _lostRow;
    if (row == null) return;
    final ok = await unlockQuotedCase(context, row);
    if (!mounted || !ok) return;
    setState(() {
      _lostRow = null;
      _error = null;
    });
    await _load();
  }

  Future<void> _retry() async {
    setState(() => _error = null);
    if (!Api.i.online) await Api.i.reconnect();
    await _load();
  }

  Future<void> _load() async {
    try {
      final (c, p, _) = await Api.i.openCase(widget.caseId);
      if (!mounted) return;
      setState(() {
        _case = c;
        _progress = p;
        if (p.finished || p.hints.isNotEmpty || p.attempts > 0) _intro = false;
        // a chapter that is open can be filtered; one that vanished (never expected) cannot stay selected
        if (_chFilter != null && _chFilter! > openChapters(c)) _chFilter = null;
      });
      if (isChaptered(c)) {
        if (c.nextChapterAt == null || c.nextChapterAt!.isAfter(DateTime.now())) _chapterRetries = 0;
        _scheduleChapterReload(c);
        _updateBanner();
      }
      if (widget.openHelp && !_helpOpened && !p.finished) {
        _helpOpened = true;
        setState(() => _intro = false);
        _nudgeChecked = true; // he asked for help himself: no nudge on top of it
        unawaited(_loadTools().whenComplete(() {
          if (mounted) _openHelp(preselect: 'hint1');
        }));
      } else {
        unawaited(_loadTools());
      }
      if (!_nudgeChecked) {
        _nudgeChecked = true;
        // back on a case he started earlier (never in this same visit): hint 1, once
        if (!p.finished && (Api.i.flag(_startedKey) || p.attempts > 0)) {
          Future<void>.delayed(const Duration(seconds: 2), () => _maybeNudge('half_finished'));
        }
      }
      // the case file opens with its own sting and the sounds of the place
      if (_intro) {
        Sfx.i.openCase(c.scene);
      } else {
        Sfx.i.ambient('amb_${c.scene}');
      }
    } catch (e) {
      if (!mounted) return;
      final lost = _case == null ? _lostCase(e) : null;
      if (lost != null) {
        // a lost case is closed until the second chance is paid: show that offer (not «این پرونده قفله»)
        setState(() {
          _lostRow = lost;
          _error = 'این پرونده رو باختی و بسته شده.';
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _lostRow != null) _secondChance();
        });
        return;
      }
      if (_case != null) {
        // already showing the case: keep it, just say what happened
        toast(context, Api.friendly(e));
      } else {
        setState(() => _error = Api.isNetworkFail(e) && !Api.i.online ? Api.notSavedText : Api.friendly(e));
      }
    }
  }

  // ---------------------------------------------------------------- detective tools «ابزارهای کارآگاهی»

  ToolTray? _tray;
  bool _toolBusy = false;
  bool _helpOpened = false;

  // ---------------------------------------------------------------- «کمک کارآگاه» (one button for hints and tools)
  final _helpKey = GlobalKey();
  String? _nudge; // 'wrong_accusation' | 'half_finished' | 'idle' while the strip shows (at most once per case per player)
  Timer? _idleTimer;
  DateTime _lastActive = DateTime.now();
  int _activity = 0;
  bool _nudgeChecked = false;
  bool _teach = false; // the first-case spotlight on the help button

  Future<void> _loadTools() async {
    final t = await Api.i.toolsTray(widget.caseId);
    if (mounted && t != null) setState(() => _tray = t);
  }

  Future<String?> _pickSuspect(ToolInfo t) {
    final list = [for (final s in _case!.suspects) if (t.suspects!.contains(s.id)) s];
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: K.night2,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text('${t.title}: روی کدوم مظنون؟', style: tDisplay(18)),
            ),
            for (final s in list)
              ListTile(
                key: ValueKey('tool-suspect-${s.id}'),
                title: Text(s.name, style: tBody(15, w: FontWeight.w900)),
                subtitle: Text(s.role, style: tBody(12.5, color: K.textSoft)),
                onTap: () => Navigator.pop(ctx, s.id),
              ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  Future<void> _showToolResult(ToolInfo t, String text) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: StampIn(
          child: Paper(
            color: K.clue,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ToolGlyph(t.kind, color: K.ink, size: 34),
              const SizedBox(height: 8),
              Text(text, textAlign: TextAlign.center, style: tBody(16.5, color: K.ink, w: FontWeight.w700)),
              const SizedBox(height: 12),
              StampButton(label: 'باشه', height: 44, onTap: () => Navigator.pop(ctx)),
            ]),
          ),
        ),
      ),
    );
  }

  /// One tap uses a tool the player holds; with none in hand it asks once and buys. Never blocks the case.
  Future<void> _useTool(ToolInfo t, {bool confirmed = false, String? on}) async {
    if (_toolBusy) return;
    if (t.used && t.result != null) {
      await _showToolResult(t, t.result!.text);
      return;
    }
    if (!t.usable || !needOnline(context)) return;
    String? suspect;
    if (t.needsSuspect) {
      suspect = on != null && t.suspects!.contains(on) ? on : await _pickSuspect(t);
      if (suspect == null || !mounted) return;
    }
    var buy = !t.hasOne;
    final who = suspect == null ? '' : ' روی ${_case!.suspects.firstWhere((x) => x.id == suspect).name}';
    final ok = confirmed ? true : await confirm(
        context,
        '${t.title}$who',
        '${_toolDoes(t.kind)}\n${_toolNever(t.kind)}\n'
        '${buy ? 'هزینه: ${fa(t.price)} سکه (الان ${fa(_tray?.coins ?? 0)} سکه داری).' : (t.freeAvailable && t.count == 0 ? 'این بار رایگانه.' : 'یکی از ابزارهات مصرف می‌شه.')} '
        'پلاکی کم نمی‌شه و ${(_tray?.night ?? 1) > 1 || _case!.weekly ? 'برای هر شب' : 'برای هر پرونده'} فقط یک بار می‌شه. '
        'اگه چیز تازه‌ای پیدا نشه، چیزی ازت کم نمی‌شه.',
        buy ? 'بخر و استفاده کن' : 'استفاده کن');
    if (!ok || !mounted) return;
    setState(() => _toolBusy = true);
    try {
      final out = await Api.i.useTool(_case!.id, t.kind, suspect: suspect, buy: buy);
      if (!mounted) return;
      setState(() => _tray = out.tray);
      if (out.nothingNew || out.result == null) {
        toast(context, out.text.isNotEmpty ? out.text : 'این بار چیز تازه‌ای پیدا نشد. چیزی ازت کم نشد.');
      } else {
        Sfx.i.play('clue');
        await _showToolResult(t, out.result!.text);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'not_enough_coins') {
        await showNeedCoins(context, e.need, what: 'این ابزار', starter: true);
      } else {
        toast(context, e.code == 'already_used' || e.code == 'no_tool' ? 'وضعیت ابزارها به‌روز شد.' : Api.friendly(e));
        unawaited(_loadTools());
      }
    } catch (e) {
      if (mounted) toast(context, Api.friendly(e));
    } finally {
      if (mounted) setState(() => _toolBusy = false);
    }
  }

  String _toolDoes(String kind) => switch (kind) {
        'magnifier' => 'ذره‌بین یکی از مدارک رو که جزو اصلی حل پرونده نیست علامت می‌زنه.',
        'fingerprint' => 'اثر انگشت‌خوان یه ردِ فیزیکیِ تازه از این مظنون نشون می‌ده؛ مثلاً اثرش روی یه وسیله.',
        'camera' => 'دوربین مخفی یک مشاهده‌ی تازه و بی‌طرف درباره‌ی این مظنون نشون می‌ده.',
        _ => '',
      };

  String _toolNever(String kind) => switch (kind) {
        'fingerprint' => 'حکم گناه یا بی‌گناهی نمی‌ده؛ فقط راهنماست.',
        _ => 'مقصر رو لو نمی‌ده و پرونده رو حل نمی‌کنه.',
      };

  /// What the tools found, pinned on the case so reopening it does not lose it.
  Widget _toolFindings() {
    final pinned = _tray?.pinned ?? const <ToolInfo>[];
    final earlier = _tray?.earlier ?? const <ToolResult>[];
    if (pinned.isEmpty && earlier.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 14),
      for (final t in pinned)
        Container(
          key: ValueKey('tool-finding-${t.kind}'),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: K.clue, borderRadius: BorderRadius.circular(6)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ToolGlyph(t.kind, color: K.ink, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(t.result!.text, style: tBody(14, color: K.ink, w: FontWeight.w700))),
          ]),
        ),
      for (final r in earlier)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: K.clue.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(6)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ToolGlyph(r.kind, color: K.ink, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text('شب قبل: ${r.text}', style: tBody(14, color: K.ink, w: FontWeight.w700))),
          ]),
        ),
    ]);
  }

  /// [confirmed]: the help sheet already showed the price and the plaque tag and the player pressed its button.
  Future<void> _hint({bool confirmed = false}) async {
    final p = _progress!;
    final cost = p.nextHintCost;
    if (cost == null) return;
    if (!needOnline(context)) return;
    final vipFree = (Api.i.profile?.vip ?? false) && p.hints.isEmpty;
    if (!confirmed) {
      final ok = await confirm(context, 'سرنخ ${fa(p.hints.length + 1)} از ${fa(p.hintCosts.length)}',
          '${vipFree ? 'اولین سرنخ برای VIP رایگانه.' : 'این سرنخ ${fa(cost)} سکه هزینه داره.'} '
              '${p.hints.isEmpty ? 'پلاکی کم نمی‌شه.' : 'یه پلاک از امتیازت کم می‌شه.'}',
          'بگیر');
      if (!ok || !mounted) return;
    }
    if (!mounted) return;
    try {
      final (hint, progress) = await Api.i.buyHint(_case!.id);
      if (!mounted) return;
      setState(() => _progress = progress);
      Sfx.i.play('clue');
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          child: StampIn(
            child: Paper(
              color: K.clue,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lightbulb_rounded, color: K.ink, size: 34),
                const SizedBox(height: 8),
                Text(hint, textAlign: TextAlign.center, style: tBody(17, color: K.ink, w: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'not_enough_coins') {
        await showNeedCoins(context, e.need, what: 'این سرنخ', starter: true);
      } else {
        toast(context, Api.friendly(e));
      }
    } catch (e) {
      if (mounted) toast(context, Api.friendly(e));
    }
  }

  // ---- help sheet, nudges, teaching

  String get _startedKey => 'started_${Api.i.playerId}_${widget.caseId}';
  String get _nudgeFlag => 'nudge_${Api.i.playerId}_${widget.caseId}';

  Future<void> _openHelp({String? preselect}) async {
    final p = _progress;
    if (p == null || p.finished) return;
    final vipFree = (Api.i.profile?.vip ?? false) && p.hints.isEmpty;
    final options = buildHelpOptions(p, _tray, vipFree: vipFree);
    final t = _tray;
    final kit = t != null && t.daily && t.enabled ? Api.i.toolKit : null;
    final pick = await showHelpSheet(context,
        options: options, hintsTaken: p.hints.length, coins: Api.i.coins, preselect: preselect, kit: kit);
    if (pick == null || !mounted) return;
    if (pick.id == 'kit') {
      if (kit != null) await _buyKit(kit);
    } else if (pick.isHint) {
      await _hint(confirmed: true);
    } else if (pick.tool != null) {
      await _useTool(pick.tool!, confirmed: true);
    }
  }

  String? _kitReq; // one id per purchase: a retry after a lost answer never pays twice

  /// The kit from the help sheet: ask once, then coins become tools in the bag.
  Future<void> _buyKit(KitOffer k) async {
    if (!needOnline(context)) return;
    final count = k.items.values.fold(0, (a, b) => a + b);
    final ok = await confirm(context, 'کیف کارآگاه', '${fa(count)} ابزار با هم، ${fa(k.price)} سکه (الان ${fa(Api.i.coins)} سکه داری).', 'بخر');
    if (!ok || !mounted) return;
    final rng = Random.secure();
    _kitReq ??= List.generate(16, (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[rng.nextInt(36)]).join();
    try {
      await Api.i.buyKit(_kitReq!);
      _kitReq = null;
      await _loadTools();
      if (mounted) toast(context, 'ابزارها توی کیفتن.');
    } on ApiException catch (e) {
      _kitReq = null;
      if (!mounted) return;
      if (e.code == 'not_enough_coins') {
        await showNeedCoins(context, e.need > 0 ? e.need : k.price, what: 'کیف کارآگاه', starter: true);
      } else {
        toast(context, Api.friendly(e));
      }
    } catch (e) {
      if (mounted) toast(context, Api.friendly(e)); // the same id is sent again next time
    }
  }

  /// What a nudge suggests: the magnifier after a wrong accusation, hint 1 otherwise. Null = nothing worth offering.
  String? _nudgeTarget(String kind) {
    final p = _progress;
    if (p == null || p.finished) return null;
    final t = _tray, m = t?.byKind('magnifier');
    if (kind == 'wrong_accusation' && t != null && t.daily && t.enabled && m != null && m.available && m.usable) return 'magnifier';
    if (p.hints.isEmpty && p.nextHintCost != null) return 'hint1';
    return null;
  }

  /// A small strip above the bottom bar. At most once per case per player, never a dialog, never blocks anything.
  void _maybeNudge(String kind) {
    if (!mounted || _nudge != null || _coach != null || _teach || _intro) return;
    if (Api.i.flag(_nudgeFlag) || _nudgeTarget(kind) == null) return;
    unawaited(Api.i.setFlag(_nudgeFlag));
    setState(() => _nudge = kind);
    unawaited(Api.i.track('help_nudge_shown', {'kind': kind}));
  }

  void _idleCheck() {
    if (!mounted || _intro || _progress == null || _progress!.finished) return;
    final now = CaseClock.i.cards.length + CaseClock.i.asks.length;
    if (now != _activity) {
      _activity = now;
      _lastActive = DateTime.now();
    } else if (DateTime.now().difference(_lastActive) >= const Duration(minutes: 4)) {
      _maybeNudge('idle');
    }
  }

  void _nudgeTapped() {
    final kind = _nudge;
    if (kind == null) return;
    final target = _nudgeTarget(kind);
    unawaited(Api.i.track('help_nudge_tapped', {'kind': kind}));
    setState(() => _nudge = null);
    _openHelp(preselect: target);
  }

  void _nudgeClosed() {
    final kind = _nudge;
    if (kind == null) return;
    unawaited(Api.i.track('help_nudge_closed', {'kind': kind}));
    setState(() => _nudge = null);
  }

  Widget _nudgeStrip() {
    final kind = _nudge!;
    final target = _nudgeTarget(kind);
    final text = switch (kind) {
      'wrong_accusation' => 'اتهام درست نبود. یه مدرک بی‌ربط رو کنار بذار.',
      'half_finished' => 'برگشتی سراغ پرونده. یه سرنخ شاید کمک کنه.',
      _ => 'یه مدت‌ه چیز تازه‌ای ندیدی. کمک می‌خوای؟',
    };
    final tool = target == 'magnifier' ? _tray?.byKind('magnifier') : null;
    final p = _progress!;
    final free = tool != null ? tool.hasOne : (Api.i.profile?.vip ?? false) && p.hints.isEmpty;
    final price = tool?.price ?? p.nextHintCost ?? 0;
    return HelpNudgeStrip(
        text: text,
        kind: tool?.kind,
        title: tool?.title ?? kHintNames.first,
        action: free || price == 0 ? 'رایگان' : '${fa(price)} سکه',
        onTap: _nudgeTapped,
        onClose: _nudgeClosed);
  }

  /// The first case: after about three cards, a spotlight on the help button and the free magnifier (once).
  void _maybeTeach() {
    if (!mounted || _teach || _coach != null || _intro || _seen.length < 3) return;
    final p = _progress, t = _tray, m = t?.byKind('magnifier');
    if (p == null || p.finished || Api.i.flag('help_teach_done')) return;
    if ((Api.i.profile?.casesSolved ?? 0) > 0) return;
    if (t == null || !t.daily || !t.enabled || m == null || !m.available || !m.usable || !m.freeAvailable || m.count > 0) return;
    unawaited(Api.i.setFlag('help_teach_done'));
    setState(() => _teach = true);
  }

  void _teachTry() {
    setState(() => _teach = false);
    final m = _tray?.byKind('magnifier');
    if (m != null) unawaited(_useTool(m, confirmed: true));
  }

  /// Tools in the bag plus the one-time free ones (the number on «کمک»).
  int get _helpBadge {
    final t = _tray;
    if (t == null || !t.daily || !t.enabled) return 0;
    return t.tools.where((x) => x.available && x.usable).fold(0, (a, x) => a + x.count) + freeHelpCount(t);
  }

  Widget _actions(Progress p) {
    final nothing = buildHelpOptions(p, _tray).every((o) => !o.selectable);
    return CaseActions(
        helpKey: _helpKey, accuseKey: _accuseKey, badge: _helpBadge, onHelp: nothing ? null : () => _openHelp(), onAccuse: _accuse);
  }

  Future<void> _accuse() async {
    if (!needOnline(context)) return;
    final t = _tray, m = t?.byKind('magnifier');
    final lastTry = (t != null && t.daily && t.enabled && m != null && m.available && m.usable)
        ? LastTryHelp(
            price: m.price,
            free: m.hasOne,
            onUse: () async {
              await _useTool(m);
              return _tray?.byKind('magnifier')?.used ?? false;
            })
        : null;
    final r = await Navigator.of(context).push<AccuseResult>(MaterialPageRoute(
        builder: (_) => AccuseScreen(caseData: _case!, progress: _progress!, marks: _marks, lastTry: lastTry)));
    if (r == null || !mounted) return;
    if (r.progress != null) setState(() => _progress = r.progress);
    if (r.result != 'solved' && r.result != 'failed') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeNudge('wrong_accusation'));
    }
    if (r.result == 'solved' || r.result == 'failed') {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(caseData: _case!, result: r)));
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_notesInvalid) return const Scaffold(body: SafeArea(child: Center(child: Text('حساب عوض شده؛ پرونده رو دوباره باز کن.'))));
    final c = _case;
    if (c == null) {
      return Scaffold(
        appBar: AppBar(backgroundColor: K.night),
        body: SafeArea(
          child: Center(
            child: _error == null
                ? const CircularProgressIndicator(color: K.brass)
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Api.i.online ? Icons.cloud_off_rounded : Icons.wifi_off_rounded, color: K.textSoft, size: 40),
                      const SizedBox(height: 10),
                      Text(_error!, textAlign: TextAlign.center, style: tBody(15)),
                      const SizedBox(height: 14),
                      if (_lostRow != null)
                        StampButton(
                            key: const ValueKey('case-second-chance'),
                            label: 'فرصت دوباره · ${fa(_lostRow!.unlockCost)} سکه',
                            icon: Icons.replay_rounded,
                            onTap: _secondChance)
                      else
                        StampButton(label: 'دوباره امتحان کن', icon: Icons.refresh_rounded, onTap: _retry),
                    ]),
                  ),
          ),
        ),
      );
    }
    if (_intro) return _introView(c);
    return _investigation(c);
  }

  // ---------------------------------------------------------------- intro

  bool _guessBusy = false;

  /// «شروع تحقیقات»: a case that is new to the player first offers the one-tap «به نظر تو کیه؟» sheet (skippable,
  /// asked once per case on this phone), then the evidence opens.
  Future<void> _startInvestigation() async {
    final c = _case, p = _progress;
    if (_guessBusy) return;
    if (c != null && p != null && !p.finished && p.hints.isEmpty && p.attempts == 0) {
      _guessBusy = true;
      try {
        await askFirstGuess(context, c);
      } catch (e) {
        debugPrint('first guess: $e');
      } finally {
        _guessBusy = false;
      }
    }
    if (mounted) {
      setState(() => _intro = false);
      _lastActive = DateTime.now();
      unawaited(Api.i.setFlag(_startedKey));
    }
  }

  Widget _introView(CaseData c) {
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: AnimatedScene(scene: c.scene, height: double.infinity, dim: 0.55)),
        Positioned(left: -20, right: -20, top: MediaQuery.paddingOf(context).top + 52,
            child: Transform.rotate(angle: -0.05, child: const CrimeTape(height: 22))),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: max(0.0, box.maxHeight - 40)),
                child: IntrinsicHeight(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Align(
                        alignment: Alignment.centerLeft,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: K.text)),
                          const SoundButton(),
                        ]),
                      ),
                      const Spacer(),
                      StampIn(child: Align(alignment: Alignment.centerRight, child: StampMark(c.story != null ? 'فصل ${fa(c.number)}' : c.number == 0 ? 'پرونده‌ی اول' : 'پرونده‌ی شماره‌ی ${fa(c.number)}', size: 22))),
                      const SizedBox(height: 14),
                      FadeSlideIn(delay: const Duration(milliseconds: 300), child: Text(c.title, style: tDisplay(32))),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 500),
                        child: Row(children: [
                          const Icon(Icons.place_rounded, size: 16, color: K.brass),
                          const SizedBox(width: 4),
                          Expanded(child: Text(c.location, style: tBody(14, color: K.textSoft))),
                          DifficultyBar(c.difficulty),
                        ]),
                      ),
                      if (c.category.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Align(alignment: Alignment.centerRight, child: CategoryBadge(c.category)),
                        ),
                      const SizedBox(height: 16),
                      if (c.story != null) ...[
                        FadeSlideIn(delay: const Duration(milliseconds: 600), child: PartnerCard(text: c.story!.intro, dark: false)),
                        const SizedBox(height: 12),
                      ],
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 800),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(12)),
                          child: Typewriter(c.intro, style: tBody(16.5)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      StampButton(label: 'شروع تحقیقات', icon: Icons.search_rounded, onTap: _startInvestigation),
                  ]),
                ),
              ),
            ),
          ),
        ),
        const Positioned.fill(child: CrimeTapeIntro()),
      ]),
    );
  }

  // ---------------------------------------------------------------- investigation

  /// The first time a player ever opens a case: three coach marks (evidence, suspects, accuse).
  /// Players who already solved cases before this version never see it.
  void _maybeTutorial() {
    final p = _progress;
    if (!mounted || p == null || p.finished || Api.i.flag('tutorial_done')) return;
    unawaited(Api.i.setFlag('tutorial_done'));
    if ((Api.i.profile?.casesSolved ?? 0) > 0) return;
    setState(() => _coach = 0);
    _tabs?.animateTo(1);
  }

  void _coachTo(int? step) {
    setState(() => _coach = step);
    if (step == 0) _tabs?.animateTo(1);
    if (step == 1) _tabs?.animateTo(2);
  }

  Widget _investigation(CaseData c) {
    final p = _progress!;
    if (!_coachChecked) {
      _coachChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeTutorial());
    }
    return DefaultTabController(
      length: 3,
      child: Builder(builder: (context) {
        _tabs = DefaultTabController.of(context);
        return Stack(children: [
          _investigationScaffold(c, p),
          if (_coach != null)
            Positioned.fill(
              child: CoachMarks(
                step: _coach!,
                targets: [_evidenceTabKey, _suspectsTabKey, _accuseKey],
                steps: const [
                  ('مدارک رو بخون', 'روی هر مدرک بزن تا کامل بخونیش. دروغ مقصر لای همین‌هاست.'),
                  ('از مظنون‌ها سؤال کن', 'روی هر مظنون بزن، حرفش رو بخون و ازش بازجویی کن.'),
                  ('با مدرک متهم کن', 'وقتی دروغ رو پیدا کردی، مقصر رو انتخاب کن و مدرکی رو نشون بده که دروغش رو ثابت می‌کنه.'),
                ],
                onNext: () => _coachTo(_coach! + 1 < 3 ? _coach! + 1 : null),
                onSkip: () => _coachTo(null),
              ),
            ),
          if (_teach)
            Positioned.fill(
              child: CoachMarks(
                key: const ValueKey('help-teach'),
                step: 0,
                targets: [_helpKey],
                steps: const [('اولین ذره‌بین مهمان ماست', 'یه مدرک بی‌ربط رو برات کنار می‌ذاره تا وقتت تلف نشه. پلاکی کم نمی‌شه.')],
                showCounter: false,
                nextLabel: 'امتحان کن · رایگان',
                skipLabel: 'بعداً',
                onNext: _teachTry,
                onSkip: () => setState(() => _teach = false),
              ),
            ),
        ]);
      }),
    );
  }

  Widget _investigationScaffold(CaseData c, Progress p) {
    return Scaffold(
        // a real bottom bar: the body ends above it, and it keeps clear of the
        // phone's navigation / gesture bar
        bottomNavigationBar: p.finished ? null : _bottomBar(p),
        body: GrainBackground(
          child: SafeArea(
            child: Column(children: [
              _header(c, p),
              const OfflineBanner(margin: EdgeInsets.fromLTRB(14, 4, 14, 8)),
              if (_banner > 0 && isChaptered(c))
                ChapterBanner(text: chapterBannerText(c, _banner), onGo: () => _closeBanner(go: true), onClose: _closeBanner),
              _tabPills(c),
              Expanded(
                child: TabBarView(children: [_storyTab(c, p), _evidenceTab(c), _suspectsTab(c)]),
              ),
            ]),
          ),
        ),
    );
  }

  Widget _tabPills(CaseData c) {
    final tabs = _tabs!;
    final items = <(String, int?, Key?)>[
      ('پرونده', null, null),
      ('مدارک', c.evidence.length, _evidenceTabKey),
      ('مظنون‌ها', c.suspects.length, _suspectsTabKey),
    ];
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
        child: AnimatedBuilder(
          animation: tabs.animation!,
          builder: (_, __) {
            final on = tabs.animation!.value.round();
            return Row(children: [
              for (final (i, item) in items.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: KeyedSubtree(
                    key: item.$3,
                    child: Semantics(
                      button: true,
                      selected: on == i,
                      child: GestureDetector(
                        key: ValueKey('case-tab-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => tabs.animateTo(i),
                        child: Container(
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: on == i ? K.brass : const Color(0xFF26272B), borderRadius: BorderRadius.circular(12)),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(item.$1, style: tBody(13.5, color: on == i ? K.ink : K.text, w: FontWeight.w900).copyWith(height: 1.3)),
                              if (item.$2 != null) ...[
                                const SizedBox(width: 6),
                                Text(fa(item.$2!),
                                    style: tBody(13.5, color: on == i ? K.ink.withValues(alpha: 0.65) : K.textSoft, w: FontWeight.w900)
                                        .copyWith(height: 1.3)),
                              ],
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ]);
          },
        ),
      ),
    );
  }

  Widget _header(CaseData c, Progress p) {
    final number = c.story != null ? 'فصل ${fa(c.number)}' : c.number == 0 ? '' : 'شماره‌ی ${fa(c.number)}';
    // the header stays low: a very large system font is capped here
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 4),
        child: Row(children: [
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              style: IconButton.styleFrom(backgroundColor: K.night2),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_forward_rounded, color: K.text, size: 22),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(c.title, style: tBody(16, w: FontWeight.w900).copyWith(height: 1.3), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text([if (number.isNotEmpty) number, c.location].join(' · '),
                  style: tBody(11.5, color: K.textSoft), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 8),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
            DifficultyBar(c.difficulty, compact: true),
            const SizedBox(height: 4),
            if (p.solved)
              Plaques(count: p.stars, size: 16)
            else if (p.failed)
              Text('این پرونده رو باختی', style: tBody(11.5, color: K.stamp, w: FontWeight.w900))
            else
              Semantics(
                label: '${fa(p.attemptsLeft)} فرصت متهم کردن',
                child: Row(key: const ValueKey('attempt-dots'), mainAxisSize: MainAxisSize.min, children: [
                  for (int i = 0; i < p.attemptsLeft + p.attempts; i++)
                    Container(
                      margin: const EdgeInsetsDirectional.only(start: 4),
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < p.attemptsLeft ? K.stamp : Colors.transparent,
                        border: Border.all(color: i < p.attemptsLeft ? K.stamp : K.textSoft.withValues(alpha: 0.5), width: 1.5),
                      ),
                    ),
                ]),
              ),
          ]),
          const SoundButton(color: K.textSoft),
        ]),
      ),
    );
  }

  /// The scene of the case with one dot for every card (lit = read), filling from the right.
  Widget _sceneBox(CaseData c) {
    final read = {..._seen, ..._pins};
    final seen = c.evidence.where((e) => read.contains(e.id)).length;
    final total = c.evidence.length;
    return Container(
      height: 168,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF111214),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Stack(fit: StackFit.expand, children: [
        AnimatedScene(scene: c.scene, height: 168),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00111214), Color(0xD9111214)], stops: [0.5, 1]),
          ),
        ),
        Positioned(
          right: 12,
          left: 12,
          bottom: 10,
          child: Row(children: [
            Text('مدارک دیده‌شده', style: tBody(12, w: FontWeight.w700)),
            const SizedBox(width: 10),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Semantics(
                    label: '${fa(seen)} از ${fa(total)} مدرک دیده شده',
                    child: Row(key: const ValueKey('seen-dots'), mainAxisSize: MainAxisSize.min, children: [
                      for (int i = 0; i < total; i++)
                        Container(
                          margin: const EdgeInsetsDirectional.only(start: 5),
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: i < seen ? K.brass : const Color(0x59E6E2DA)),
                        ),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _storyTab(CaseData c, Progress p) {
    return ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 24), children: [
      _sceneBox(c),
      const SizedBox(height: 14),
      CastStrip(suspects: c.suspects, onOpen: _openSuspect, talked: {for (final e in _asked.entries) if (e.value.isNotEmpty) e.key}),
      const SizedBox(height: 14),
      Paper(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle(c.weekly && c.chapters.isNotEmpty ? c.chapters.first.title : 'گزارش اولیه'),
          Text(c.intro, style: tBody(16, color: K.ink)),
        ]),
      ),
      for (final ch in c.chapters.skip(1)) ...[
        const SizedBox(height: 12),
        Paper(
          color: K.paperDark,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(ch.title),
            Text(ch.text, style: tBody(15.5, color: K.ink)),
          ]),
        ),
      ],
      if (c.weekly && c.nextChapterAt != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: K.night3, borderRadius: BorderRadius.circular(12),
              border: Border.all(color: K.brass.withValues(alpha: 0.5))),
          child: Row(children: [
            const Icon(Icons.lock_clock_rounded, color: K.brass),
            const SizedBox(width: 8),
            Expanded(
              child: Text(c.twoNights
                  ? 'روز دوم: یه مظنون تازه و مدارک جدید باز می‌شه'
                  : 'فصل ${fa(c.chapters.length + 1)} از ${fa(c.chaptersTotal)} با مدارک تازه باز می‌شه',
                  style: tBody(13.5, w: FontWeight.w700)),
            ),
            Text(faClock(c.nextChapterAt!.difference(DateTime.now()).isNegative
                    ? Duration.zero
                    : c.nextChapterAt!.difference(DateTime.now())),
                style: tDisplay(16, color: K.brass)),
          ]),
        ),
      ],
      if (c.twoNights && c.night1 != null) ...[
        const SizedBox(height: 12),
        _night1Card(c, p),
      ],
      if (p.hints.isNotEmpty) ...[
        const SizedBox(height: 14),
        for (int i = 0; i < p.hints.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: K.clue, borderRadius: BorderRadius.circular(6)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.lightbulb_rounded, color: K.ink, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('سرنخ ${fa(i + 1)}: ${p.hints[i]}', style: tBody(14, color: K.ink, w: FontWeight.w700))),
            ]),
          ),
      ],
      _toolFindings(),
      if (p.finished && c.explanation != null) ...[
        const SizedBox(height: 14),
        _solutionBox(c),
        const SizedBox(height: 14),
        GuessStatsCard(key: ValueKey('stats-${c.id}'), caseData: c),
        const SizedBox(height: 12),
        RateCard(key: ValueKey('rate-${c.id}'), caseId: c.id, title: c.title),
      ] else if (p.failed && c.explanation == null) ...[
        // lost, and the answer is still secret (anti-cheat): wait for it, it shows here by itself
        const SizedBox(height: 14),
        Paper(
          child: Center(
            child: p.answerAt != null
                ? AnswerCountdown(at: p.answerAt!, onDone: _load)
                : Text('پاسخ به‌زودی منتشر می‌شه', style: tBody(15, color: K.ink, w: FontWeight.w900)),
          ),
        ),
      ] else ...[
        const SizedBox(height: 14),
        Text('چطور حل کنم؟', style: tDisplay(16)),
        const SizedBox(height: 4),
        Text('مدارک رو بخون و از مظنون‌ها سؤال کن. مقصر درباره‌ی چیزی دروغ گفته. '
            'وقتی پیداش کردی، متهمش کن و مدرکی رو نشون بده که دروغش رو ثابت می‌کنه. '
            'اتهام اشتباه و سرنخ دوم و سوم، پلاک‌هات رو کم می‌کنه.', style: tBody(14, color: K.textSoft)),
      ],
    ]);
  }

  /// Weekend format 3, night 1: «کی دروغ می‌گه؟». One try, a small reward; the answer comes with the card that proves it.
  Widget _night1Card(CaseData c, Progress p) {
    final n = c.night1!;
    final a = p.night1;
    final canAnswer = n.open && a == null && !p.finished && Api.i.online;
    return Paper(
      color: K.paperDark,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.nightlight_round, color: K.stamp, size: 20),
          const SizedBox(width: 6),
          Expanded(child: Text('روز اول · ${n.question}', style: tDisplay(17, color: K.ink))),
          if (a != null && a.ok)
            Text('+${fa(a.reward)} سکه', style: tBody(13, color: K.stamp, w: FontWeight.w900)),
        ]),
        const SizedBox(height: 6),
        if (a == null && n.open)
          Text('یکی از مظنون‌ها توی حرفش با یکی از مدارک امشب نمی‌خونه. فقط یک بار می‌تونی جواب بدی؛ جواب درست ${fa(n.reward)} سکه‌ست. '
              'ربطی به متهم‌کردن اصلی نداره و فرصت اتهامت رو کم نمی‌کنه.', style: tBody(13.5, color: K.ink))
        else if (a == null)
          Text('وقتش گذشت؛ روز دوم شروع شده.', style: tBody(13.5, color: K.inkSoft))
        else ...[
          Text(a.ok ? 'درست گفتی!' : 'این بار نشد.', style: tBody(14.5, color: a.ok ? K.ok : K.stamp, w: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('دروغگو: ${c.suspect(a.liar).name}. مدرک: ${c.evidenceById(a.card)?.title ?? a.card}.',
              style: tBody(13.5, color: K.ink, w: FontWeight.w700)),
          Text(a.explanation, style: tBody(13.5, color: K.ink)),
        ],
        if (canAnswer) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in c.suspects.where((s) => !s.isNewcomer))
              ActionChip(
                key: ValueKey('liar-${s.id}'),
                label: Text(s.name, style: tBody(13, color: K.ink, w: FontWeight.w700)),
                backgroundColor: K.paper,
                onPressed: () => _answerLiar(c, s),
              ),
          ]),
        ],
      ]),
    );
  }

  Future<void> _answerLiar(CaseData c, Suspect s) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: K.night,
          title: Text('مطمئنی؟', style: tDisplay(18)),
          content: Text('فقط یک بار می‌تونی جواب بدی. «${s.name}» دروغ می‌گه؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('نه، صبر کن')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('آره، همینه')),
          ],
        ),
      ),
    );
    if (sure != true || !mounted) return;
    try {
      final r = await Api.i.answerLiar(c.id, s.id);
      if (!mounted) return;
      setState(() => _progress = r.progress ?? _progress);
      toast(context, r.ok ? 'آفرین! ${fa(r.reward)} سکه اضافه شد.' : 'این بار نشد؛ جواب درست رو پایین ببین.');
    } catch (e) {
      if (mounted) toast(context, Api.friendly(e));
    }
  }

  Widget _solutionBox(CaseData c) {
    final culprit = c.culprit == null ? null : c.suspect(c.culprit!);
    return Paper(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (culprit != null) AnimatedSuspect(avatar: culprit.avatar, size: 64, mood: Mood.sad),
          const SizedBox(width: 10),
          Expanded(child: Text('مقصر: ${culprit?.name ?? ''}', style: tDisplay(19, color: K.stamp))),
        ]),
        const SizedBox(height: 8),
        Text(c.explanation ?? '', style: tBody(15.5, color: K.ink)),
        if (c.proof.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('مدرک کلیدی: ${c.proof.map((id) => c.evidenceById(id)?.title ?? id).join('، ')}',
              style: tBody(13, color: K.inkSoft, w: FontWeight.w700)),
        ],
      ]),
    );
  }

  /// Small portrait chips for the suspects an evidence card names; a tap opens a quick peek.
  List<Widget> _namedChips(CaseData c, Evidence e) {
    final named = suspectsNamedIn('${e.title} ${e.text}', c.suspects);
    if (named.isEmpty) return const [];
    return [
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final s in named)
          SuspectChip(suspect: s, onTap: () => showSuspectPeek(context, s, onFull: () => _openSuspect(s))),
      ]),
      const SizedBox(height: 4),
    ];
  }

  /// A tap unfolds a card in place (and marks it read); the pin is its own button inside.
  void _tapEvidence(CaseData c, Evidence e, ChapterSeen seen) {
    Sfx.i.play('paper', volume: 0.4);
    setState(() {
      _open.contains(e.id) ? _open.remove(e.id) : _open.add(e.id);
      _seen.add(e.id);
    });
    CaseClock.i.card(e.id);
    _saveNotes();
    _maybeTeach();
    if (isChaptered(c)) {
      unawaited(seen.markEvidence(e.id));
      _chSeen ??= seen;
      setState(() {});
      _updateBanner();
    }
  }

  Widget _evidenceTab(CaseData c) {
    final chaptered = isChaptered(c);
    final seen = _chSeen ?? ChapterSeen(c.id);
    final all = chapterEvidence(c); // a nightly case: exactly c.evidence
    final shown = chaptered && _chFilter != null ? [for (final e in all) if (e.chapter == _chFilter) e] : all;
    final fresh = {for (final e in newEvidence(c, seen)) e.id};
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
      itemCount: shown.length + 1 + (chaptered && shown.isEmpty ? 1 : 0),
      itemBuilder: (_, j) {
        if (j == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (chaptered)
              ChapterFilterRow(
                  chapters: openChapters(c), selected: _chFilter, newCounts: newCardsByChapter(c, seen),
                  onSelect: (n) => setState(() => _chFilter = n)),
            ClaimNotesPanel(caseData: c, links: _claimLinks, onAdd: () => _editClaim(),
              onEdit: (link) => _editClaim(existing: link), onRemove: _removeClaim),
            const SizedBox(height: 8),
          ]);
        }
        if (shown.isEmpty) {
          return Padding(
            key: const ValueKey('chap-empty'),
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Text('این فصل مدرک تازه‌ای نداره', textAlign: TextAlign.center, style: tBody(14, color: K.textSoft)),
          );
        }
        final e = shown[j - 1];
        final i = max(0, c.evidence.indexOf(e));
        return FadeSlideIn(delay: Duration(milliseconds: 40 * i), child: _evidenceCard(c, e, seen, chaptered, fresh.contains(e.id)));
      },
    );
  }

  Widget _evidenceCard(CaseData c, Evidence e, ChapterSeen seen, bool chaptered, bool isNew) {
    final proof = (_progress?.finished ?? false) && c.proof.contains(e.id);
    final pinned = _pins.contains(e.id);
    final irrelevant = _tray?.irrelevantCards.contains(e.id) ?? false;
    final open = _open.contains(e.id) || proof;
    final unread = !_seen.contains(e.id) && !pinned && !irrelevant;
    final card = Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: proof ? K.clue : K.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pinned ? K.stamp : Colors.transparent, width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _tapEvidence(c, e, seen),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(color: K.ink, shape: BoxShape.circle),
                child: Icon(evidenceIcon(e.type), color: K.brass, size: 19, semanticLabel: evidenceType(e.type)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (chaptered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Wrap(spacing: 6, runSpacing: 4, children: [
                        KeyedSubtree(key: ValueKey('chap-e-${e.id}'), child: ChapterBadge(e.chapter)),
                        if (isNew) NewTag('تازه', key: ValueKey('new-e-${e.id}')),
                      ]),
                    ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 16),
                    child: Text(e.title,
                        style: tBody(14, color: K.ink, w: FontWeight.w900)
                            .copyWith(decoration: irrelevant ? TextDecoration.lineThrough : null)),
                  ),
                  const SizedBox(height: 2),
                  Text(e.text,
                      maxLines: open ? null : 2,
                      overflow: open ? null : TextOverflow.ellipsis,
                      style: tBody(open ? 14 : 12.5, color: open ? K.ink : K.inkSoft).copyWith(height: 1.75)),
                  if (open) ...[
                    ..._namedChips(c, e),
                    Wrap(spacing: 4, children: [
                      TextButton.icon(
                          onPressed: () => _editClaim(evidence: e.id),
                          icon: const Icon(Icons.add_link_rounded, size: 18, color: K.stamp),
                          label: Text('پیوند به حرف مظنون', style: tBody(12.5, color: K.stamp))),
                      TextButton.icon(
                          key: ValueKey('pin-${e.id}'),
                          onPressed: () {
                            setState(() => pinned ? _pins.remove(e.id) : _pins.add(e.id));
                            _saveNotes();
                          },
                          icon: Icon(pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, size: 18, color: K.stamp),
                          label: Text(pinned ? 'نشان‌شده' : 'نشان کن', style: tBody(12.5, color: K.stamp))),
                    ]),
                  ],
                  if (proof) Text('مدرک کلیدی', style: tBody(12, color: K.stamp, w: FontWeight.w900)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
    return Stack(children: [
      // the magnifier's «بی‌ربط»: the card goes grey and its title is struck out
      if (irrelevant) Opacity(opacity: 0.6, child: ColorFiltered(colorFilter: SuspectRing.grey, child: card)) else card,
      if (irrelevant)
        Positioned(
          top: 10,
          left: 10,
          child: Semantics(
            label: 'بی‌ربط',
            child: Container(
              key: ValueKey('irrelevant-${e.id}'),
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: K.ink, shape: BoxShape.circle),
              child: const ToolGlyph('magnifier', size: 14),
            ),
          ),
        )
      else if (unread)
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            key: ValueKey('unread-${e.id}'),
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: K.brass, shape: BoxShape.circle, boxShadow: [BoxShadow(color: K.brass.withValues(alpha: 0.8), blurRadius: 10)]),
          ),
        ),
    ]);
  }

  /// The full suspect sheet (interrogation); used by the Suspects tab, the cast strip and the chips.
  Future<void> _openSuspect(Suspect s) async {
    unawaited(Api.i.markSeen(widget.caseId, s.id));
    final caseNow = _case;
    if (caseNow != null && isChaptered(caseNow)) {
      final seen = _chSeen ??= ChapterSeen(widget.caseId);
      unawaited(seen.markSuspect(s.id));
      if (mounted) setState(() {});
      _updateBanner();
    }
    void keep(SuspectMark m) {
      _marks[s.id] = m; // saved at once: closing the sheet any way must not lose it
      _saveNotes();
      if (mounted) setState(() {});
    }

    final c = _case;
    final p = _progress;
    final show = (c != null && p != null && c.weekly && c.twoPart && !p.finished && Api.i.online)
        ? WeekendShow(
            caseId: widget.caseId,
            evidence: c.evidence,
            shows: p.shows,
            left: p.showsLeft,
            onProgress: (np) {
              if (mounted) setState(() => _progress = np);
            })
        : null;
    final playing = p != null && !p.finished;
    final m = await showSuspect(context, s, _marks[s.id] ?? SuspectMark.none,
        onMark: keep,
        weekend: show,
        findings: _findingsFor(s.id),
        asked: _asked[s.id] ?? const <int>{},
        onAsked: (i) {
          (_asked[s.id] ??= <int>{}).add(i);
          _saveNotes();
          if (mounted) setState(() {});
        },
        tools: playing ? _toolsFor(s.id) : const [],
        onTool: (kind) async {
          final t = _tray?.byKind(kind);
          if (t != null) await _useTool(t, on: s.id);
          return (_findingsFor(s.id), _toolsFor(s.id));
        },
        helpBadge: _helpBadge,
        onHelp: playing ? () => _openHelp() : null,
        onAccuse: playing ? () => _accuse() : null,
        onLinkClaim: (suspect, question) => _editClaim(claim: ClaimChoice(suspect,
          question < 0 ? null : suspect.questions[question]).key));
    if (m != null && mounted) keep(m);
  }

  List<SuspectFinding> _findingsFor(String id) => [
        for (final t in _tray?.pinned ?? const <ToolInfo>[])
          if (t.result != null && t.result!.suspect == id) SuspectFinding(t.kind, t.result!.text),
        for (final r in _tray?.earlier ?? const <ToolResult>[])
          if (r.suspect == id) SuspectFinding(r.kind, r.text),
      ];

  /// The tools that can still look at this suspect.
  List<SheetTool> _toolsFor(String id) {
    final t = _tray;
    if (t == null || !t.daily || !t.enabled) return const [];
    return [
      for (final x in t.tools)
        if (x.available && x.usable && x.needsSuspect && x.suspects!.contains(id))
          SheetTool(x.kind, x.title, price: x.price, count: x.count, free: x.freeAvailable && x.count == 0),
    ];
  }

  Widget _suspectsTab(CaseData c) {
    final chaptered = isChaptered(c);
    final seen = _chSeen ?? ChapterSeen(c.id);
    final fresh = {for (final s in newSuspects(c, seen)) s.id};
    final list = chaptered ? newSuspectsFirst(chapterSuspects(c), c, seen) : c.suspects;
    final header = chaptered && fresh.isNotEmpty ? 1 : 0;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
      itemCount: (list.length + 1) ~/ 2 + header,
      itemBuilder: (_, k) {
        if (header == 1 && k == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('${fa(fresh.length)} مظنون تازه', key: const ValueKey('sus-new-header'), style: tBody(13.5, color: K.stamp, w: FontWeight.w900)),
          );
        }
        final row = k - header;
        return FadeSlideIn(
          delay: Duration(milliseconds: 60 * row),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: _suspectCard(c, list[row * 2], fresh.contains(list[row * 2].id))),
                const SizedBox(width: 10),
                Expanded(
                  child: row * 2 + 1 < list.length
                      ? _suspectCard(c, list[row * 2 + 1], fresh.contains(list[row * 2 + 1].id))
                      : const SizedBox.shrink(),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _suspectCard(CaseData c, Suspect s, bool isNew) {
    final mark = _marks[s.id] ?? SuspectMark.none;
    final culprit = (_progress?.finished ?? false) && c.culprit == s.id;
    final asked = _asked[s.id] ?? const <int>{};
    final ring = culprit ? K.stamp : mark == SuspectMark.suspicious ? K.brass : mark == SuspectMark.innocent ? K.ok : null;
    return GestureDetector(
      onTap: () => _openSuspect(s),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
        decoration: BoxDecoration(
          color: K.night2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: culprit ? K.stamp : isNew ? K.brass : ring ?? const Color(0xFF2B2D31), width: culprit || isNew ? 2 : 1),
        ),
        child: Column(children: [
          if (isNew)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: NewTag('مظنون تازه · فصل ${fa(suspectChapter(s))}', key: ValueKey('new-s-${s.id}'), onDark: true),
            ),
          SuspectRing(
              lit: asked.isNotEmpty || culprit,
              color: ring,
              width: 2.5,
              child: SuspectPortrait(s.avatar, size: 68, circle: true)),
          const SizedBox(height: 6),
          Text(s.name, textAlign: TextAlign.center, style: tBody(14, w: FontWeight.w900).copyWith(height: 1.4)),
          const SizedBox(height: 2),
          Text(s.role.isNotEmpty ? s.role : s.intro,
              maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: tBody(11.5, color: K.textSoft).copyWith(height: 1.5)),
          const Spacer(),
          const SizedBox(height: 6),
          Semantics(
            label: '${fa(asked.length)} از ${fa(s.questions.length)} سؤال پرسیده شده',
            child: Wrap(spacing: 5, children: [
              for (int i = 0; i < s.questions.length; i++)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: i < asked.length ? K.brass : const Color(0xFF3A3C41)),
                ),
            ]),
          ),
          if (culprit || mark != SuspectMark.none) ...[
            const SizedBox(height: 4),
            Text(culprit ? 'مقصر' : mark == SuspectMark.suspicious ? 'مشکوک' : 'بی‌گناه',
                style: tBody(11.5, color: ring ?? K.textSoft, w: FontWeight.w900)),
          ],
        ]),
      ),
    );
  }

  Widget _bottomBar(Progress p) {
    return Container(
      color: K.night,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_nudge != null) _nudgeStrip(),
            _actions(p),
          ]),
        ),
      ),
    );
  }
}
