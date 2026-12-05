import 'account_sheets.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/album.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../services/haptics.dart';
import '../services/sound.dart';
import '../theme.dart';
import '../widgets/album_strip.dart';
import '../widgets/character.dart';
import '../widgets/compare_card.dart';
import '../widgets/gift_card.dart';
import '../widgets/engagement.dart';
import '../widgets/first_guess.dart';
import '../widgets/fx.dart';
import '../widgets/lost_view.dart';
import '../widgets/mistakes_card.dart';
import '../widgets/partner_card.dart';
import '../widgets/rate_card.dart';
import '../widgets/scene.dart';
import '../widgets/typewriter.dart';
import 'album_screen.dart';
import '../services/starter_offer.dart';
import '../widgets/next_case_card.dart';
import '../widgets/starter_sheet.dart';
import 'archive_screen.dart';
import 'comments_screen.dart';
import 'dialogs.dart';
import 'main_shell.dart';
import 'leaderboard_screen.dart';

/// The big moment: stamp, stars, one row of rewards, the culprit, what others thought, share.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.caseData, required this.result});
  final CaseData caseData;
  final AccuseResult result;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  CaseData get caseData => widget.caseData;
  AccuseResult get result => widget.result;
  bool get solved => result.result == 'solved';

  Album? _album; // the album after this solve (null: offline / old server / not solved)
  FirstGuess? _guess; // the first guess given before the evidence (null: none / offline / old server)
  CasesList? _cases; // for the suggested next case and tomorrow's opening time (null: offline)

  @override
  void initState() {
    super.initState();
    Api.i.firstGuess(caseData.id).then((g) {
      if (mounted) setState(() => _guess = g);
    });
    if (solved) {
      Api.i.cases().then((c) {
        if (mounted) setState(() => _cases = c);
      }).catchError((Object e) => debugPrint('cases: $e'));
      Api.i.album().then((a) {
        if (mounted) setState(() => _album = a);
      }).catchError((Object e) => debugPrint('album: $e'));
    }
    // stamp, then the verdict music
    Sfx.i.duck();
    Future<void>.delayed(const Duration(milliseconds: 200), () => Sfx.i.play('stamp', volume: 0.8)); // «صدا» off = Sfx muted
    // «لحظه‌ی مهر»: one short tap when the stamp lands on the file («لرزش» off = nothing)
    Future<void>.delayed(const Duration(milliseconds: 520), () {
      if (mounted) Haptics.i.stamp();
    });
    Future<void>.delayed(const Duration(milliseconds: 700), () => Sfx.i.play(solved ? 'win' : 'lose'));
    if (solved) Future<void>.delayed(const Duration(milliseconds: 1800), () => Sfx.i.play('music_result', volume: 0.55));
    Future<void>.delayed(const Duration(milliseconds: 4500), Sfx.i.unduck);
    if (result.streakMilestone != null || result.badge != null) {
      Future<void>.delayed(const Duration(milliseconds: 2600), () => Sfx.i.play('clue', volume: 0.7));
    }
  }

  bool _more = false; // the full explanation
  bool _promptsStarted = false, _promptBusy = false, _manualRating = false;

  Future<void> _finishedReading() async {
    if (_promptsStarted || !solved) return;
    final account = Api.i.account;
    bool active() => mounted && Api.i.account == account && ModalRoute.of(context)?.isCurrent == true;
    if (!active()) return;
    setState(() { _promptsStarted = true; _promptBusy = true; });
    try {
      await offerSecure(context, afterSolve: true, canOffer: active);
      if (!mounted || !active() || _manualRating) return;
      await maybeShowRateSheet(context, caseData.id, caseData.title,
          canOffer: () => active() && !_manualRating);
      // the very first solve of this account: the calm moment for the starter pack (twice at most, one tap closes)
      if (mounted && active() && (Api.i.profile?.casesSolved ?? 0) == 1 && result.story == null) {
        await maybeShowStarterSheet(context, StarterMoment.firstSolve);
      }
    } finally {
      if (mounted) setState(() => _promptBusy = false);
    }
  }

  bool _later = false; // «بعداً» on the closed-case moment: show the rest of the result

  @override
  Widget build(BuildContext context) {
    // a case that just closed with its answer still hidden: first the second chance, alone on the screen
    if (!solved && result.story == null && result.culprit == null && !_later) {
      return LostView(caseId: caseData.id, onLater: () => setState(() => _later = true));
    }
    final culprit = result.culprit == null ? null : caseData.suspect(result.culprit!);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: AnimatedScene(scene: caseData.scene, height: double.infinity, dim: 0.7)),
        if (solved) const Positioned.fill(child: Confetti()),
        SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 24, 18, 24), children: [
            Center(
              child: StampIn(
                delay: const Duration(milliseconds: 250),
                drop: true,
                child: StampMark(solved ? 'حل شد' : 'پرونده رو باختی', size: 40, color: solved ? K.brass : K.stamp),
              ),
            ),
            const SizedBox(height: 18),
            if (solved) ...[
              Center(child: StampIn(delay: const Duration(milliseconds: 700), child: Plaques(count: result.stars, size: 36))),
              const SizedBox(height: 10),
              FadeSlideIn(delay: const Duration(milliseconds: 1000), child: _rewards()),
              if (result.story == null) CompareCard(caseId: caseData.id),
              ..._nextStep(),
              if (_album != null) ...[
                const SizedBox(height: 10),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 1200),
                  child: AlbumEarnedCard(
                    album: _album!,
                    caseId: caseData.id,
                    culprit: culprit,
                    onOpen: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AlbumScreen())),
                  ),
                ),
              ],
              if (result.earlyBonus > 0) ...[
                const SizedBox(height: 10),
                _noteCard(Icons.bolt_rounded, K.brass, 'حل زودهنگام! +${fa(result.earlyBonus)} سکه‌ی اضافه، قبل از باز شدن فصل آخر.'),
              ],
              if (result.howRight == false) ...[
                const SizedBox(height: 10),
                _noteCard(Icons.help_outline_rounded, K.textSoft,
                    'مظنون درست بود، ولی «چرا و چطور» نه؛ برای همین دو پلاک. توضیح پایین رو بخون.'),
              ],
              if (result.unranked && !_unrankedClosed) ...[
                const SizedBox(height: 10),
                _unrankedNote(),
              ],
              if ((result.streakMilestone ?? result.badge) != null) ...[
                const SizedBox(height: 10),
                BadgeBanner(badge: (result.streakMilestone ?? result.badge)!),
              ],
            ] else
              Center(
                child: Text(
                    result.story != null
                        ? 'این بار مقصر از دستت در رفت. پرونده‌ی بعدی داستان منتظرته.'
                        : 'این بار مقصر از دستت در رفت. فردا شب یه پرونده‌ی تازه منتظرته.',
                    textAlign: TextAlign.center, style: tBody(14, color: K.text.withValues(alpha: 0.85))),
              ),
            if (result.gains.warrants > 0) ...[
              const SizedBox(height: 10),
              Center(child: _warrantNote(result.gains.warrants)),
            ],
            if (result.story?.outro != null) ...[
              const SizedBox(height: 14),
              FadeSlideIn(
                delay: const Duration(milliseconds: 1100),
                child: PartnerCard(text: result.story!.outro!, thread: result.story!.thread, dark: false),
              ),
            ],
            const SizedBox(height: 18),
            if (!solved && result.culprit == null && result.answerAt != null)
              FadeSlideIn(
                delay: const Duration(milliseconds: 1200),
                child: Paper(child: Center(child: AnswerCountdown(at: result.answerAt!))),
              )
            else
            FadeSlideIn(
              delay: const Duration(milliseconds: 1200),
              child: Paper(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    if (culprit != null)
                      Container(
                        decoration: BoxDecoration(color: K.paperDark, borderRadius: BorderRadius.circular(12)),
                        child: AnimatedSuspect(avatar: culprit.avatar, size: 72, mood: Mood.sad),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('مقصر', style: tBody(12, color: K.inkSoft)),
                        Text(culprit?.name ?? '', style: tDisplay(22, color: K.stamp)),
                        Text(culprit?.role ?? '', style: tBody(13, color: K.inkSoft)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    alignment: Alignment.topCenter,
                    child: Text(result.explanation ?? '',
                        maxLines: _more ? null : 3,
                        overflow: _more ? TextOverflow.visible : TextOverflow.ellipsis,
                        style: tBody(15, color: K.ink)),
                  ),
                  if (_more && result.proof.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('مدرک کلیدی: ${result.proof.map((id) => caseData.evidenceById(id)?.title ?? id).join('، ')}',
                        style: tBody(13, color: K.inkSoft, w: FontWeight.w700)),
                  ],
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () => setState(() => _more = !_more),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4), foregroundColor: K.stamp),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(_more ? 'بستن توضیح' : 'ادامه‌ی توضیح', style: tBody(13.5, color: K.stamp, w: FontWeight.w900)),
                        Icon(_more ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: K.stamp, size: 20),
                      ]),
                    ),
                  ),
                  if (_more && solved) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      key: const ValueKey('finished-reading'),
                      onPressed: _promptsStarted ? null : _finishedReading,
                      icon: const Icon(Icons.done_rounded, size: 20),
                      label: Text(_promptBusy ? 'کمی صبر کن...' : 'توضیح رو خواندم', style: tBody(14, color: K.stamp)),
                    ),
                  ],
                ]),
              ),
            ),
            if (solved || result.culprit != null) ...[
              const SizedBox(height: 14),
              GuessStatsCard(caseData: caseData),
              if (_guess?.guess != null) ...[
                const SizedBox(height: 14),
                FirstGuessCard(caseData: caseData, guess: _guess),
              ],
            ],
            // only for a case the player solved, and only when there was something to learn from
            if (solved && (result.progress?.wrongTries.isNotEmpty ?? false)) ...[
              const SizedBox(height: 14),
              MistakesCard(caseData: caseData, tries: result.progress!.wrongTries, proof: result.proof),
            ],
            // the rating step: big stars, one tap, closes with «بعداً» (a lost case cannot be rated)
            if (solved) ...[
              const SizedBox(height: 14),
              FadeSlideIn(
                delay: const Duration(milliseconds: 1400),
                child: RateCard(caseId: caseData.id, title: caseData.title, onInteraction: () => _manualRating = true),
              ),
            ],
            if (solved && result.story == null) GiftCard(caseId: caseData.id, margin: const EdgeInsets.only(top: 14)),
            const SizedBox(height: 18),
            FadeSlideIn(
              delay: const Duration(milliseconds: 1500),
              child: StampButton(
                label: solved ? 'پز بده' : 'به دوستات بگو',
                icon: Icons.share_rounded,
                onTap: () => SharePlus.instance.share(ShareParams(text: spoilerFreeShareText(caseData, result, firstGuessRight: solved && _guess?.correct == true))),
              ),
            ),
            if (!solved) ...[
              const SizedBox(height: 10),
              GhostButton(
                label: 'نظر کارآگاه‌ها',
                icon: Icons.chat_bubble_outline_rounded,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => CommentsScreen(caseId: caseData.id, title: caseData.title))),
              ),
            ],
            const SizedBox(height: 10),
            GhostButton(
              label: result.story != null ? 'برگشت به نقشه‌ی داستان' : 'برگشت به خانه',
              icon: result.story != null ? Icons.route_rounded : Icons.home_rounded,
              onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ]),
        ),
      ]),
    );
  }

  /// The one primary next step after a solve (not after a story chapter: the story has its own next step).
  List<Widget> _nextStep() {
    final c = _cases;
    if (c == null || result.story != null) return const [];
    final row = pickSuggestedCase(c.archive, rank: Api.i.profile?.rank ?? 0, excludeId: caseData.id);
    final now = DateTime.now();
    final open = c.nextCaseAt.isAfter(now);
    return [
      const SizedBox(height: 14),
      FadeSlideIn(
        delay: const Duration(milliseconds: 1100),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (row != null)
            ListenableBuilder(
              listenable: Api.i,
              builder: (_, __) => NextCaseCard(
                row: row,
                coins: Api.i.coins,
                onOpen: () => openCaseRow(context, row),
                onShort: () async {
                  await showNeedCoins(context, suggestedPrice(row), what: 'باز کردن این پرونده', starter: true);
                },
                onMore: () {
                  MainShell.tab.value = MainShell.archive;
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
            ),
          if (open)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(nextOpeningText(c.nextCaseAt, now),
                  key: const ValueKey('next-opening'), textAlign: TextAlign.center, style: tBody(12, color: K.textSoft)),
            ),
        ]),
      ),
    ];
  }

  /// Solved, but without enough investigation: 1 star and no leaderboard place (anti-cheat).
  bool _unrankedClosed = false;

  /// Why this solve has no leaderboard place, in plain words. Plaques and coins are never touched. One tap closes it.
  Widget _unrankedNote() {
    final (title, body) = switch (result.unrankedReason) {
      'depth' => (
          'این بار توی جدول امشب حساب نشد',
          'بازجویی و بررسی مدارک کم بود. پلاک و جایزه‌ات سر جاشه؛ دفعه‌ی بعد از چند مظنون سؤال بپرس تا جایگاه جدول هم مال توئه.'
        ),
      'retry' => (
          'این دور فرصت دوباره بود',
          'پلاک و جایزه‌ات مال توئه، ولی این دور توی جدول حساب نمی‌شه.'
        ),
      _ => (
          'برای ۳ پلاک، پرونده رو کامل بررسی کن',
          'از چند مظنون سؤال بپرس و کمی وقت بذار؛ بعدش پلاک و جایگاه جدول مال توئه.'
        ),
    };
    return GestureDetector(
      key: const ValueKey('unranked-note'),
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _unrankedClosed = true),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        decoration: BoxDecoration(
          color: K.brass.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: K.brass.withValues(alpha: 0.5)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(children: [
              Text(title, textAlign: TextAlign.center, style: tBody(14, color: K.brass, w: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(body, textAlign: TextAlign.center, style: tBody(12.5, color: K.textSoft)),
            ]),
          ),
          const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.close_rounded, size: 18, color: K.textSoft)),
        ]),
      ),
    );
  }

  Widget _warrantNote(int n) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: K.brass.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: K.brass.withValues(alpha: 0.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.gavel_rounded, size: 16, color: K.brass),
          const SizedBox(width: 6),
          Text('+${fa(n)} حکم بازرسی', style: tBody(13, color: K.brass, w: FontWeight.w900)),
        ]),
      );

  /// One small row: coins, nights in a row, today's rank (tap: the leaderboard).
  Widget _noteCard(IconData icon, Color color, String text) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: K.night2, borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.7))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: tBody(13.5))),
        ]),
      );

  Widget _rewards() {
    Widget item(IconData icon, Color color, Widget label) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 4),
          label,
        ]);
    final style = tBody(13.5, w: FontWeight.w900);
    final items = <Widget>[
      item(Icons.monetization_on_rounded, K.brass, AnimatedCount(value: result.reward, prefix: '+', suffix: ' سکه', style: style)),
      if (result.story == null) item(Icons.local_fire_department_rounded, K.stamp, Text('${fa(result.streak)} شب', style: style)),
      if (result.rank != null)
        GestureDetector(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LeaderboardScreen())),
          child: item(Icons.emoji_events_rounded, K.brass, Text('رتبه‌ی ${fa(result.rank!)}', style: style)),
        ),
    ];
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: K.brass.withValues(alpha: 0.4)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0)
                Container(width: 1, height: 18, margin: const EdgeInsets.symmetric(horizontal: 12), color: K.textSoft.withValues(alpha: 0.4)),
              items[i],
            ],
          ]),
        ),
      ),
      if (result.freezesUsed > 0)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.shield_rounded, size: 16, color: K.brass),
            const SizedBox(width: 4),
            Flexible(child: Text('بیمه‌ی زنجیره، زنجیره‌ات رو نجات داد', style: tBody(12.5, color: K.textSoft, w: FontWeight.w700))),
          ]),
        ),
    ]);
  }
}

