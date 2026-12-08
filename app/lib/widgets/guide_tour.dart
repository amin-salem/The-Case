import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/guide_topics.dart';
import '../data/whats_new.dart';
import '../screens/main_shell.dart';
import '../screens/welcome_screen.dart';
import '../services/api.dart';
import '../services/whats_new.dart';
import 'coach_marks.dart';

/// The parts of the home screen and the bottom bar a guide note can light up.
final Map<GuideTarget, GlobalKey> guideKeys = {for (final t in GuideTarget.values) t: GlobalKey(debugLabel: 'guide-${t.name}')};

/// Is what this text talks about really there for this detective?
bool guideReady(GuideNeeds n) => switch (n) {
      GuideNeeds.nothing => true,
      GuideNeeds.kikoja => Api.i.kikojaOn,
      GuideNeeds.friends => Api.i.friendsOn,
      GuideNeeds.kikojaFriends => Api.i.kikojaOn && Api.i.friendsOn,
    };

/// Plays the notes one after another over the current screen. «رد کردن» (or the back button) leaves at any step.
/// [fresh]: the «تازه» tag and the ring of a new feature. [dots]: per step, its place and the length of its topic (the dots count
/// one topic, not the whole guide).
Future<void> showGuideTour(BuildContext context, List<GuideStep> steps,
    {bool fresh = false, void Function(int step)? onShown, List<(int, int)>? dots}) async {
  if (steps.isEmpty) return;
  await Navigator.of(context).push<void>(PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, __, ___) => _GuideTour(steps: steps, fresh: fresh, onShown: onShown, dots: dots),
    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
  ));
}

class _GuideTour extends StatefulWidget {
  const _GuideTour({required this.steps, required this.fresh, this.onShown, this.dots});
  final List<GuideStep> steps;
  final List<(int, int)>? dots;
  final bool fresh;
  final void Function(int step)? onShown;

  @override
  State<_GuideTour> createState() => _GuideTourState();
}

class _GuideTourState extends State<_GuideTour> {
  static final _none = GlobalKey(debugLabel: 'guide-none'); // another tab is open: the note stands alone
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _show();
  }

  void _show() {
    widget.onShown?.call(_step);
    final target = guideKeys[widget.steps[_step].target]?.currentContext;
    if (target != null && MainShell.tab.value == MainShell.home && Scrollable.maybeOf(target) != null) {
      unawaited(Scrollable.ensureVisible(target, alignment: 0.2, duration: const Duration(milliseconds: 200)));
    }
  }

  void _next() {
    if (_step == widget.steps.length - 1) return Navigator.of(context).pop();
    setState(() => _step++);
    _show();
  }

  @override
  Widget build(BuildContext context) {
    final home = MainShell.tab.value == MainShell.home;
    return CoachMarks(
      key: const ValueKey('guide-tour'),
      paperNote: true,
      fresh: widget.fresh,
      step: _step,
      targets: [for (final s in widget.steps) home ? guideKeys[s.target]! : _none],
      steps: [for (final s in widget.steps) (s.title, s.body)],
      dots: widget.dots,
      nextLabel: widget.fresh ? 'فهمیدم' : null,
      skipLabel: 'رد کردن',
      showCounter: !widget.fresh,
      onNext: _next,
      onSkip: () => Navigator.of(context).pop(),
    );
  }
}

const _kikojaTour = 'tour_kikoja';

Future<void> _play(BuildContext context, List<GuideTopic> topics) {
  final steps = [for (final t in topics) for (final s in t.steps) (t.id, s)];
  final dots = [for (final t in topics) for (var i = 0; i < t.steps.length; i++) (i, t.steps.length)];
  return showGuideTour(context, [for (final s in steps) s.$2], dots: dots, onShown: (i) {
    if (steps[i].$1 == 'kikoja') Api.i.setFlag(_kikojaTour); // he saw it here: no second time when he opens the game
  });
}

/// The welcome page, then the notes he chose. The first launch shows the few group rows; Settings → «راهنما» ([replay]) lists every
/// topic, so any one of them can be seen again at any time.
Future<void> openWelcome(BuildContext context, {bool replay = false}) async {
  final nav = Navigator.of(context);
  final topics = await nav.push<List<GuideTopic>>(MaterialPageRoute(builder: (_) => WelcomeScreen(replay: replay)));
  if (topics == null || topics.isEmpty || !nav.mounted) return;
  nav.popUntil((r) => r.isFirst);
  MainShell.tab.value = MainShell.home;
  await Future<void>.delayed(const Duration(milliseconds: 350)); // the home screen is back in place
  if (nav.mounted) await _play(nav.context, topics);
}

/// The first launch of a new install, once.
Future<void> maybeShowWelcome(BuildContext context) async {
  if (Api.i.flag('intro_done')) return;
  await Api.i.setFlag('intro_done');
  if (context.mounted) await openWelcome(context);
}

/// The first time a detective opens «کی کجا؟», once. Who already played it (the page's own guide was seen) is left alone.
Future<void> maybeShowKikojaTour(BuildContext context, String level, {int back = 0}) async {
  if (Api.i.flag(_kikojaTour)) return;
  await Api.i.setFlag(_kikojaTour);
  try {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(kKikojaGuideSeen) ?? false) return;
    await p.setBool(kKikojaGuideSeen, true); // one guide, not two in a row
  } catch (e) {
    debugPrint('kikoja tour: $e');
    return;
  }
  if (!context.mounted) return;
  unawaited(Api.i.kikojaSeen(level, 'guide', back: back));
  await showGuideTour(context, kGuideTopics.firstWhere((t) => t.id == 'kikoja').steps);
}

/// The shared-preferences key of the game page's own three-step guide.
const kKikojaGuideSeen = 'kikoja_guide_seen';

/// After an update: one note per new feature that is really on, each only once on this phone.
Future<void> showNewFeatures(BuildContext context) async {
  final due = [for (final f in WhatsNew.i.unseenFeatures) if (guideReady(f.needs)) f];
  await showGuideTour(context, [for (final f in due) f.step], fresh: true, onShown: (i) => WhatsNew.i.featureSeen(due[i].id));
}

/// Something new to show right now?
bool get newFeaturesDue => WhatsNew.i.unseenFeatures.any((NewFeature f) => guideReady(f.needs));
