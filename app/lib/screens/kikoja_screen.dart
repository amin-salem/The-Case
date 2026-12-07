import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/api.dart';
import '../theme.dart';
import '../widgets/guide_tour.dart' show kKikojaGuideSeen;

/// «کی کجا؟» (Amin, 25 Nov 2026): the small deduction game. The game itself is one page shipped with the app
/// (assets/kikoja/index.html); it never knows an answer. Everything that earns something (today's puzzle, hints, the
/// accusation, coins) is asked from the server through this screen: the page posts `{id, op, body}` on the `KK` channel
/// and this screen answers with `window.__kkReply(id, {ok, data | error})`.
///
/// One screen per level (`easy`, `medium`, `hard`). It closes with `'next'` when the player asks for the next level.
class KikojaScreen extends StatefulWidget {
  const KikojaScreen({super.key, required this.level, this.back = 0});
  final String level;

  /// 0 = today's puzzle, 1.. = a day of the archive.
  final int back;

  @override
  State<KikojaScreen> createState() => _KikojaScreenState();
}

class _KikojaScreenState extends State<KikojaScreen> with WidgetsBindingObserver {
  late final WebViewController _web;

  // Leaving a puzzle and coming back must not reset its clock: the seconds of earlier visits are kept on this phone (the last few
  // puzzles only) and added to the time the page reports.
  static const _kSecs = 'kikoja_secs', _keepSecs = 12;
  final _visit = Stopwatch();
  String _timed = ''; // the unsolved puzzle being timed
  int _before = 0;

  Future<Map<String, dynamic>> _savedSecs(SharedPreferences p) async {
    try {
      return (jsonDecode(p.getString(_kSecs) ?? '{}') as Map).cast<String, dynamic>();
    } catch (_) {
      return {};
    }
  }

  Future<int> _startClock(Map<String, dynamic> state) async {
    final run = (state['run'] as Map?) ?? const {};
    if (state['puzzle'] == null || run['solved'] == true) return 0;
    _timed = '${state['id']}';
    try {
      _before = ((await _savedSecs(await SharedPreferences.getInstance()))[_timed] as num?)?.toInt() ?? 0;
    } catch (_) {}
    _visit
      ..reset()
      ..start();
    return _before;
  }

  Future<void> _saveClock() async {
    final id = _timed, secs = _before + _visit.elapsed.inSeconds;
    if (id.isEmpty) return;
    try {
      final p = await SharedPreferences.getInstance();
      final all = await _savedSecs(p);
      all.remove(id);
      all[id] = secs;
      while (all.length > _keepSecs) {
        all.remove(all.keys.first);
      }
      await p.setString(_kSecs, jsonEncode(all));
    } catch (e) {
      debugPrint('kikoja clock: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _saveClock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveClock();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(K.night)
      ..setNavigationDelegate(NavigationDelegate(
        // the page is local: nothing else may load inside it
        onNavigationRequest: (r) => r.url.startsWith('file:') || r.url.startsWith('about:') || r.url.startsWith('data:')
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
      ))
      ..addJavaScriptChannel('KK', onMessageReceived: (m) => _onMessage(m.message))
      ..loadFlutterAsset('assets/kikoja/index.html');
  }

  static const _kGuide = kKikojaGuideSeen;

  Future<bool> _guideSeen() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(_kGuide) ?? false;
    } catch (_) {
      return true; // without storage it would show on every puzzle
    }
  }

  Future<void> _reply(int id, bool ok, Object? payload) async {
    if (id == 0 || !mounted) return;
    final body = jsonEncode(ok ? {'ok': true, 'data': payload} : {'ok': false, 'error': payload});
    try {
      await _web.runJavaScript('window.__kkReply($id, $body)');
    } catch (e) {
      debugPrint('kikoja reply: $e');
    }
  }

  Future<void> _onMessage(String raw) async {
    int id = 0;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      id = (m['id'] as num?)?.toInt() ?? 0;
      final body = (m['body'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
      switch (m['op']) {
        case 'close':
          if (mounted) Navigator.of(context).pop(body['next'] == true ? 'next' : null);
          return;
        case 'share':
          final text = '${body['text'] ?? ''}'.trim();
          if (text.isNotEmpty) await SharePlus.instance.share(ShareParams(text: text.length > 400 ? text.substring(0, 400) : text));
          await _reply(id, true, const <String, dynamic>{});
          return;
        case 'state':
          final s = await Api.i.kikojaLevel(widget.level, back: widget.back);
          if (widget.back == 0) {
            final today = await Api.i.kikojaToday();
            if (today != null) s['levels'] = today['levels'];
          } else {
            final arc = await Api.i.kikojaArchive();
            final days = ((arc?['days'] as List?) ?? const []).cast<Map>();
            final day = days.where((d) => d['back'] == widget.back).firstOrNull;
            if (day != null) s['levels'] = day['levels'];
          }
          s['guide'] = !await _guideSeen(); // the three-step guide, once on this phone
          s['elapsed'] = await _startClock(s);
          await _reply(id, true, s);
          return;
        case 'guide_done':
          try {
            await (await SharedPreferences.getInstance()).setBool(_kGuide, true);
          } catch (e) {
            debugPrint('kikoja guide: $e');
          }
          await _reply(id, true, const <String, dynamic>{});
          return;
        case 'seen':
          final what = '${body['what']}';
          if (what == 'guide' || what == 'find') await Api.i.kikojaSeen(widget.level, what, back: widget.back);
          await _reply(id, true, const <String, dynamic>{});
          return;
        case 'hint':
        case 'accuse':
        case 'reopen':
          final r = await Api.i.kikojaAction(widget.level, '${m['op']}', body, back: widget.back);
          if (r['solved'] == true) _timed = ''; // done: nothing to keep
          await _reply(id, true, r);
          return;
        default:
          await _reply(id, false, 'bad_op');
      }
    } on ApiException catch (e) {
      await _reply(id, false, e.code);
    } catch (e) {
      debugPrint('kikoja: $e');
      await _reply(id, false, 'error');
    }
  }

  /// The page's own history (intro, game, result...) goes back first; the screen closes from its home.
  Future<void> _back() async {
    bool handled = false;
    try {
      final r = await _web.runJavaScriptReturningResult('window.__kkBack ? window.__kkBack() : false');
      handled = '$r' == 'true';
    } catch (_) {}
    if (!handled && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: K.night,
        body: SafeArea(child: WebViewWidget(controller: _web)),
      ),
    );
  }
}
