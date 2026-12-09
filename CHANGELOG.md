# server 1.124.0: nightly cases c126, c127 (9 Dec 2026)

- c126 «پشت درِ رنگ‌خورده» publishes 2027-01-16 (number 110) and c127 «آخرین میز روشن» publishes 2027-01-31 (number 125); batch 3 ideas 44 and 45, both medium (difficulty 3), with notification teasers.
- Idea 43 is skipped: it was already written and scheduled as weekend case w013 (2026-12-24), so no `c125` exists (ids and numbers may differ).
- Spread (Amin, 6 Dec 2026): c126 took the slot of the very hard case c069 (number 110, 2027-01-16, the 5-slot farthest from any medium night); c069 moved to number 126 (2027-02-01). c127 stays at number 125, because a very hard case there would follow c073 (very hard) at 124. Only `number` and `publish` of c069 changed.
- Server content only: no app change, no migration. Deploy from the Liara panel.

# server 1.123.0: nightly cases c123, c124 (9 Dec 2026)

- c123 «نام روی جعبه‌ی ساز» publishes 2027-01-29 and c124 «رونوشت برای شاکی» publishes 2027-01-06 (batch 3 ideas 41, 42; both medium, difficulty 3), with notification teasers.
- Spread (Amin, 6 Dec 2026): c124 took the slot of the very hard case c073 (number 100, 2027-01-06, the 5-slot farthest from any medium night); c073 moved to number 124 (2027-01-30). c123 stays at number 123: a very hard case there would follow c080 (very hard) at 122. Only `number` and `publish` of c073 changed; no two very hard nights in a row; publish days contiguous.
- Server content only: no app change, no migration. Deploy from the Liara panel.

# server 1.122.0 + app 1.61.0+118: «کی کجا؟» fair and visible, new-feature notes, short guide (7 Dec 2026)

Server:
- Nights 10-60 of all three levels (from 8 Dec 2026, 09:00) were redrawn lighter; nights 1-9 and `puzzles_classic.json` are byte for byte as before. Place, room, evening, object, cast, roles, faces, thief and `pv` of every night are unchanged. Tool: `server/tools/kikoja/relight.js` (measure in `engine.js`).
- The first wrong «who» of a run costs no mistake. A level opened with coins includes one free «فرصت دوباره». Migration 0046 (additive).
- The «کی کجا؟» mission is there every day (on weekend days in the second place, so the weekend case keeps its own). Same chest.
- A solve gives experience by plaque (15 / 10 / 5), once per detective and day, today's puzzles only. It is not on the weekly board.
- New: `GET /v1/kikoja/board`, `GET /v1/kikoja/streak`; `streak`, `solvers`, `friends_rank` in `GET /v1/kikoja`; `result` with a solved puzzle.

App:
- «کی کجا؟»: streak flame and one line of numbers on the home card, a new result page, a tab in «برترها» (levels, friends), a streak page. Leaving a puzzle and coming back no longer resets its clock.
- After an update each new feature is shown once on the home screen (`kNewFeatures` in `data/whats_new.dart`). A new install gets a short welcome guide (`data/guide_topics.dart`); Settings → «راهنما» replays it; the first opening of «کی کجا؟» has its own short tour. Everything closes with «رد کردن».
- The design system lives in `docs/design-system/`.
# server 1.121.0: nightly cases c121, c122 (7 Dec 2026)

- c121 «هفت ثانیه» publishes 2027-01-27 and c122 «تسویه در تاریکی» publishes 2026-12-24 (batch 3 ideas 39, 40; both medium, difficulty 3), with notification teasers.
- Spread (Amin, 6 Dec 2026): c122 took the slot of the very hard case c080 (number 87, 2026-12-24, the 5-slot farthest from any medium night); c080 moved to number 122 (2027-01-28). c121 stays at number 121: a very hard case there would follow c083 (very hard) at 120. Only `number` and `publish` of c080 changed; no two very hard nights in a row; publish days contiguous.
- Server content only: no app change, no migration. Deploy from the Liara panel.

# server 1.120.0: nightly cases c119, c120 (7 Dec 2026)

- c119 «صدای پشت شال» publishes 2027-01-25 and c120 «زیر لبه‌ی جلیقه» publishes 2026-12-12 (batch 3 ideas 37, 38; both medium, difficulty 3), with notification teasers.
- Spread (Amin, 6 Dec 2026): c120 took the slot of the very hard case c083 (number 75, 2026-12-12); c083 moved to number 120 (2027-01-26). c119 stays at number 119: a very hard case there would follow c092 (very hard) at 118. Only `number` and `publish` of c083 changed; no two very hard nights in a row; publish days contiguous.
- Server content only: no app change, no migration. Deploy from the Liara panel.

# server 1.119.0: «کی کجا؟» in the funnel and retention report (7 Dec 2026)

- The text of «قیف و ماندگاری» («کپی به‌صورت متن») has a new block `[«کی کجا؟»]`: who saw the card, opened a puzzle, played and solved (all players and the ones who signed up in the window), per level (players, runs, solved, failed, three plaques, mistakes, median seconds, paid unlocks, reopens, guide and «impossible walk» events, wrong accusations by step, hints bought), how many different days people played, return to the puzzle D1/D3/D7 from the first play, the overlap with the cases, players per day, coins spent. Test and smoke players are left out. Source: `kikoja_runs` and the `kj_*` events (no new table, nothing to set); a failing block returns `section_failed` and the rest works.

# server 1.118.0: «کی کجا؟» «undefined» fixed from the server (7 Dec 2026)

- In nights with an id like `e009n` a statement «۲۱:۴۵ تو انبار بودم؛ undefined.» appeared (the page reads the digits after the first letter of the puzzle id to choose the wording; `+"009n"` is NaN, so the room's activity line was missing). The server now sends the page the id without the trailing `n` (`kikoja.public`), so every build from page 2 on is fixed without a new APK. Only the wording variant of some lines changes.
- Checked all 180 puzzles in a headless browser: no `undefined`, `NaN` or `null` on any board. Test `test_the_page_gets_an_id_whose_digits_it_can_read`.

# server 1.117.0: nightly cases c117, c118 (6 Dec 2026)

- c117 «وعده‌ی آخر دفتر» publishes 2027-01-23 and c118 «صاحب اثر» publishes 2027-01-11 (batch 3 ideas 35, 36; both medium, difficulty 3), with notification teasers.
- Spread (Amin, 6 Dec 2026): c118 took the slot of the very hard case c092 (number 105, 2027-01-11); c092 moved to number 118 (2027-01-24). c117 stays at the end (number 117) because a very hard case there would follow c072 (very hard) at 116. Only `number` and `publish` of c092 changed.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.116.0: very hard nights spread out (6 Dec 2026)

- Nightly cases c069-c116 (6 Dec 2026 - 22 Jan 2027) were re-ordered: number and publish day moved, ids and contents unchanged. The night of 6 Dec is c101 (medium); after it a very hard (5) night is never followed by another very hard one (about one in 2.3 nights, was every night). 21 very hard cases were still ahead and only 27 others, so one in four was not possible; as more medium/hard nights are written, swap them in front of the unpublished very hard ones.
- `test_content.py`: the old rule «nightly c095+ is never 5» is replaced by «no two very hard nights in a row from number 69».

# server 1.115.0: nightly cases c115, c116 (6 Dec 2026)

- c115 «بدرقه برای کسی دیگر» publishes 2027-01-21, c116 «اتاق بی‌صاحب» publishes 2027-01-22 (batch 3 ideas 33, 34; both hard, difficulty 4), with notification teasers.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.114.0: nightly cases c113, c114 (6 Dec 2026)

- c113 «اسکناس‌شمار پشت دیوار» publishes 2027-01-19, c114 «حاشیه‌ای برای چاپ دوم» publishes 2027-01-20 (batch 3 ideas 31, 32; both hard, difficulty 4), with notification teasers.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.113.0: nightly cases c111, c112 (5 Dec 2026)

- c111 «کف‌زدن برای بازنده» publishes 2027-01-17, c112 «پیش از رسیدن آب» publishes 2027-01-18 (batch 3 ideas 29, 30; both hard, difficulty 4), with notification teasers.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.112.0 + app 1.60.0+117: «کی کجا؟» 60 nights (5 Dec 2026)

- Nights 31-60 of all three levels (90 new puzzles) are written, in ten new places (Yazd, Sanandaj, Ahvaz, Rasht, Qeshm, Mashhad, Tehran, Urmia, Hamedan, Bushehr) with 18 new names; the first 30 nights are byte for byte as before. Day 31 is 29 Dec 2026 (with the start of 29 Nov), the last day with a puzzle is now day 60.
- New places and names need the new page: nights 31+ carry `pv: 3` and are served only to build 117+ (`kKikojaPage = 3`). Builds 110-116 and older see no «کی کجا؟» card on those days, and the daily mission is not asked of them (`kikoja.mission_open`). Nights 1-30 are unchanged for every build.
- Six old places got four more evening rows each; the pool still has no place more than 4 times in 54 fresh nights per level, never the same place, name or thief role two nights running.
- Tests: all 60 nights, every plan (rooms do not overlap, doors touch, connected), the page gate for `pv=2` and `pv=3`, the mission for builds 116 and 117.

# server 1.111.0 + app 1.59.0+116: friends, gifts, 20:00 teaser (5 Dec 2026)

- «هدیه به دوست»: after a solve (and as a shop row) a solved case can be given to a friend for its archive price; the friend opens it free with a one-use code.
- «برترها»: a «همه / دوستان» filter under the three tabs, and an add-friend sheet (detective code `KD-…`, two-sided request and accept).
- After a solve: your time among your friends' and «دعوت یه دوست به رقابت».
- A 20:00 notification with one curious detail of tonight's case (hand written for c068–c110); the streak warning keeps that hour to itself.
- Migration 0045 (additive). Switches `FRIENDS_ENABLED`, `GIFTS_ENABLED`, `TEASERS_ENABLED`.

# server 1.110.0 + app 1.58.0+115: monthly frames of the season pass (4 Dec 2026)

- Twelve painted frames, one per Persian month (`assets/frames/frame_month_MM.webp`, same ring, blank plate). The app writes the year (۱۴۰۵) on the plate with the real font, only when the frame is at least 72 px wide.
- Ids `frame_m<year><month>` (`frame_m140509` = Azar 1405), 16 items now (Azar 1405 to Esfand 1406). `shop.SEASON["frame"]` names the running month's frame; the pass's level-10 paid reward is that frame (value stays 1600, the pass total stays 4180).
- Never sold while its month runs: hidden from the catalog, `POST /v1/avatars/<id>/buy` answers 422 `not_for_sale`. After the last day of its month it is a shop item for `MONTH_FRAME_PRICE` = 1600 coins (a missed month can still be bought). Owned month frames always show.
- `GET /v1/pass` now has `frame`. Old apps keep the old moon image and still see the frame as a normal shop item after its month.
- Registered in `docs/art-registry.json` (cosmetics). Includes app build 114 (the pass shows one total).
- When a new season starts: set `shop.SEASON` (`id`, `title`, `last_day`, `frame`) and add the month to `avatars._MONTHS` if it is not there (1406 is the last year with a table).

# server 1.109.1: diagnosis log for the investigation-depth report (3 Dec 2026)

- `tick` and `accuse` write one structured line `depth_report` (kind, case, short hash of the player, app build, counts received and stored, never_reported, changed, active seconds). Ticks that add nothing are not logged. A 422 on `tick`/`accuse` writes a line with field names only. No personal data, fail open, no change to the anti-cheat rules.
- Purpose: find why some solves show «مدرک ۰ · سؤال ۰» in the suspicious list. See `docs/operations.md`.

# app 1.57.2+114: season pass shows one total (3 Dec 2026)

- Per-reward coin value removed from the paid column; the total stays above the buy button with one short line: it is the worth of the rewards, not extra coins. App only.

# app 1.57.1+113: «کی کجا؟» card matches the season card (3 Dec 2026)

- Both home cards are 104 px with one layout. «کی کجا؟»: house plan with a pin, today's puzzle name, three level doors (solved = tick, current = lit, paid = coin dot); greyed when all three are solved.
- App only, no server change, no push to `main`.

# app 1.57.0+112: streak chip, bold season card, compact «کی کجا؟», back arrows (2 Dec 2026)

- Streak moved from the middle of the home page to a flame chip beside the coins (green dot = insurance held, red glow = streak at risk); it opens the existing streak sheet. Only the repair offer still shows as a card.
- «دفتر کارآگاه»: one bold gold card (progress ring turning counter-clockwise, level, moon frame) on home and in the shop.
- «کی کجا؟» home card is a slim row (~60 px). Starter-pack home card: no countdown, «فقط یک بار» only.
- Back arrows fixed in 9 places (`arrow_back_rounded` shows → in RTL); `rtl_icons_test` and the CLAUDE.md rule corrected.
- App only, no server change, no push to `main`.

# server 1.109.0 + app 1.56.0+111: new offers, «دفتر کارآگاه», VIP of ten cases (2 Dec 2026)

- Shop: «پیشنهاد امروز», «جعبه‌ی کارآگاه», «محبوب کارآگاه‌ها», double coins on the first purchase of each pack; the starter pack no longer promises «no ads».
- Season pass «دفتر کارآگاه» (فصل آذر, until 21 Dec): ten levels, free and paid columns; a running VIP card includes the paid column.
- «کارآگاه ویژه»: ten archive cases of the player's choice in 30 days (earlier buyers and builds up to 110 keep the whole archive); first month half price.
- App: home offer slot, glowing help button when stuck, closed-case second chance, new «سکه کمه» sheet. Boards 1-7.
- `ENV=prod` closes `/docs`, `/redoc` and `/openapi.json`. Liara must have `ENV=prod`.
- Migrations 0043, 0044 (additive). New Cafe Bazaar products: see docs/operations.md.

# server 1.108.0 + app 1.55.0+110: «کی کجا؟» clearer design, new places and names (2 Dec 2026)

- New start page, three-step first-time guide, readable map with doors and locks, time bar, and the discovery moment (red dashed walk with ✗ between two pinned statements that cannot both be true). Boards 13-18.
- The 15-minute rule left the story text: build 110 gets `rules` and shows four signs; older builds still read it inside the story.
- Eight places and many more names and roles. Nights 1-6 unchanged; 7-30 redrawn for build 110+. Builds 109 and older keep the previous pool (`puzzles_classic.json`), which ends 28 Dec.
- Page size 761,410 → 961,892 bytes.
- New events `kj_guide`, `kj_find` (admin funnel). No migration. Deploy from the Liara panel before 5 Dec 09:00 Tehran (night 7).

# server 1.107.0: nightly cases c109, c110 (1 Dec 2026)

- c109 «نامه‌ای که پست نشد» publishes 2027-01-15, c110 «تخت رو به پنجره» publishes 2027-01-16 (batch 3 ideas 27, 28; both hard, difficulty 4), with notification teasers.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.106.0 + app 1.54.0+109: «کی کجا؟» variety, portraits per puzzle, daily mission (1 Dec 2026)

- Puzzles 5-30 of every level are redrawn (puzzles 1-4 are byte for byte the same). Every level now uses both houses, 14 places (house + room), at most 3 nights per place, all 8 people as thief (at most 4 nights each), and no two nights running with the same thief or place. New objects and evenings.
- From puzzle 5 each puzzle stores `faces`: portraits chosen by puzzle id + person from `server/tools/kikoja/faces.json` (20 more existing case portraits; women with a head covering). The new faces need app build 109; older builds show the same puzzles with the old eight portraits. The page grew from 447 KB to 761 KB.
- New daily mission «یه معمای «کی کجا؟» حل کن»: third place every other mission day from 3 Dec 2026 (never on weekend days), only for players who see the game and while it has a puzzle. Any level counts; no coins of its own (same three missions, same chest).
- Server + app. No migration. Deploy from the Liara panel **before 3 Dec 09:00 Tehran** (day 5), so that no already played day changes.

# server 1.105.0: the movement rule inside the «کی کجا؟» story (1 Dec 2026)

- Each hour of a puzzle is 15 minutes and a person can pass at most one door per hour (and not a locked one). The page never said so. `kikoja.public()` now adds one sentence (two when the puzzle has a locked door) to the `story` the page already shows, so NO app build is needed. The stored puzzles are unchanged (the day schedule is untouched). Deploy from the Liara panel.

# server 1.104.0: the anti-cheat card tells the strict percent from real cheating (1 Dec 2026)

- The percent on the card is what the OLD strict rules would have done to honest solves of the last N days (a sieve). It rose while the «مشکوک‌ها» list was empty, which looked like a contradiction. `GET /admin/anticheat-watch` now also returns `signs` (the live detectors of the last 24 h: groups of accounts solving within seconds, solves far faster than the case median, very shallow solves) with a verdict `calm` / `watch` / `cheat`.
- The card words it: «نشانه‌ی تقلب در ۲۴ ساعت اخیر نیست؛ درصد از قانون سخت قدیمی است» (calm, the card stays closed), «نشانه‌ی ملایم» (watch), «⚠ گروه حساب با حل هم‌زمان» (cheat, card open). «کی کجا؟» is not part of this percent (it lives in `KikojaRun`, not `CaseProgress`).
- Server only. No change in any rule or star. Deploy from the Liara panel.

# server 1.103.0: «کی کجا؟» 30 puzzles per level (1 Dec 2026)

- 13 new puzzles per level (e018-e030, m018-m030, h018-h030), appended; the first 17 of each level are byte for byte the same, so no day moves. A test freezes them.
- Day n is `pool[n-1]` from 29 Nov 2026: with 30 puzzles the last day with a puzzle is 28 Dec 2026 (its puzzles stay until 29 Dec 09:00 Tehran), unless the start day was moved in the admin panel.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.102.0: nightly cases c107, c108 (30 Nov 2026)

- c107 «دفتر خاطره‌های واگن چهار» publishes 2027-01-13 (batch 3 idea 25, hard, difficulty 4), c108 «کیف دوخت‌خورده» publishes 2027-01-14 (batch 3 idea 26, medium, difficulty 3), with notification teasers.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.101.0: nightly cases c105, c106 (29 Nov 2026)

- c105 «قالبی که در غبار گم شد» publishes 2027-01-11, c106 «پاکت مهرشده‌ی باران‌دخت» publishes 2027-01-12 (batch 3 ideas 23, 24; both hard, difficulty 4), with notification teasers.
- Server content only: no app change, no migration. Deploy from the Liara panel.


# server 1.100.0: «کی کجا؟» step log and report in the admin panel (29 Nov 2026)

- Every step of a detective is one row in the existing `events` table (no new table, no migration), written by the server: `kj_card` (saw the home card, once per 10 min per worker), `kj_view` (opened a level), `kj_unlock`, `kj_hint`, `kj_wrong` (with the step: دزد/دروغ/تناقض/شاهد, and the mistake number), `kj_solve` (stars, seconds, mistakes, hints, reward), `kj_fail`, `kj_reopen`. Each row has level, puzzle, archive day and `t` = seconds since the first look. The answer is never logged. A broken log never breaks the game (fail open).
- Admin panel, cases tab, new «📈 کی کجا؟ — آمار و لاگ»: funnel per level (opened -> bought -> played -> solved, in detectives), failures, reopens, median time, wrong accusations per step, hints, stars, retention of the detectives who started on a day (روز بعد / ۳ روز بعد / ۷ روز بعد), one row per puzzle (solve %, 3-star %, mistakes, hint %, time), kikoja coins, and the step-by-step log with filters (step, level, player id, puzzle). Option to leave the testers out. The player's own page shows the steps as sentences.
- `GET /admin/api/kikoja/report?days=&testers=` and `GET /admin/api/kikoja/log` (read only). Reads are bounded (40 000 rows, 300 log rows).
- Deploy from the Liara panel; the numbers start from the deploy (earlier plays exist only in the run table, so the per-puzzle table already shows them).

# server 1.99.0: the «کی کجا؟» puzzle of a day is fixed for ever (29 Nov 2026)

- Before: the day's puzzle was `date mod pool size`, so adding puzzles (10 -> 17 per level, server 1.97.0) moved EVERY day's puzzle: a detective who had solved today's puzzle found a different, unsolved one, and the archive reshuffled. Not acceptable for a daily game.
- Now: day n is always `pool[n-1]` counted from the first day (built-in 29 Nov 2026, or the day chosen with «شروع از همین الان»). Appending puzzles, a deploy or a restart never moves a day. After the last puzzle a day has no puzzle (the card stays hidden) instead of repeating an old one, so keep the pool ahead of the calendar: the admin card shows «روز N» and how many days after today still have a puzzle (red when 3 or fewer).
- Puzzles must only ever be APPENDED to `puzzles.json` (never reordered or removed); the generator keeps its ids.
- Server only: no app change, no migration. Deploy from the Liara panel. After the deploy today's easy/medium/hard are puzzle #1 (e001/m001/h001).

# server 1.98.0: «مشکوک‌ها» card in the admin panel (29 Nov 2026)

- Admin home, under the anti-cheat card: a new card «🕵 مشکوک‌ها». It shows clusters of accounts that solved a case within seconds, solves under 60 s or with very low depth, and solves far faster than the case median, with the detective's name, the case title and a «بن» button (the same ban as on the player page; banned accounts show «بن‌شده»). Window buttons: 24 hours / 3 days / 7 days.
- `GET /admin/suspicious-solves?days=1..7` (default 1): the list rows now carry `nickname`, `title` and `banned`; clusters carry `players`. Flags only, never an automatic ban. Read-only, bounded (5000 solves, lists cut to 50).
- Server only: no app change, no migration. Deploy from the Liara panel.

# server 1.97.0: «کی کجا؟» 17 puzzles per level (29 Nov 2026)

- Seven new puzzles on every level (e011-e017, m011-m017, h011-h017): 17 nights before the pool turns round (was 10). The first 30 puzzles are unchanged.
- Generator: default 17 per level, explicit scenario rows, and from puzzle 11 on the thief's lie is never a plain «I never went near that room».
- Content only: no app change, no migration. Deploy the server from the Liara panel.

# server 1.96.0: «کی کجا؟» start day from the admin panel (28 Nov 2026)

- Admin, cases tab: new button «شروع از همین الان». Today's puzzles become day 1 (puzzle #1 of each level), the pool turns round from there, and the testers' games are cleared. The panel shows the start day and «روز N». Refused while the game is open to everybody (same as the reset).
- The archive only lists days since the start; a start in the future keeps the game closed until that day. Changing the audience keeps the start day. No start set = the old calendar rule.
- Server only: no app change, no migration. Deploy from the Liara panel.

# server 1.95.0: nightly cases c103, c104 (28 Nov 2026)

- c103 «چاهی که جواب نداد» (2027-01-09, hard) and c104 «تماس پیش از خداحافظی» (2027-01-10, hard), batch 3 ideas 21 and 22, with their notification teasers.
- Content only: no app change, no migration. Deploy the server from the Liara panel.

# app 1.53.1 build 108: help button shows the tools with counts (28 Nov 2026)

- Case page and suspect sheet: the gold «کمک» button now draws each tool's own mark with its count (a two-digit count stays on one line, the row shrinks instead of wrapping), and it is wider than «متهم کن» (3 : 2). With no tool in hand it shows the lamp.
- Case page header: the back button has the same 14 px margin as the design.
- Test: `case_actions_test.dart`. App only: no server change, no push to `main`.

# app 1.53.0 build 107 + server 1.94.0: archive, case page and shop redesign; lower live weekend rewards (28 Nov 2026)

- Live weekend rewards cut to about half (Amin chose the «mild» table). Level 1..5: 3 plaques 110/135/165/195/220, 2 plaques 66/88/110/132/150, 1 plaque 40/52/66/80/90. Early bonus, liar reward, archive prices and nightly rewards unchanged.
- Server: `GET /v1/cases/{id}/preview` (opening text, faces, counts, solve percent and typical minutes once 20 detectives played; never charges, creates no progress), `started` on case rows, `POST /v1/tools/single` (one tool for coins, idempotent per request id), `tool_prices` in the public config. No migration.
- App archive: progress, «نیمه‌کاره» card with «جهت فکر», shelves, chips, search inside the sort sheet, preview sheet before opening a locked case.
- App case page: new header and tabs, evidence cards unfold in place (pin is its own button), suspect grid, interrogation with tool buttons, gold «کمک» button, help sheet with the kit card.
- App shop: balance on top, starter pack first, coin packs «کیسه‌ی کوچیک / کیسه‌ی بزرگ / گاوصندوق», VIP, separate tools section (kit and single tools).

# server 1.93.0: nightly cases c101, c102 (28 Nov 2026)

- c101 «پاکتی که وزنش درست بود» (2027-01-07, medium) and c102 «امضاکننده‌ی پشت شیشه» (2027-01-08, hard), batch 3 ideas 19 and 20, with their notification teasers.
- The scene cap in the content test went from 6 to 7 (`office` now has seven cases).
- Content only: no app change, no migration. Deploy the server from the Liara panel.

# server 1.92.0: nightly cases c099, c100 (26 Nov 2026)

- c099 «فهرست پیش از امانت» (2027-01-05, hard) and c100 «اتاقی که دو بار مرتب شد» (2027-01-06, hard), batch 3 ideas 17 and 18, with their notification teasers.
- Content only: no app change, no migration. Deploy the server from the Liara panel.

# server 1.91.0: nightly cases c097, c098 (26 Nov 2026)

- c097 «مهمان بدون صندلی» (2027-01-03, hard) and c098 «دو نیمه‌ی یک راهرو» (2027-01-04, hard), batch 3 ideas 15 and 16, with their notification teasers.
- Content only: no app change, no migration. Deploy the server from the Liara panel.

# server 1.90.0: nightly cases c095, c096 (26 Nov 2026)

- c095 «کمک برای طبقه‌ی اشتباه» (2027-01-01, medium) and c096 «رد پای رو به ویترین» (2027-01-02, hard), the first nightly cases under the shorter, not-very-hard rule. Notification teasers added.
- Content only: no app change, no migration. Deploy the server from the Liara panel.

# app 1.52.1 build 106 (test APK): home fixes (26 Nov 2026)

- Tonight's hero is shorter so the missions line stays on the first screen.
- One difficulty bar everywhere: «کی کجا؟» (home card, archive tiles, game page) now uses the same 5-segment coloured bar as the case cards (easy 1, medium 3, hard 5).
- One coin everywhere: «کی کجا؟» and the leaderboard and avatar prices use the app's own coin icon.
- The archive tab dot also shows for a player who never opened the archive.

# app 1.52.0 build 105 (test APK): new home screen (26 Nov 2026)

- Home: a tall scene image with the title, the difficulty and one red «شروع تحقیقات» button (no number, category, place or solver count). «کی کجا؟» is a bolder gold card right under it. Missions stay one line. After solving, tonight's case becomes a compact strip and «کی کجا؟» sits on top.
- The weekend and archive cards are gone from home. The bottom bar has five items: میز کار، آخر هفته، بایگانی، برترها، کارت من. A red dot sits on «آخر هفته» while a weekend case is open and unsolved, and on «بایگانی» when it holds cases the player has not seen (also for a player who never opened it).
- App only, no server change: build the APK from the branch (`release`), no push to `main`.

# server 1.89.1: /health counts (25 Nov 2026)

- `/health` now says `nightly` (94) and `weekend` (13) separately; `cases` stays the nightly count. If the live server shows fewer than the repo (it showed 90 nightly), it is an older deployment: redeploy from the Liara panel and check `version` in the same answer.

# server 1.89.0 / app 1.51.0 build 104 (test APK): «کی کجا؟» archive (25 Nov 2026)

- The archive tab gets a second tab «کی کجا؟» (only for players who see the game): the last 7 days, three tiles each (a small plan of the house, plaques, the price of a closed one). A day's puzzle opens the same game page as today's. Old easy puzzles are free, old medium / hard ones cost the same 30 / 50 coins; the archive pays plaques, never coins (the 5-coin reward stays for today's easy puzzle).
- Server: `GET /v1/kikoja/archive` and an optional `?back=1..7` on `/v1/kikoja/{level}` (+ `/unlock`, `/hint`, `/accuse`, `/reopen`). `kikoja.ARCHIVE_DAYS = 7` (the test keeps it below the pool size so no archived puzzle is today's); more days and more puzzles come together later. No migration.
- Deploy the server from the Liara panel, install build 104 on the testers' phones.

# server 1.88.0 / app 1.50.0 build 103 (test APK): «کی کجا؟» three levels a day (25 Nov 2026)

- Three puzzles a day on the home screen (a card with three tiles) instead of one in the weekend tab: easy is free (5 coins only for a clean first solve), medium costs 30 coins and hard 50 to open (paid levels give plaques, never coins). They open at 09:00 Tehran every day, separate from the 21:00 case.
- Server: `/v1/kikoja` (the three tiles), `/v1/kikoja/{easy|medium|hard}` (+ `/unlock`, `/hint`, `/accuse`, `/reopen`), column `kikoja_runs.unlocked` (migration 0042, additive). The unlock takes the coins once under the player's row lock; a second tap or a race never pays twice. The pool is 30 verified puzzles, 10 per level (`server/tools/kikoja/generate.js`), so the day cycle is 10 days; more puzzles later with `node generate.js 20`.
- Admin panel → «کی کجا؟»: today's puzzle per level, runs / solved / unlocked per level and the coins spent on unlocks. The audience switch (خاموش / فقط تسترها / همه) is unchanged.
- App: new home card with the three tiles and a small unlock sheet; the new game page (plan with portraits, time chips, pinned statements, 4-step accusation, result with plaques) comes from `tools/kikoja_page` (`python3 tools/kikoja_page/build.py` writes `app/assets/kikoja/index.html`). The weekend-tab card is gone.
- Deploy the server from the Liara panel, install build 103 on the testers' phones.

# server 1.87.0 / app 1.49.0 build 102 (test APK): «کی کجا؟» for testers (25 Nov 2026)

- New small game «کی کجا؟»: each suspect says where he was at each quarter hour, only the thief lies, and the detective places the suspects on the house plan, finds the lie and proves it (the thief, his false statement, the statement that contradicts it and, when that alone does not clear the other speaker, one or two witness statements). Houses: Qolhak and Kashan.
- Server: `app/kikoja.py`, `/v1/kikoja` (+ `/hint`, `/accuse`, `/reopen`), table `kikoja_runs` (migration 0041), remote config key `kikoja` (audience off / testers / all). The pool of 60 verified puzzles is `app/content/kikoja/puzzles.json` (made by `tools/kikoja/generate.js`, checked in `tests/test_kikoja.py` by an independent solver: one thief, one false statement, every accepted proof sound). The answer never leaves the server before the puzzle is solved. Hints (15 / 35 coins) are paid once per puzzle, a clean first solve of today's puzzle gives 5 coins once, three mistakes close the file, reopening costs 15 coins (one star, no reward). Coins, mistakes and the result are decided on the server under the player's row lock.
- Admin panel → پرونده‌ها → «کی کجا؟»: audience (خاموش / فقط تسترها / همه), today's puzzle, live numbers, «پاک‌کردن بازی‌ها». Testers: player page → «تستر شود».
- App (test APK, not for Bazaar): the weekend tab shows a «کی کجا؟» card only when the server shows the game to that player; the game is one local page (`app/assets/kikoja/index.html`, shown with `webview_flutter`) that talks to the server only through the app. The three practice files and the tutorial run inside the page, cost nothing and give nothing.
- Deploy the server from the Liara panel, install build 102 on the testers' phones, then set the audience to «فقط تسترها».

# server 1.86.0: weekend case w012 (25 Nov 2026)

- New weekend case w012 «آخرین اتاقِ گرم» (format 3, publish Thu 31 Dec 2026, difficulty 5), with notify entry and camera/print lines. It is dated after w013 because 17 and 24 Dec were already taken. Deploy the server from the Liara panel.

# server 1.85.0: nightly cases c093, c094 (25 Nov 2026)

- New nightly cases c093 «نامی زیر کرایه قایق» (publish Wed 30 Dec 2026, difficulty 4) and c094 «بشقاب صندلی سه» (publish Thu 31 Dec 2026, difficulty 5), with notify entries and camera/print lines. This push also carries c091 and c092 (1.84.0, never deployed alone). Deploy the server from the Liara panel.

# server 1.84.0: nightly cases c091, c092 (24 Nov 2026)

- New nightly cases c091 «دسته‌ای که برگشت» (publish Mon 28 Dec 2026, difficulty 4) and c092 «اجاره برای یک غریبه» (publish Tue 29 Dec 2026, difficulty 5), with notify entries and camera/print lines. Deploy the server from the Liara panel.

# server 1.83.0: weekend case w013 (20 Nov 2026)

- New weekend case w013 «بارِ صاحب‌ندار» (format 3, publish Thu 24 Dec 2026, difficulty 5), with notify entry and camera/print lines. Deploy the server from the Liara panel.

# server 1.82.0: weekend case w011 (20 Nov 2026)

- New weekend case w011 «پس از بسته‌شدن در» (format 3, publish Thu 17 Dec 2026, difficulty 5), with notify entry and camera/print lines. Deploy the server from the Liara panel.

# server 1.81.0 / app 1.48.0 build 101: «آخر هفته» tag on the weekly board, hunt parked (20 Nov 2026)

- Weekly board rows carry `weekend: true` when the player solved this week's weekend case (same filters as the points: solved, ranked, finished before the week closed), and the app shows a small «آخر هفته» tag on the row and on the podium. The weekend stars already counted in the weekly points (tests in `test_weekend_weekboard.py`); only the tag is new. One extra indexed query per board page, fails to «no tag».
- «شکار سه‌روزه» is parked: the app no longer asks for it, shows no card and plans no notifications (build 101); `hunt_screen.dart` is kept as `docs/parked/hunt_screen.dart.txt`. The server code and admin card stay, the config stays `audience: off`. Phones with build 100 may still see it only if an admin sets the audience to testers/all.

# server 1.80.0: weekend case w010 (20 Nov 2026)

- New weekend case w010 «تشویق برای یک سکوت» (format 3, publish Thu 10 Dec 2026, difficulty 5), with notify entry and camera/print lines. Deploy the server from the Liara panel.

# server 1.79.0: nightly cases c089, c090 (20 Nov 2026)

- Two new nightly cases: c089 «گزارش مو به مو» (publish 26 Dec 2026, difficulty 4) and c090 «آستین تاخورده» (publish 27 Dec 2026, difficulty 5), with notify entries and camera/print lines. Case count tests now expect 90 cases. Deploy the server from the Liara panel.

# server 1.78.0: nightly cases c087, c088 (19 Nov 2026)

- Two new nightly cases: c087 «ریاست بر صندلی تاشو» (publish 24 Dec 2026, difficulty 4) and c088 «سفری که کوتاه‌تر شد» (publish 25 Dec 2026, difficulty 5), with notify entries.

# server 1.77.1: real pictures for «شکار سه‌روزه» h001 (18 Nov 2026)

- Cover, killer photo, lantern, tripod, invoices and old file now show real pictures (served by the server, no new APK). `howzkhaneh` and `ending` are on the server for later use; the map is still the drawn one.

# server 1.77.0 + game build 100 (1.47.0, test APK, not for Bazaar): «شکار سه‌روزه» test, testers only (18 Nov 2026)

- New special-case format played in real time over 47 hours: 8 suspects, one leaves town every 6 hours (gone for good), six evidence drops on a schedule, the killer writes from the victim's phone, one accusation (suspect + the evidence that proves it). The share of detectives who found the killer by the deadline decides the ending. First hunt: h001 «شمع‌ها که خاموش شد» (Kashan).
- Server: `app/hunt.py`, `/v1/hunt` (+ `/hold`, `/early`, `/accuse`, rate limits accuse / wallet), table `hunt_states` (migration 0040), remote config key `hunt` (audience off / testers / all, start, speed), pictures at `/hunt-img/<hunt>/<name>.webp` (a picture is offered only when its file exists). The answer never leaves the server before the player accused or the hunt ended.
- Coins: «منع خروج» 40 (a suspect stays 6 h more, once per suspect), «مدرک زودتر» 60 (next drop now), reward 300 / 200 / 120 for 3 / 2 / 1 stars.
- Admin panel → پرونده‌ها: the hunt card (on/off, start now, test speed ×12 / ×60, live numbers, reset for another test run) and «تستر شود» on each player's page.
- App: weekend tab shows the hunt card only when the server shows a hunt to this player; `HuntScreen` (suspects with departure ring, evidence, the killer's chat, accusation, ending); local notifications for drops, messages, departures and the result.

# server 1.76.0: nightly cases c085, c086 (18 Nov 2026)

- Two new nightly cases from batch 3 of the idea bank: c085 «قاب رو به دیوار» (idea 3, style S2 impossible puzzle, puzzle type 16, villa_rain / family, difficulty 5, publish 22 Dec 2026) and c086 «سوت باغ شیشه‌ای» (idea 4, style S3 seemingly supernatural, puzzle type 13, lab / science, difficulty 5, publish 23 Dec 2026)
- Blind tests: c085 ~85%, c086 ~93%; no single card decides. Findings fixed in one round (see `docs/case-log.md`). Case-count tests are 86; the per-scene cap stays 6 (lab and villa_rain are now at it).

# server 1.75.0: nightly cases c083, c084 (18 Nov 2026)

- Two new nightly cases from batch 3 of the idea bank: c083 «نوبتی که نرسید» (idea 1, classic style, puzzle type 12, hospital / medical, difficulty 5, publish 20 Dec 2026) and c084 «برگه‌ی شماره‌ی پنج» (idea 2, style S1 cold case, puzzle type 17, school / art, difficulty 5, publish 21 Dec 2026).
- Blind tests: c083 ~90%, c084 ~92%; no single card decides. Findings fixed in one round (see `docs/case-log.md`). Case-count tests are 84; the per-scene cap is 6 (batch 3 fixes each case's scene).

# server 1.74.0: nightly cases c081, c082 (18 Nov 2026)

- Two new nightly cases from the idea bank: c081 «رزرو به نام مهمان» (idea 29, classic style, puzzle type 4 wrong victim, kitchen / business, difficulty 5, publish 18 Dec 2026) and c082 «نور زیرِ اسکله» (idea 30, style S3 seemingly supernatural, puzzle type 1 guilty knowledge, harbor / crime, difficulty 5, publish 19 Dec 2026), with their notify entries. Content only, no migration.
- Blind tests: c081 85-90%, c082 90%; no single card decides. All findings fixed in one round (see `docs/case-log.md`). Case-count tests are 82.

# server 1.73.0: nightly cases c079, c080 (18 Nov 2026)

- Two new nightly cases from the idea bank: c079 «صندوقِ خروج اضطراری» (idea 27, style S7 crime inside a crisis, puzzle type 11, subway / medical, difficulty 5, publish 16 Dec 2026) and c080 «نامِ مستعارِ شاهد» (idea 28, style S5 documents, puzzle type 2, library / crime, difficulty 5, publish 17 Dec 2026).
- Blind tests: c079 90%, c080 93%; no single card decides. All findings fixed in one round (see `docs/case-log.md`). Case-count tests are 80.

# server 1.72.0: faces spread over all cases, portrait lock removed (18 Nov 2026)

- Lock: `docs/portrait-release.json` rows now carry `first_build` 99 / `usable_from` 2026-11-18 (Amin raised the minimum app version), and the date check is removed from `tools/art_rules.available`, `test_case_uses_only_portraits_players_have` and `check_case.py`. A face with no recorded build is still refused.
- The 15 pending remaps from 11 Nov are applied (c003, c007, c020, c026, c029, c033, c038, c039, c043, c051, c055, c063, w002, w004, w007); `pending-remap.json` is empty.
- Spread: 200 innocent suspects in 80 cases got a different compatible face (same gender, age within 7, role, glasses/beard words in the text, no lookalike in the same cast, no repeat inside a case; culprits untouched, the culprit album is still unique). Before: 104 faces in use, one face up to 16 times; after: 178 faces, none more than 4 times (list in `docs/reviews/portrait-spread-20261118.csv`). Only portrait ids changed in case files.
- Writers: `tools/portrait_pool.py` lists compatible faces least used first; `docs/case-writing-rules.md` has the spread rule. More neutral faces are needed to stay under 2 uses per face.

# server 1.71.0: nightly cases c077, c078 (17 Nov 2026)

- Two new nightly cases from the idea bank: c077 «اعلامِ دوم» (idea 25, style S2 impossible, puzzle type 5 time trick, airport / travel, difficulty 5, publish 14 Dec 2026) and c078 «پارگی در سمتِ تماشاگر» (idea 26, style S6 conflicting accounts, puzzle type 6 staging, theater / art, difficulty 5, publish 15 Dec 2026), with their notify entries. Content only, no migration.
- Blind tests: c077 90%, c078 90%; no single card decides. All findings fixed in one round (see `docs/case-log.md`).

# server 1.70.0: admin panel back to the table look (17 Nov 2026)

- Panel: the old look is back (menu at the top, real tables on every screen, smaller text, emojis in the section names). The 15 Nov redesign (bottom tab bar, tables turned into small cards on phones, larger text) is dropped because it was harder to read. Everything added since stays: member numbers, hiding duplicate accounts, the nudge events and tool kit lines in the economy report, «→ فهرست».
- Only `server/app/admin_page.html` and the menu browser test (`server/tools/test_admin_menu.cjs`, back to the top-menu version) changed. No migration, no app build.

# server 1.69.0 / app 1.46.0+99: eight leagues (17 Nov 2026)

- Leagues: تازه‌کار، کارآموز، کارآگاه، کاردان، بازرس، سربازرس، سرپرست، اسطوره (`weekboard.LEAGUE_DEFS`, first profile ranks 0, 2, 4, 6, 8, 10, 12, 15; XP floors 0 / 550 / 1600 / 3200 / 5600 / 9000 / 13500 / 24000). Migration 0039 doubles every stored `week_leagues.league` (0,1,2,3 -> 0,2,4,6), so nobody changes league; the snapshot code builds all eight from the XP floors.
- Prizes: per league 60 / 40 / 25 coins (was 120 / 80 / 50 for four leagues), so the weekly bill stays 1000 coins. Settlement pays each of the eight leagues once, as before.
- App: the weekly board shows the eight shields in one row (chosen one large and lit, reached ones in colour, ahead ones grey; only the chosen name is written); the ID card and the profile ladder use eight shields and eight looks. League art renumbered (old 0,1,2,3 -> 0,2,4,6) and the four new shields moved from `assets/leagues/expansion/` to `assets/leagues/` (art registry updated).
- Server 1.69.0 must be live with this app: an older server sends only four leagues; the app still shows them (the shield look follows the league index).

# server 1.68.0 / app 1.45.1+98: free first case «intro01» (17 Nov 2026)

- Content: «انگشترِ لبِ پنجره» (sweet shop on Yalda night, difficulty 2, 3 suspects, 6 cards, proof e2 e4 e5), in `server/app/content/intro/`, outside the nightly schedule, the archive and the notify list. Two blind tests: 93% and 95%, no single card names the culprit; one ambiguity (white fingertips: flour or sugar) fixed.
- Server: `GET /v1/cases` returns `intro` (a case row) for a player with no solved case, or one who already opened it; `GET/hints/accuse` work on `intro01` like any case, free to open; normal solve rewards. `INTRO_CASE_ENABLED=false` hides and refuses it. No migration. `check_case.py` knows `intro01`.
- App: one card above tonight's hero, «پرونده‌ی اول · رایگان»; gone once solved. The stamp reads «پرونده‌ی اول».

# server 1.67.0 / app 1.45.0+97: «کمک کارآگاه», tool kit, minimal board header (16 Nov 2026)

- App: one «کمک» button on the case screen opens a sheet with all six helps, cheapest first (magnifier 35, hint 1 40, fingerprint 65, camera 100, hint 2 80, hint 3 120), a three-step hint ladder, and the price and plaque effect on every row. Tools and hint 1 never cost a plaque; hints 2 and 3 cost one.
- App: a quiet strip (once per case per player, closable, never blocking) suggests help after a long stall; the first case teaches the button with a spotlight; the last try shows a one-line reminder and the attempts as dots on the accuse screen.
- Shop: «کیف کارآگاه» tool kit (3 magnifiers + 2 fingerprint readers + 1 camera for 280 coins; singles cost 335). Short on coins leads to the coin packs. Note: the coin pack `coins_medium` is also titled «کیف کارآگاه» in the shop; rename one of them.
- Server: `POST /v1/tools/kit` with `request_id`: the player row is locked, the coin-log row `kit:<id>` marks "already paid", the debit cannot go below zero, stock is granted in the same transaction. 402 `not_enough_coins` with `need`, 503 `kit_disabled`. Config `TOOL_KIT_ENABLED` (default true), `TOOL_KIT_PRICE` (default 280); public config carries `economy.tool_kit`. Rate-limit route `tool_buy` policy. No migration.
- Server: the admin economy report shows help nudge events (shown / tapped / closed) from the existing events path.
- Leaderboard: the nightly header is one compact card: «N کارآگاه» with the fastest time and the mean in one line, no stat boxes.

# app 1.44.7+96: suspect sheet and archive filters (16 Nov 2026)

- App only, no server change (server stays 1.66.0).
- Suspect sheet: tall portrait frame on the right (first in RTL), then name, age, the one role line (`intro`) and two mark buttons (مشکوک / بی‌گناه, tap again to clear); then the speech bubble, the questions, and «یافته‌های ابزار» (camera / fingerprint findings for this suspect, one short line each with its icon, repeated sentences dropped, at most two sentences, display only). With a big font (scale 1.3 and up) or a narrow screen it stacks.
- Archive: one search field and ONE filter button with a count badge; its sheet has «اصلی», «موضوعی», «ترتیب», «پاک کردن همه» and «نشان بده · N پرونده». Options that would show nothing stay hidden. `archive_logic.dart` is unchanged.

# server 1.66.0 / app 1.44.6+95: board header, suspect list, new portraits (16 Nov 2026)

- Leaderboard (server): the daily header count («N کارآگاه»), the fastest time and the time summary now come from the SAME rows as the table (`_daily_conds`: solved tonight, ranked, visible player). Before, the header also counted unranked rushes. The header time is now the arithmetic mean (`daily.mean`, rounded seconds, only durations > 0); `daily.median` is still sent for old app builds. No migration.
- Leaderboard (app): shows «میانگین» (falls back to «میانه» from an old server); the «قرعه‌ی شبانه» block is removed from the info sheet and from the public rules page. The server code of the nightly draw (`rewards.py`) is left because the reward still exists.
- Suspect list and peek: one role line only (the fuller `intro`; the short `role` only for old cached cases), age next to the name.
- Art: 33 new neutral portraits (from `case-art-72-plus`) are registered in `kPortraits` (ids only, owner-approved); 8 staged scene backgrounds are in the asset bundle (`assets/scenes/staged/`), not used by any case yet. `usable_from` stays empty, so no case uses the new portraits yet.
- Not in this build (scheduled again): suspect sheet layout, archive filters, eight leagues, intro case, detective help.

# server 1.65.0: nightly cases c075, c076 (16 Nov 2026)

- Two new nightly cases from the idea bank: c075 «جمله‌ای روی بخار» (idea 23, style S3 seemingly supernatural, puzzle type 8 lying witness, snow_lodge / crime, difficulty 5, publish 12 Dec 2026) and c076 «بذرهایی برای نمایش» (idea 24, style S1 cold case, puzzle type 10 motive reversal, school / science, difficulty 5, publish 13 Dec 2026), with their notify entries. Content only, no migration.
- Blind tests: c075 88% / 88% / 90%, c076 85% / 90% / 93%; no single card decides. All findings fixed in three rounds (see `docs/case-log.md`).

# server 1.64.0: nightly cases c073, c074 (16 Nov 2026)

- Two new nightly cases from the idea bank: c073 «حسابی که دوبار بسته شد» (idea 21, style S5 documents, puzzle type 11 concealments after the crime, bazaar_night / business, difficulty 5, publish 10 Dec 2026) and c074 «تهدیدی برای مسافر دیگر» (idea 22, classic style, puzzle type 4 wrong victim, train / travel, difficulty 5, publish 11 Dec 2026). notify.json entries added; case counts in tests 72 -> 74. Content only, no migration.
- Blind tests: c073 90% / 92%, c074 88% / 90%; no single card decides. All findings fixed in two rounds (see `docs/case-log.md`).
# server 1.63.1: weekend case w009 «وزنه‌های سرِ جا» (16 Nov 2026)

- New weekend case w009 (format 3, publish Thu 2026-12-03, difficulty 5, lab / science) with its notify entry. Content only, no migration.
- Blind tests: day 1 leaning (75%, no single card decides), full case 93%; findings fixed in three rounds (see `docs/case-log.md`).

# server 1.63.0: nightly cases c071, c072 (15 Nov 2026)

- Two new nightly cases from the idea bank: c071 «همراهی که نسبت نداشت» (idea 19, style S6 conflicting accounts, puzzle type 2 hidden relation, hospital / medical, difficulty 5, publish 8 Dec 2026) and c072 «مسیرِ کوتاهِ طوفان» (idea 20, style S7 crime inside a crisis, puzzle type 3a cover crime, desert / science, difficulty 5, publish 9 Dec 2026). notify.json entries added; case counts in tests 70 -> 72.
- Blind tests: c071 85% / 85%, c072 92% / 93%; no single card decides. All findings fixed in two rounds (see `docs/case-log.md`).

# server 1.62.2: weekend case w008 «قایقِ برگشت» (15 Nov 2026)

- New weekend case w008 (format 3, publish Thu 2026-11-26, difficulty 5, harbor / business) with its notify entry. Content only, no migration.

# server 1.62.1: orphan count ignores hidden accounts (15 Nov 2026)

- «حساب‌های تکراری»: the «مهمان یتیم» number still counted accounts that were already hidden. It now counts visible accounts only. No migration.

# server 1.62.0: admin panel redesign, member numbers, hide duplicate accounts (15 Nov 2026)

- Admin panel, all screens: new calm look (bottom tab bar with a «بیشتر» sheet, tables become readable cards on a phone, fewer numbers per screen, extra charts folded away).
- Players list: «شماره‌ی عضویت» column and the sort «قدیمی‌ترین (از شماره‌ی ۱)», so the first accounts can be found.
- Duplicate accounts: pick rows (never a secured account, never one with a purchase, never the last of a device) and hide them. A hidden account is out of every list and count (`players.hidden_at`, migration 0038). After 30 days, if nobody used it, the button «حذف نهایی» deletes it for good; before that «برگردان» restores it. All three actions are rate limited and logged in the admin log.

# app 1.44.5+94 / server 1.61.3: fresh daily stats and a simpler desk (15 Nov 2026)

- Daily leaderboard totals, fastest and median are computed by one uncached SQL statement. Visibility, daily eligibility and ranked-time rules remain intact; concurrent solves cannot shift separate median reads. Pull to refresh and foreground resume reload the board.
- Missions are directly at the bottom of the desk; removed the More menu and its redundant shortcuts. Settings drops the news row, notification test and three About rows. Removed the shop coin-use list and its restrictive subtitle; prices, purchases and entitlements are unchanged.
- Regression coverage: immediate 15-to-17 solves, odd/even/tied medians, excluded unranked/zero times, and direct mission access at large fonts. Bazaar notes stay general. No migration.

# server 1.61.2: «سریع‌ترین» counts ranked solves only (12 Nov 2026)

- The ID card's `fastest` ignored retired quick puzzles but still counted a main case solved WITHOUT enough investigation (`ranked=false`, not on any board), which could show 10 seconds. It now counts ranked solves of main cases only. No migration, no app change.

# app 1.44.4+93: solve time on the daily board (12 Nov 2026)

- «برترها» · today's case: every row (and the podium) shows the detective's solve time under the plaques. The order was already plaques first, then less time; now the tie-breaker is visible. The «i» sheet says: more plaques first, equal plaques: less time, equal time: who solved first. An old server that sends no time shows plaques only.

# app 1.44.3+92: arrow directions (12 Nov 2026)

- «کارت من» rows and the weekend back button used the wrong icon names for RTL; fixed, with `rtl_icons_test.dart` and a rule in CLAUDE.md.

# server 1.61.1 / app 1.44.2+91: names fit, fastest solve counts main cases only (12 Nov 2026)

- Top list and ID card: a long name shrinks to fit instead of ending in «…».
- `fastest` on the player card counts only cases that exist in today's content (main nightly and weekend cases): rows of the retired quick puzzles (10-20 s) no longer become anybody's record.

# app 1.44.1+90: top list as designed, my card rows (12 Nov 2026)

- «برترها»: new header (big title, pill tabs), league cards with shields on the weekly board, winners' stage with prizes, one list card, floating «تو» bar with progress. Removed the «پرونده‌ی امشب» label, the «بیشترین پلاک و بعد کمترین زمان» line and «سریع‌ترین».
- «کارت من»: the big invite code at the bottom is gone (the code is on the back of the card); three rows instead: achievements (medals + latest), wardrobe, invite (opens the rules and the share button).
- Flutter pinned to 3.47.9 in the workflows.

# server 1.61.0 / app 1.44.0+89: the detective ID card, four-item bar, new top list (11 Nov 2026)

- «کارت من» is now a national-ID-style card dressed by the league (leather, steel, black and gold, royal blue): front with photo, name, rank, number and
  join month; back with the numbers, the QR of the store page, the invite code and the game's line. Tap to flip; the share icon sends the card as a picture.
  Under it: the four league shields (the current one large and lit, passed ones in colour, the ones ahead grey) and a thin progress line. The old
  honor shelf and the stat row are gone; achievements and the invite card stay.
- Bottom bar has four items: «میز کار»، «بایگانی»، «برترها»، «کارت من». The weekend case opens from its card on the desk (with a back arrow).
- «برترها»: tapping a detective brings up HIS card (with his three newest badges on medals) instead of the old sheet.
- `GET /v1/players/{pid}/card` adds `league`, `league_name`, `member_no`, `since`, `fastest` (ignores solves under 10 s) and `recent` (3 newest badges). Old fields stay.
- App: `qr_flutter` added. Tests: `server/tests/test_board_redesign.py`, `app/test/id_card_test.dart`, nav and board tests updated; `honor_shelf_test` removed.

# workflows: fewer GitHub Actions minutes (11 Nov 2026)

- The account ran out of Actions minutes («recent account payments have failed or your spending limit needs to be increased»).
- CI no longer runs again on `release`, `release-admin` and `screens` (the commit was tested on its branch) nor twice for pull requests; a newer push cancels the older run on the same branch.
- The admin menu browser test (about 10 minutes) moved to `admin-menu.yml` and runs only when `server/app/admin_page.html` or its test changes (or by hand).
- Server watch (`uptime.yml`) removed (Amin: not needed; 48 runs a day was most of the minutes); release APK artifacts kept 3 days instead of 7. The health card in the admin panel no longer lists it.
- Workflow-only change: it reaches `main` with the next push that really changes `server/`.

# server 1.60.0 / app 1.43.1+88: gift case for new detectives, sign out of an account (11 Nov 2026, urgent)

- Promo case (ad campaign): the free 48 hours are counted from each new detective's own signup while the admin window (the campaign, up to 168 h) is open;
  `GET /v1/cases` rows carry `free_until` (unix seconds, 0 = not a gift; gone once he opened, solved or lost it). Before, a viewer who installed late in
  the window had little or no time left. «پایان» in the panel still ends it for everybody.
- App: «پرونده‌ی هدیه‌ی تو» card on the home page under tonight's case (title, «رایگان برای تو · N ساعت دیگه», ✕ closes it for this launch) and the same card
  pinned at the top of the archive. Real data only: no `free_until`, no card.
- App: settings «خروج از حساب» (secured accounts only; a guest is sent to secure first) and a screen to log in to another account or start fresh.
- Tests: `server/tests/test_promo.py` (personal hours, free_until, kill switch), `app/test/gift_case_test.dart`, `app/test/sign_out_test.dart`.

# server 1.59.0 / app 1.43.0+87: UX pack release (11 Nov 2026)

- One release of the eight UX sessions (docs/ux-pack.md): an update reminder with a one-time thank-you gift, a next-case card and the starter-pack sheet after a solve,
  a clearer shop (value lines, a calmer voice), archive picks and the weekend tab, a leaner home with shared empty/offline/error states, a redesigned leaderboard, and the
  honor shelf in the profile with a stamp moment. Includes builds 85 and 86 (surname-only suspect chips); build 86 was never published.
- Detective-name errors for the new app (taken / length / characters / not acceptable), see server 1.58.1.
- Art: ten neutral male and eight neutral female portraits (head covering rule for women, `head_covering` in `docs/art-registry.json`), the watchmaker avatar with a headscarf,
  the portrait age and role contract (`tools/art_rules.py`, `server/tests/test_case_art_contract.py`). The new portraits are not used in any case before their `usable_from`;
  15 remaps are reported as pending until 25 Nov 2026 (the test then fails for real if they are still unresolved).
- Writer kit for a second Claude account (`docs/writer-brief.md`, `docs/handoff.md`, `docs/second-account-setup.md`, `server/tools/case_index.py`, `server/tools/check_case.py`).
- Deploy the server from Liara BEFORE publishing the APK; then set «آخرین نسخه» = 87.

# server 1.58.1: detective names: «taken» and «not acceptable» are different errors, no emoji or stickers (10 Nov 2026)

- `PATCH /v1/me` with `"name_errors": true` (the new app) answers 422 with one of `nickname_taken` (another detective has the name),
  `nickname_length` (2-16 letters), `nickname_chars` (emoji, stickers, symbols, invisible or control characters) or `bad_nickname`
  (a link, a blocked word, more than 6 digits). Without the flag (every older app) the answer stays `bad_nickname` for all of them, so old
  apps keep their text. Before, «taken» and «not acceptable» shared one code and one message.
- Allowed in a name: letters of any language, digits (Persian, Arabic or Latin), single spaces, ZWNJ and `_ . -`; at least one letter. Names
  that already contain an emoji are not touched until the player changes the name.
- `nickname` is bounded at 64 characters by the schema and checked at 2-16 in the handler (a stable code instead of a validation list).
- Tests: `server/tests/test_nicknames.py` (whitelist, codes for new and old apps, a refused name changes nothing). No schema change.

# server 1.58.0: nightly cases c069, c070 (10 Nov 2026)

- Two new nightly cases from the idea bank, written in the daytime at Amin's request (instead of the 23:00 session): c069 «جای خالی پشت شیشه» (idea 17, style S2 impossible crime, puzzle type 1 guilty knowledge, museum / art, difficulty 5, publish 6 Dec 2026) and c070 «دامادِ پشتِ نقاب» (idea 18, style S4 light humour, puzzle type 9 object biography, wedding / family, difficulty 4, publish 7 Dec 2026). notify.json entries added.
- Blind tests: c069 80% then 82% (difficulty 4, fair, no single card decides); c070 93% (difficulty 3) -> reworked, 85% (3.5) -> hardened again, 92% (3.5-4, fair). Every finding fixed (see `docs/case-log.md`).

# server 1.57.1: weekend case w007 «جای سخنران» fully rewritten (10 Nov 2026, urgent)

- Amin asked for a full rewrite of w007 with the same idea (idea 31, wrong victim). Same id, number, publish (Thu 19 Nov 2026), scene, category, title, suspects' names and portraits; every text is new: 18 cards (14 on day 1, 4 on day 2), statements, questions, reactions, tool lines, motives, hints, explanation.
- What changed for players: the whole chain is solvable on day 1 (who thought who was first, the 18:31 photos against the order of the work, who was really there, the hidden motive), day 2 proves it (the opened platform, a note written at 18:39, the inspection report, the contract signed the morning after). Fewer minute tables, more people: the culprit tries to stop the wrong person at the last moment; the day-2 newcomer is already seen on day 1 as an unknown man with a blue folder, so he is not "obviously innocent".
- Four blind tests (two day-1 runs, two full runs); final results day 1: 88%, difficulty 4; full: 95%, difficulty 4, fair. Every finding fixed (see `docs/case-log.md`).
- `notify.json` entry unchanged (same title and teaser still fit).

# server 1.57.0: nightly cases c067, c068 (9 Nov 2026)

- Two new nightly cases from the idea bank (ideas 15 and 16), difficulty 5: c067 «زنگ طبقه‌ی بی‌سکنه» (publish 4 Dec 2026) and c068 «بار برگشتی زمستان» (publish 5 Dec 2026), with notify texts and camera/print lines for every suspect. Case count tests now expect 68.

# server 1.56.0: admin panel in Tehran time, effect of a free case, a lighter overview (9 Nov 2026, urgent)

- **Tehran time everywhere in the panel** (web and admin app): every date and time (`fmtT`, day names, promo windows, next weekend case) is shown with `timeZone: Asia/Tehran`, whatever zone the phone has. Server day buckets were already Tehran days.
- **Effect of a free case:** `GET /admin/api/promo/impact` (read only, admin key) and a table «📈 اثر رایگان‌کردن» under the promo block in «🗂 پرونده‌ها», plus one line on the overview. Per window: signups while it was open, signups in an equally long stretch just before it (a comparison, not proof), detectives who opened the case free (ledger `promo:<case>`), how many of them were new in the window, solved, and buyers of coins among the window's signups. Indexed queries only (players by `created_at`, then ledger, progress and purchases by `player_id`), at most 5000 players per window, newest 10 windows. Tests in `tests/test_promo.py`.
- **Lighter overview:** «امروز تا الان» (new, active, opened, solved, purchases) against yesterday and the average of the 7 days before; 3 player cards; 4 charts instead of 8; the anti-cheat block is collapsed while it is green; the version table (it lives in «سلامت»), the loss/coin charts (they live in «اقتصاد سکه») and the useless «GitHub watch» card are gone.

# server 1.55.2: weekend case w006 «میهمان اتاق ۴۰۸» rewritten; portraits players have (9 Nov 2026, urgent)

- w006 (opens Thursday 12 Nov 09:00) fully rewritten by Claude Opus in format 3 and the house voice: a henna night in hotel Narvan, Shiraz; the grandmother of the bride changes her room from 408 to 411 and by morning her safe is empty. Day 1: 7 suspects, 8 cards, night-1 question «کی می‌گه تمام مدت پشت پیشخوان بوده، ولی نبوده؟»; day 2: the unbooked guest of 408 (newcomer) and 4 new cards. The old Gemini file had third-person reactions, a motive option that named the culprit and loose ends (the stolen bag never found). Blind tests: day 1 only 82% (culprit and motive right, difficulty 4), full case 92% (difficulty 4); fixes from both tests applied (night-1 question made unambiguous, money motive planted on day 1, the necklace is now found, wording). notify.json teaser updated.
- Portraits players have: w005 used faces shipped only from build 83, so players on older APKs saw drawn fallback faces. w006 uses only faces shipped since build 78. New file `docs/portrait-release.json` (+ test `test_case_uses_only_portraits_players_have`): a case may use a new portrait only from the day its build reached most players (`usable_from`, now 26 Nov 2026 for f_mid_waitress, m_mid_worker, m_mid_researcher). Bump it when Amin publishes a build with new faces.

# server 1.55.1: the admin player list shows the version the player really runs (9 Nov 2026)

- The «بازیکن‌ها» list and the version table showed `players.app_version`, which was set at sign-up and only refreshed at login (tokens last long, so it stayed e.g. 1 for players who run the newest build). The app already reports its real build at every start (`/v1/me/client` -> `client_build`). Now: that report also updates `app_version`; the list shows `client_build` when known; the version table (health) groups by the running build. No migration. Test in `test_ratelimit.py`.

# server 1.55.0: admin panel block «📲 بروزرسانی اپ» (9 Nov 2026, urgent)

- Tab «⚙ اقدام‌ها» in the admin panel (and the admin app, which shows the same page) now edits the update notice: «آخرین نسخه» (`latest_version`) and «حداقل نسخه» (`min_version`), with a live count of how many active players (last 30 days, by the build the app reports) would see the banner or be blocked, and the most common builds. No more API calls by hand.
- Safe: values 1..99999, `min_version` cannot exceed `latest_version`, a link must be http(s); raising `min_version` while active players would be locked out needs a second tap («بله، قفل کن», API `confirm_block`). Saving writes an `admin_log` row (`app_update`) and one log line; rate limit `admin_app_update`. API: `GET/POST /admin/api/app-update`.
- Old apps that never report a build (0) cannot show the banner; they are counted separately.
- Tests: `test_app_update_admin.py` (SQLite and PostgreSQL jobs). No migration, no APK. Deploy: redeploy from Liara.

# app 1.42.2+86: suspect cards under evidence also work for surnames (9 Nov 2026, urgent; app only, nothing under `server/`)

- Under every evidence card the app shows the suspects the card names; it only knew first names and full names. Newer cases (c041, c048 and several others) write only the surname («عبدی»، «حکیمی»), so their cards showed nobody. `suspectsNamedIn` now also matches a surname (3+ letters, only when it is unique among the suspects and not another suspect's first name, never inside a longer word). c041 goes from 0 to 9 cards with suspects, c048 from 0 to 7. Test: `named_surname_test.dart`.

# app 1.42.1+85 (build 84 was cancelled before upload; this contains it): new shop and a calmer streak reminder (8 Nov 2026, urgent; app only, nothing under `server/`)

- **Shop** (Amin approved the design on the canvas, 8 Nov): the starter pack leads (until it is bought; hidden when `no_ads`), then the VIP card (days left shown), the three coin bags with "حدود N پرونده‌ی بایگانی" and a "+N٪ بیشتر" label, then "با سکه چی می‌شه خرید؟" (hints from 40, archive from 100, streak insurance, wardrobe from 300) and a trust note. Every percentage is computed from the prices the app really shows (Bazaar's own price when it knows it, else the config); nothing is typed in. No timers, no struck-out prices.
- **Streak reminder**: now at **20:00** (one hour before the next case) instead of 22:30 (90 minutes after the case opened), only when a streak runs and the open case is unsolved. The three later-night reminders were removed: at most one extra notification a day besides the 21:00 one. Settings text updated. (The public privacy page still says 22:30; it changes with the next server push.)
- Accusation messages (Amin approved, 8 Nov): right person + wrong card «آدم درست رو گرفتی! ولی این مدرک دروغش رو ثابت نمی‌کنه. مدرک دیگه‌ای رو امتحان کن.»; wrong person «این آدم قاتل نیست. N فرصت دیگه داری.»; not enough investigation «این اتهام اثبات نشد؛ هنوز کافی تحقیق نکرده‌ای…» (still never says the person is innocent). The server logic is unchanged.
- CI: the UI-preview uploads no longer fail the job when GitHub's artifact quota is full (the failed upload used to SKIP the home-screen preview tests that follow) and keep files 1 day; the APK artifact keeps 7 days.
- Release workflow: the "upload-artifact" step no longer stops the build when GitHub's artifact storage quota is full (it blocked the GitHub release and the Bazaar upload on 8 Nov, build 83).
- Check of the streak after a missed night: the server already settles it against the calendar (`streakrepair.effective_streak`, tests in `test_night_streak.py`). The streak shows 0 the moment the NEXT case opens (21:00), not at midnight: the open case stays solvable for 24 hours by design.

# server 1.54.0: nightly cases c065, c066 (8 Nov 2026, ideas session 10 of 15)

- c065 «انصراف با جوهر آبی» (2 Dec, difficulty 5, S5 documents, the witness is the liar, office / medical) and c066 «گلدان‌های ردیف آفتاب» (3 Dec, difficulty 5, classic, motive reversal, school / science). Ideas #13 and #14 of batch 1.
- Blind tests with fresh Sonnet readers on public copies (tool lines included): c065 93%, 93%, 92%, 93%; c066 92%, 90%, 90%; no single card or line decides; every soft spot found was fixed in the files (three fix rounds). Notification teasers added; case count tests 64 -> 66.
- Deploy: redeploy from the Liara panel. No APK, no migration.

# server 1.53.4 / app 1.41.1+83: weekend portraits and small screen fixes (8 Nov 2026, urgent)

- Weekend portraits: the three missing painted faces (Siavash Namvar in w005, Ghasem Bayat and Zhila Pakzad in w006) now ship with the app, so they are no longer drawn by the fallback painter. In w005 four faces that did not fit (a baker's apron on a manuscript collector, a pastry apron on a night guard, ages 12-14 years apart) and in w006 the doctor's coat on a business rival were swapped for fitting portraits. Only `avatar.portrait` changed; no story text, culprit or proof.
- Weekend tab: «روز اول» and «روز دوم» are now two full-width blocks, one under the other, so the countdown to day two has room.
- Leaderboard, «پرونده‌ی امروز» tab: the header no longer repeats «پرونده‌ی امروز:» (the tab already says it); it shows the case title and «بیشترین پلاک و کمترین زمان».
- Arrows: the album strip and the «حسابت هنوز امن نیست» card on Home pointed the wrong way in the right-to-left layout; now like every other row.
- No migration.

# server 1.53.3: c043-c050 made clearer (8 Nov 2026, urgent)

- After the clarity audit, every fact a solution needs is now in an evidence card or the intro (not only in a suspect's answer): c043 the clasp facts and the 20:36 moment; c044 who fitted the window mesh and Aziz's whereabouts; c045 who made which seed envelopes; c046 the 15:52 radio call and Katayoun's mother; c047 Pak-niyat's carton claim and the lamp print; c048 the code moment at check-in and the ring's history; c049 the unlit boat at the ladder and the nine sets of nets; c050 the 20:40 intercom and the 85-minute road.
- Words that meant two things now mean one (lock/clasp, envelope/letter, office rooms, doors, card names); overloaded cards start with the decisive sentence; noise details removed; times aligned; confusable witness names changed (c046 guard, c048 three witnesses, c049 guard). c047's innocent exits moved a few minutes earlier so the candle window is not a one-minute call.
- Same culprits, proofs and difficulty. Fresh-reader blind tests: c043 85%, c044 88%, c045 92%, c046 90%, c047 90%, c048 90%, c049 90%, c050 88%; no single card names a culprit. No APK, no migration.

# server 1.53.2: c041 and c042 made clearer (8 Nov 2026, urgent)

- c041 «نمونه‌ای که از فرش نبود» (tonight): e4 now says plainly which piece went into the first envelope; e6 names what each envelope was («الف» Vakili's colour envelope, «ب» the lab envelope); e9 says the carpet itself matches the certificate; a noise detail (printed numbers) removed. Blind test: s3 at 88%, clarity 3/5.
- c042 «پیوستِ نسخهٔ چهار» (9 Nov): the file codes R3-22/R4-71 became «نسخهٔ سه/چهار»; the certificate-on-disk fact moved from e2 to e3 with a one-line mapping (body, lid name, disk, certificate); e5 says the 22:50 approval came two minutes after the 22:48 change; the vague last line of the intro was replaced. Blind test: s2 at 90%, clarity 3/5 (was 2/5).
- Same culprits, proofs and difficulty. No APK, no migration.

# server 1.53.1: c040 «لیوانِ رزروشده» made clearer (8 Nov 2026, urgent)

- Amin found the case hard to follow. The key fact (Aram's flag by the left cup, Georg's by the right) was only in one of Nare's answers; it is now in card e6, which also says the leaking cup was the left one.
- Removed the triangle/circle label shapes (they played no part in the proof), made the intro say Aram took the intact cup, added a one-line summary of the two unattended moments to e3, Nare now remembers the closing order (matching the film), Lida's folder is shown on the table, and the explanation mentions her print on Georg's flag.
- Same culprit, proof and difficulty. Blind tests after the change: s1 at 90% and 92%, no single card names her. No APK, no migration.

# server 1.53.0: nightly cases c063, c064 (7 Nov 2026, ideas session 9 of 15)

- c063 «شکست برای کس دیگر» (30 Nov, difficulty 5, S6 conflicting accounts, wrong victim, lab / science) and c064 «چتری که خشک برگشت» (1 Dec, difficulty 5, S7 crime inside a crisis, object biography, villa_rain / family). Ideas #11 and #12 of batch 1.
- Blind tests with fresh Sonnet readers on public copies (tool lines included): c063 93% -> 92%, c064 90% -> 88%; no single card or line decides; every soft spot found was fixed in the files (two fix rounds). Notification teasers added; case count tests 62 -> 64. The scene cap in test_content.py is now 5 (the idea bank fixes each case's scene; lab and villa_rain were already at 4).
- Deploy: redeploy from the Liara panel. No APK, no migration.

# server 1.52.0: nightly cases c061, c062 (3 Nov 2026, ideas session 6 of 15)

- c061 «خطی که هنوز خشک نشده بود» (28 Nov, difficulty 5, S1 cold case, guilty knowledge, library / family) and c062 «تخت آماده، وسیله‌ی ناآماده» (29 Nov, difficulty 5, S2 locked room, silent theft, hospital / medical). Ideas #9 and #10 of batch 1.
- Blind tests with fresh Sonnet readers on public copies (tool lines included): c061 93% → 93% → 90% → 90%, c062 95% → 92% → 90% → 92%; no single card or line decides; every soft spot found was fixed in the files. Notification teasers added; case count tests 60 -> 62.
- Deploy: redeploy from the Liara panel. No APK, no migration.

# server 1.51.1: nightly cases c047-c050 rewritten in the house voice (3 Nov 2026, urgent)

- c047 «شمع روی قفسه» (14 Nov, time trick, culprit s1), c048 «کلید شماره‌ی دو» (15 Nov, object biography, culprit s3), c049 «پنج مظنون، یک راست‌گو» (16 Nov, helpful witness is the liar, culprit s5; title no longer says «نفر»), c050 «ترتیب ورود» (17 Nov, time trick, culprit s5). Same ids, dates, scenes, categories, suspect ids and avatars; story, names, cards, questions and tool lines rewritten with the c026-c046 method (one true timeline, no single card names the culprit, no presumed questions, unique names; the old drafts' clashing names are gone).
- Blind tests with fresh Sonnet readers (public copy, tool lines included): c047 96%, c048 93%, c049 90%, c050 82%; every soft spot they found was fixed in the files (c048 difficulty 5 -> 4 because elimination alone solved it; c050 the culprit's real departure time is now shown by the agency receipt).
- Notification teasers of c049 and c050 updated. No code change.
- Deploy: redeploy from the Liara panel BEFORE 14 Nov. No APK, no migration.

# server 1.51.0: nightly cases c059, c060 (2 Nov 2026, ideas session 5 of 15)

- c059 «تماشاگر ردیف خالی» (26 Nov, difficulty 5, S3 seemingly supernatural, shadow staged scene, theater / art) and c060 «داور بی‌قاشق» (27 Nov, difficulty 4, S4 light humour, victim stages the scene, kitchen / travel). Ideas #7 and #8 of batch 1.
- Blind tests with fresh Sonnet readers on public copies (tool lines included): c059 90% then 90%, c060 85% then 88%; no single card or line decides. Every soft spot found was fixed in the files. Notification teasers added; case count tests 58 -> 60.
- Deploy: redeploy from the Liara panel. No APK, no migration.

# server 1.50.1: nightly cases c043-c046 rewritten in the house voice (2 Nov 2026, urgent)

- c043 «قطعه‌ای که جا ماند» (10 Nov, guilty knowledge, culprit s4), c044 «پنجره‌ای که راه خروج نبود» (11 Nov, staged scene, culprit s1), c045 «پشتِ تصویرِ باران» (12 Nov, motive inversion, culprit s5), c046 «امضای زیرِ نامِ دیگری» (13 Nov, hidden relationship, culprit s2). Same ids, dates, scenes, titles, suspect ids and avatars; story, cards, questions and tool lines rewritten with the c026-c042 method (one true timeline, no single-card giveaway, no presumed questions, unique names).
- Blind tests with fresh Sonnet readers on a public copy (tool lines included), then every soft spot found was fixed in the files (times, dangling names, missing links such as the culprit's mother in c046, the planted chain's reason in c043, the window sketch in c044) and a second blind round was run.
- c043 notification teaser updated. No code change.
- Deploy: redeploy from the Liara panel BEFORE 10 Nov. No APK, no migration.

# server 1.50.0: promo case (free for 48 hours for a new detective) and a page for every case (2 Nov 2026)

- Amin's campaign: an ad video plays the opening of a good old case; the viewer installs, wants the answer and must not meet a coin wall on his first night.
- **Promo window** (`services/promo.py`, kept in the config row `promo_cases`: no table, no migration). Admin panel, tab «پرونده‌ها», block «پرونده‌ی تبلیغی»: type a case id (c020), hours (default 48, 1-168), «شروع». While the window is open that archive case costs **0 coins** for an account younger than 3 days (`welcome.NEWBIE_DAYS`). Older accounts, a case the player already LOST (reopen price) and every other case keep the normal price. Once opened it stays open for him.
- Opening writes the ledger line `promo:<case>` (not `unlock:`), so the first-days archive offer (50 coins) is not used up, and no mission/achievement credit is given. Double tap pays and counts once (same lock as a normal unlock). At most 10 windows open at once; the list keeps 40 rows; a malformed row is ignored (nothing becomes free by accident).
- Not allowed as a promo: tonight's case (free for everybody), a story chapter, an unpublished case, a weekend case that is still live.
- **Public page `/c/<case id>`** (c001-c999, w001-w999): title, difficulty, suspect count, the opening text the app also shows, a Cafe Bazaar button and, while a window is open, «رایگان برای کارآگاه‌های تازه · N ساعت دیگر». Unknown, story, unpublished or still-live weekend ids go to `/`. This is the link to put under an ad video.
- App (next APK, not required for the server): a free case shows «رایگان» instead of «۰ سکه». Without it the old app shows «۰ سکه · باز کن», which still works.
- Not built (needs an APK build change): opening the app straight on the case from the link. The player installs, then finds the case in «بایگانی».
- Admin rate policy `admin_promo`. Tests: `tests/test_promo.py`.
- Deploy: redeploy from the Liara panel. No migration.

# server 1.49.0: nightly cases c057 and c058 (1 Nov 2026, ideas session 4 of 15)

- c057 «نامی در حاشیه‌ی مقاله» (publish 24 Nov 2026, idea #5, style S5, hidden relationship) and c058 «سه جای خالی روی میز» (publish 25 Nov 2026, idea #6, classic, concealments after the crime). Difficulty 5 both.
- Blind tests (Sonnet helper, public copy with tool lines): c057 s4 at 90%, c058 s3 at 90% after one fix round; no single card decides. Notification teasers added; case counts in tests updated to 58.
- Deploy: redeploy from the Liara panel. No APK, no migration.

# server 1.48.1: weekend case w005 rewritten in format 3 (1 Nov 2026, urgent)

- w005 «نسخه‌ی خطی که دو بار گم شد» (live Thursday 5 Nov 09:00) was still in the old format 2 with flat prose, a culprit named almost by one card and «چرا و چطور» options that carried names. Rewritten by Claude Opus into format 3 like w004/w007: «روز اول» Thursday 09:00 and «روز دوم» Friday 09:00 (`at_hours` 24), closes Friday 21:00; seven suspects on day 1 and one newcomer on day 2 (Kamran, the catalogue photographer, who saw a man leave the reading hall); day-1 question «کی می‌گه از شک به اصالت دیوان خبر نداشت، ولی داشت؟» (the director, card e4); four nameless why/how options; 15 cards (8 + 7); house voice; every suspect has a secret that is not the crime; camera/print lines rewritten to be useful facts. Same id, publish date, scene, category, title and culprit (s3, code-drawn portrait).
- Fixed the old soft spots: the culprit is now placed in the building in the 22:35-23:05 window by the reading-hall door log, the key and the bin are explained, the original's absence is stated.
- Blind tests: day 1 alone about 50% on the culprit (runner-up the director 15%), no single card decides; liar question 90%. Full runs 93% and, after the fixes, 96% via e15/e9 (fake), e6 (handling), e5+e10 (guilty knowledge), e11 (card 1742 at 22:44 and 07:58); difficulty 4 by the reader (field 5). Every issue the readers found was fixed in the file and re-checked.
- Deploy: redeploy from the Liara panel BEFORE Thursday 5 Nov 09:00. No APK, no migration.

# server 1.48.0: purge of worthless accounts in the admin panel (1 Nov 2026, urgent)

- Admin panel, «بازیکن‌ها» → «🧹 پاک‌سازی»: shows the accounts that are CERTAINLY worth nothing, with the reason, and deletes them after a preview and a confirmation. Nothing is automatic. A row qualifies only when it is a guest (no e-mail/phone), not a tester or banned, and holds nothing: no solved or even opened case, no purchase, no comment, no XP/stars/streak/warrants/VIP/no-ads, coins not above the starting gift, it invited nobody and was not invited. Plus one of: **abandoned** (created and last seen over 14 days ago), **orphan** (same device id as an account with e-mail/phone, at least a day old), **smoke** (load-test rows «smoke-load-…», at least a day old).
- Safety: every id is re-checked inside the transaction under the player lock (a stale panel cannot delete someone who has acted since), at most 200 rows per call, `confirm: true` required, strict fail-closed limit `admin_purge` (5/min), one `purge_players` line in the admin log (count and short ids), one structured log line. All tables with a `player_id` are cleaned (also the ones without a foreign key: coin log, events, nickname claims, week leagues…).
- If a deleted device comes back, its saved login is refused (`wrong_login`) and the app registers a new guest by itself (api.dart `_login`), so no player is blocked.
- API: `GET /admin/api/purge-preview` (read only), `POST /admin/api/purge` (`ids` optional, `confirm`). Tests: `tests/test_purge.py` (every protection, orphan/abandoned/smoke, dependents, bounded batch, deleted login refused), also on PostgreSQL.
- Deploy: redeploy from the Liara panel. No migration, no APK.

# server 1.47.0: real users vs. throw-away rows in the admin panel (1 Nov 2026, urgent)

- Amin: the player count overstates real people (two «مینا» rows for one phone). Cause found: the app's `device_id` is a random id kept in the app's own storage, NOT a hardware id; clearing data or reinstalling makes a new id and a new guest row, so the old row never shares a device id with the new one. The earlier «حساب‌های تکراری» check (same device id) only catches the newest orphan.
- New grouping (`services/real_users.py`, read only, nothing is deleted or merged): **real** (solved a case or has a granted purchase), **tried** (opened a case, never solved, never paid), **empty** (never opened a case), **duplicate** (probably the same person as a newer row), **excluded** (tester, banned, load-test «smoke-load-» rows). Duplicate rules: (a) a guest with no solved case sharing the device id of a row that has an e-mail or phone; (b) two rows whose e-mail names (letters only, at least 5) start the same, e.g. maryam / maryamfarzaneh, where the older row went quiet by the time the newer one was created. Excluded rows are never marked.
- Admin panel: the home screen cards now show real / active-7-days / tried / empty / probable duplicates / excluded; «بازیکن‌ها» opens on «واقعی» with a group filter and a «گروه» column (with the reason for a duplicate). `GET /admin/api/real-users`; `GET /admin/api/players?segment=`.
- Limits: a row from an old app with no e-mail and a different device id cannot be linked (nothing connects it); it drops out of «active» after a few days. Examines the newest 20 000 rows. Tests in `tests/test_real_users.py` (also on PostgreSQL).
- Deploy: redeploy from the Liara panel. No migration, no APK.

# server 1.46.0: wider gaps between detective ranks (1 Nov 2026, urgent)

- Amin: the gaps between ranks were too small. The 19 XP thresholds are raised (first steps about 2.5x, top about 1.6x): 0, 250, 550, 1000, 1600, 2300, 3200, 4300, 5600, 7200, 9000, 11000, 13500, 16500, 20000, 24000, 29000, 36000, 50000 (was 0, 100, 200, 400, 600, 900, 1300, 1900, 2500, 3300, 4200, 5300, 6500, 8000, 10000, 12500, 15000, 20000, 30000). Titles and the number of ranks are unchanged. A 3-star nightly case is about 75 XP, so the first rank-up takes about 4 nights instead of 2.
- Nobody is demoted: migration `0035` (data only, same SQL on SQLite and PostgreSQL, run once by Alembic; do not run its SQL by hand twice) lifts every player to the NEW threshold of the rank they held under the OLD table; their progress inside the rank starts again at its bottom. XP is never lowered.
- Leagues follow the rank index, so they keep the same ranks: «کارآگاه» league from 1600 XP, «بازرس» from 5600, «سرپرست» from 13500. Achievements and avatar frames look ranks up by index/title, so they are unchanged. The app reads the table from `/v1/meta`, no app change.
- Tests: `test_rank_table`, league thresholds, and a migration test (every rank kept, never lowered).
- Deploy: redeploy from the Liara panel (the migration runs at start). No APK.

# server 1.45.1: two new cases c055, c056 (31 Oct 2026)

- c055 «هدیه از کدام طرف آمد؟» (publish 22 Nov 2026, conflicting accounts, difficulty 5) and c056 «محموله‌ای که نباید نجات پیدا می‌کرد» (publish 23 Nov 2026, crisis, difficulty 5). Ideas 3 and 4 of the idea bank. Fresh blind tests: c055 s5 95%, c056 s2 93%, no single card decides.
- No migration. Redeploy from Liara; content only.

# server 1.45.0: two new cases c053, c054 (31 Oct 2026)

- c053 «رضایت‌نامه‌ای برای سال بعد» (publish 20 Nov 2026, cold case, difficulty 5) and c054 «حجمی که کم نشد» (publish 21 Nov 2026, locked-room, difficulty 5). Ideas 1 and 2 of the idea bank. Fresh blind tests: c053 s3 80-85%, c054 s1 90%, no single card decides.
- No migration. Redeploy from Liara; content only.

# server 1.44.2: c039, c040 re-reviewed (Astra cases, 31 Oct 2026)

- c039 «کیفِ کنار پنجره» was rebuilt. The old version had dense, lawyer-style cards (±50 g tolerances, bag volume in litres, an 80-second room interval explained three times). One CCTV card plus the card list named the carrier without the weight trick, and the explanation ran to about 500 words. It now has one plain timeline. The scale slip shows the handbag weighed 1.7 kg at 20:14, while the five money bundles weigh about 5 kg, so the money was gone before the scale and the shelf or empty-counter trail is false. A corridor camera shows the bag handed to a man with the night's only orange guest card (no. 7, activated at 19:50). That breaks Zarei's claim that he arrived at 20:40.
- c040 «لیوانِ رزروشده» was tightened. The cards now give clock times, and the pantry film no longer shows which label shape was closed first. The case now turns on the wrong victim: Aram drank Georg's cup, so the naive reading (Aram's own cup, open until 19:14, Rafael's hidden hand) points the wrong way. Dangling questions were removed (a "drawer report", "copying tools"), «گورگ» was changed to «گئورگ», and the intro wording was fixed.
- All tool lines in both cases were rewritten under rules §10b. Culprits and publish dates are unchanged. Fresh blind tests rated c039 2.5-3/5 and c040 4/5. Details are in `docs/case-log.md`.

# server 1.44.1: c041, c042 re-reviewed, c025 re-checked (Astra series c025-c042 closed, 31 Oct 2026)

- c041 «نمونه‌ای که از فرش نبود»: one timed truth for the two samples and two envelopes; plain cards; fixed questions that presumed things the suspects never said, the buyer's colour-sample lie made testable, Rana/Shida gap closed, «شهر سروان» removed, new §10b tool lines. Culprit and publish date unchanged.
- c042 «پیوستِ نسخهٔ چهار»: rebuilt as one clear chain (certificate on disk -> disk swap at repair -> handover by body number -> the only expense approval), removed the swapped-own-laptop hole, two «sister company» threads, Hamed's self-contradicting statement, witness «رعنا» (same name as c041), «شهر سروان»; new §10b tool lines. Culprit and publish date unchanged.
- c025 (already published 23 Oct): only real errors fixed: the doctor handed medicine to Mahnaz while she was out, the gift box went to Siavash's own car (now his father's), Siavash denying what his own statement said, a question presuming Zari's words, who posted the will in the family group, proof cards now e5+e8+e9 (was e9 only; players who chose e9 stay correct).
- No migration. Redeploy from Liara is optional (content only; c041/c042 open 8-9 Nov).

# server 1.44.0 + app 1.41.0+82: streak insurance by the night, board order, lost weekend case, weekend days (31 Oct 2026, one slot)

- **A. App: confirm before leaving.** Android back on the home tab asks «می‌خوای از برنامه خارج بشی؟» («بله» leaves through the injectable `MainShell.exitApp`, «خیر» closes). Back while the dialog is open means «خیر»; two quick presses never stack two dialogs. Other tabs still go home first.
- **B. Server: streak insurance like Duolingo.** New pure function `streakrepair.effective_streak(player, now) -> (streak, freezes, covered, broken)`: the night a daily case is missed one insurance is spent THAT night (the profile shows it at once) and the night counts as a night of the streak; with no or not enough insurance the streak shows 0 at once (all-or-nothing, insurance untouched). Used for display everywhere (`profile_out`, the board flame `LiveStreak`, the accuse answers) with NO write on GET. The stored fields are settled (`streakrepair.settle`) under the player lock in the existing write paths: solve, buy insurance, repair. Insurance bought AFTER a miss never covers it (the break is marked in `player.stats["streak_broken"]`; the stored streak stays so the repair offer still knows it). Streak bonus (every 7), badges, milestones and warrants now fire by CROSSING a step above `stats["streak_paid"]`, so a jump over 7 pays once, never twice. One log line per decision (`streak_insurance decision=spent|broken`), no personal data. Tests: `tests/test_night_streak.py` (also on PostgreSQL in CI).
- **C. Weekly board order.** New default `WEEK_RANK_MODE=points`: plaques first, then nights solved, then nights solved on their own night, then less total time, then older account. 10 plaques over 4 nights beat 8 over 5. `WEEK_RANK_MODE=consistency` restores the order of 22-31 Oct. `my_standing` uses exactly the same keys and tie-breaks as `standings`; the prize settlement uses the same standings. App «i» sheet and the privacy page say: «اول پلاک، بعد تعداد شب‌ها، بعد شب‌های سر وقت، آخرش سرعت».
- **D. Lost weekend case.** The weekend screen, the home weekend card and the case screen (402 `locked` + `lost`) now show «این بار نشد» and «فرصت دوباره · N سکه» with the archive's confirm flow (price_changed, not enough coins -> shop) and one line that the second chance does not count for the weekly board. Server: the weekend second-chance price is 1 x the weekend archive price (170-370, `WEEKEND_LOST_REOPEN_FACTOR = 1`; daily/archive stay 2 x); a paid second chance on the live weekend case pays archive coins, no early bonus and stays unranked (it never counts for the weekly board). The list shows the archive reward for such a row.
- **E. Weekend days.** «شب اول / شب دوم» of the weekend case became «روز اول / روز دوم» in the app, achievements (display names only), admin page and docs. From w005 (publish 2026-11-05) chapter 2 opens FRIDAY 09:00 (`at_hours` 24 in w005, w006, w007); the case still closes Friday 21:00, so day 2 lasts 12 h. Validator: a format-3 case published on or after 2026-11-05 must have chapter 2 at `at_hours` 24 (w004 and older exempt). `weekend_schedule()` text names day 2. Chapter-2 texts of w005/w006 start «صبح جمعه»; w007 titles and one «دیشب» reworded; clue chains unchanged.
- Deploy: redeploy the server from Liara BEFORE Thursday 5 Nov 09:00 (w005 opens with the new timing), then check `https://gaamly.ir/health` without a VPN. Game APK build 82 from the same commit. No migration.

# server 1.43.2: admin «ریست پرونده» (30 Oct 2026, urgent)

- Admin panel, player page, button «↺ ریست پرونده»: type a case number, see what will be cleared (result, stars, wrong accusations, hints, tools, first guesses, comments, weekly-board place), then confirm in two steps. It puts that ONE case back to «not played» for that ONE player, so the player can solve it again: progress row (solved/failed, stars, attempts, hints, time, notes, first guess), tools used, first guess, the player's comment/rating (and replies under it). The weekly board is computed from solved rows, so the place disappears with them. `cases_solved` and `stars_total` go down by that solve.
- Kept on purpose: coins already paid (no refund), an archive unlock (no second payment), streak, XP, achievements. The case id is remembered in `player.stats["reset_cases"]` (newest 100): solving it again pays no coins, XP, warrants or mission/achievement counters, and the weekend «کی دروغ می‌گه؟» reward is not paid twice (anti double-farming).
- API: `GET /admin/api/players/{id}/case-reset?case_id=` (preview, read only) and `POST` (body `case_id`, `confirm: true`; one transaction under the player lock; limit `admin_case_reset` 10/min). One `AdminLog` line `case_reset`. Story chapters are refused (`story_case`). Tests in `tests/test_case_reset.py`.
- Deploy: redeploy from the Liara panel. No migration, no APK.

# server 1.43.1: weekend case w004 showed every suspect as «۰ ساله» (29 Oct 2026, urgent)

- w004 «کاروانسرای آخر خط» (live since Thursday 09:00) had the eight ages written as text ("49"), not numbers, since its format-3 rewrite on 27 Oct; the app reads a number and showed «۰ ساله» for everyone. Fixed in the file. The case loader now refuses any suspect whose age is not a whole number 10-99 (cases and weekend cases), with a test, so CI stops such a file before release. All other case files were checked: only w004 had it.
- Re-read of w004: the time-lapse card (e9) did not list Qasem, who crossed the courtyard twice during his own two absences (blanket to room 1, the generator room); added. Mansour said the pantry was locked «from ten», although he moved the flour bag in it at 23:45; now «شب‌ها قفله». Clue chain, culprit and answer unchanged, so no new blind test.

# server 1.43.0: whole test suite on PostgreSQL, duplicate-accounts screen (28 Oct 2026)

- CI: new job `server-postgres` runs the WHOLE server suite (`pytest -q`) on a PostgreSQL 16 service container, next to the unchanged SQLite run in job `server`. `wallet-postgres` keeps the concurrency races (`tests/test_wallet_concurrency.py`). Rule: every new query is tested on PostgreSQL in CI. Reason: on 28 Oct 2026 `GET /v1/cases` was a 500 for every new account on Liara (server 1.41.3-1.41.6) because SQLite accepted a GROUP BY that PostgreSQL refuses.
- Tests: `new_player` now makes a brand-new guest by default (created just now, no email, no phone); tests that need the normal rules pass `aged=True`. New `tests/test_first_run_smoke.py` walks the first run of a new guest (config, case list, today's case, three leaderboards, me, album, inbox, feed, missions, achievements, avatars, referrals); every answer must be 2xx on both databases. Service tests that used a private SQLite file now use a private database of the same kind as the suite.
- Admin: duplicate accounts (read only). A device id shared by 2+ player rows is probably one person counted twice (a secured player signs in on a new phone: the app first made a guest row, then the old account took the same device id). Overview cards «کارآگاه‌های واقعی (تخمین)» and «مهمان یتیم», and a list under «بازیکن‌ها» → «حساب‌های تکراری» with the groups (secured row, orphan guests, others). Nothing is deleted or merged. Bounded to 200 groups; `GET /admin/api/duplicate-accounts` and `/summary`.
- Deploy: redeploy from the Liara panel. No migration, no APK.

# server 1.42.1: weekend case w007 «جای سخنران» (28 Oct 2026)

- New weekend case w007, format 3, Thursday 19 Nov 2026 (publish 2026-11-19, opens 09:00, 36 h). Idea 31 of the idea bank, style S6 (contradicting narratives), puzzle type 4 (wrong victim), scene hotel, category art, difficulty 5. Eight suspects (one newcomer in night 2), 16 cards, night-1 question «کی دروغ می‌گه؟», four «چرا و چطور» options. Push notification text added to `notify.json`.
- Deploy: redeploy the server from the Liara panel to publish it. No app change, no migration.

# app 1.40.6+80 / server 1.42.0: names from home, Bazaar helpers (28 Oct 2026, urgent)

- App: the name in the home header opens the name sheet (pencil icon, brass while the name is still the random «کارآگاه1234»); the dice button suggests names («روباه تیزبین»…); a one-time home card after the first solved case asks for a name; the profile uses the same sheet; a taken name says «این اسم قبلاً انتخاب شده…». No coins are paid for choosing a name.
- App: the update button tries Bazaar's in-app update sheet (`bazaar://details/modal`), then the Bazaar page, then the web link. A rating card («از بازی راضی بودی؟») shows on the home screen only after a 3-star solve by a player with 3+ solved cases, at most once every 30 days, never again after the button; it opens the Bazaar app page (the direct review intent needs a native change and was left out). Bazaar build only.
- Server/admin: «⭐ نظرات بازار» tab: the latest Bazaar reviews (filters «بدون پاسخ», «امتیاز ۱ تا ۳»), and a reply box (5-500 characters; Bazaar approves replies before players see them). Needs `BAZAAR_API_SECRET`. Bazaar problems show as a Persian line, never break the panel. Rate-limited (`admin_reply`), cached 60 s.
- Release: after the APK is built the workflow sends it to Pishkhan as an unpublished release when the GitHub secret `PISHKHAN_API_TOKEN` exists (`app/tools/bazaar_upload.sh`, notes from `docs/bazaar-release-notes.md`). It never publishes; the step never fails the build.

# server 1.41.7: new players got a 500 on the case list (28 Oct 2026, urgent)

- Bug from 1.41.3 (first-days offers): for every account younger than 3 days `GET /v1/cases` (and the album, unlock and case calls that price a case) failed with a 500 on PostgreSQL, so a new player saw «هنوز پرونده‌ای روی گوشیت نیست» as if offline. Cause: `welcome.offers_for` grouped by `substr(reason, 1, 7)`; asyncpg binds the numbers as different parameters in the select list and in GROUP BY, PostgreSQL treats them as two expressions and refuses. SQLite (CI) accepts it, and the Postgres wallet tests used 100-hour-old accounts, so nothing caught it. Now two plain SUM(CASE) aggregates; new test `tests/test_welcome_pg.py` runs in the wallet-postgres CI job with a brand-new account. No migration, no APK.

# app 1.40.7+81: public-DNS fallback removed, failure code on the offline page (28 Oct 2026, urgent)

- Amin's phone showed the offline page again on build 80 although the server was fine. Build 80 had one networking change (a custom connection factory that asked a public DNS over HTTPS when the phone's DNS failed). It could not be proved to be the cause and could not be tested here, so it is REMOVED completely (`net_fallback.dart` and its test are gone; the app uses the plain HTTP client again).
- Real cause of the «هنوز پرونده‌ای روی گوشیت نیست» reports found earlier the same day: server 1.41.3-1.41.6 answered 500 on GET /v1/cases for every account younger than 3 days on PostgreSQL (fixed in server 1.41.7). A new account is exactly who opens the app for the first time, so it looked like «no internet». The Xiaomi/Huawei theory was not confirmed.
- New: under the offline message on the home page a small line «کد خطا: dns / tls / timeout / refused / network / html / http503 / other» shows why the server was not reached (no address or personal data). Ask the player for that code.

# app 1.40.6+80: connection fallback for phones that show «offline» (28 Oct 2026, urgent)

- Some phones (seen on Xiaomi/Huawei and some operators) showed the «هنوز پرونده‌ای روی گوشیت نیست» page although the browser opened the site. Suspected cause (not reproduced): the phone's own DNS or IPv6 route fails for the app while the browser uses a public DNS over HTTPS. New `services/net_fallback.dart`: the normal path stays first; only when the phone's DNS fails or answers a private/filter address, the app asks a public DNS over HTTPS (1.1.1.1, then 8.8.8.8), connects to that address (TLS still checks the name `gaamly.ir`), keeps it for 10 minutes and remembers the last good address. Phones that already work are not touched. whats_new release 80. App only: no server change.

# server 1.41.6: unique detective names (28 Oct 2026, urgent)

- Two detectives can no longer have the same name. A name is compared by a key (`app/nicknames.py`): case, spaces, punctuation, zero-width joiners, Arabic/Persian letter variants and digit scripts are ignored, so «علی»، «علي»، «Ali» and «ali » are the same name. New table `nickname_claims` (key is the primary key, so two simultaneous requests cannot both win); changing a name frees the old one; deleting the account frees it too. A refused name answers 422 `bad_nickname`, which every app build already shows as «این اسم قابل قبول نیست», so no new APK is needed. The random default names «کارآگاه1234» are never claimed. Existing duplicates keep their names: the migration (0034, additive) claims each existing name for the oldest account that has it; the others rename whenever they like.

# server 1.41.5: c037, c038 re-reviewed (Astra cases, 28 Oct 2026)

- c037 (now «جعبه‌ی روبان‌آبی») and c038 «شش نمره‌ی اضافه»: both had dense, lawyer-style puzzles, and c038 had a shortcut that named the culprit. Each is rebuilt into one plain, true timeline. c037: a glitter cannon at 23:15 shows the gift box left during the dance, not during packing. c038: the order of the stacked review forms shows who wrote the fake request. Dangling references are removed and the explanations run to about 240-250 words. The tool lines are rewritten under rules §10b. Fresh blind tests rate both 3/5. Details are in `docs/case-log.md`. Culprits and publish dates are unchanged; the notification texts are updated, and the c037 title changed.

# server 1.41.4: a refused purchase no longer locks the token (28 Oct 2026, urgent)

- A player paid for `vip_monthly` in Bazaar (approved there) but the app kept saying rejected, after the 1.41.1 fix had already fixed it for the others. Likely cause found in the code: the earlier REFUSED attempt had stored the token as a `rejected` row under the account that tried first, and any other account (reinstall, new device, signing in again) then got `token_used` for ever. Now only a GRANTED token belongs to its account: a rejected/refunded row is handed to the paying account with one conditional UPDATE (two accounts cannot both win) and the store check runs again; a refused row stored under another product name is checked again too. No migration, no APK.

# server 1.41.3: first-days offers for new players (28 Oct 2026, urgent)

- Dead end found: a new player (100 start coins) who lost the first night's case could not reopen it (2 x archive price, 200-440) and had nothing else to play until the next 21:00. Now a player in his first 3 days gets two ONE-TIME lower prices (`app/welcome.py`): the first reopening of a lost (non-weekend) case costs 100 coins, and the first archive case of difficulty 1-2 costs 50. They are still paid in coins (no free coins). "Used" is read from the coin ledger (`reopen:` / `unlock:` rows) under the player lock, so a double tap or a second worker cannot use an offer twice; accounts older than 3 days cost no extra query. The prices appear in the case list, the album and the 402/409 answers, so the current app shows them with no new APK. Weekend cases never get the offers.

# server 1.41.2: guests on the boards (28 Oct 2026, urgent)

- New and guest accounts now appear on the daily, weekly and all-time boards at once (before: hidden for 48 h unless secured with email/phone). Banned players and testers stay hidden. The weekly prizes and the daily 3-star draw still skip unsecured accounts younger than 48 h. Switch back with `SHOW_NEW_ACCOUNTS_ON_BOARDS=false`. No migration, no APK.

# server 1.41.1: Cafe Bazaar purchases paid but refused (28 Oct 2026, urgent)

- Players paid in Bazaar but the app said «خرید انجام نشد»: the server's check with Bazaar refused the token. With `BAZAAR_MODE=api_secret` the server now calls Bazaar's current endpoint (`POST /devapi/v2/api/validate/inapp/purchases/`, body `{"token"}`, header `CAFEBAZAAR-PISHKHAN-API-SECRET`) and falls back to the old GET path only when that does not answer 2xx. A Bazaar 5xx now counts as «try later» (the app keeps the purchase unconsumed and credits it on the next start) instead of a refusal. An answer without `purchaseState` never grants.
- Visible: one log line per decision (`purchase verify store=... product=... valid=... reason=... bazaar_status=...`, no personal data); the admin activity shows the reason of a refused purchase («خرید coins_small (rejected: bazaar_error:401)»); Health is «bad» when a real `BAZAAR_MODE` has no credentials (`bazaar_credentials_set`).
- Refused purchases stay unconsumed in Bazaar, so once the check works each player gets his coins automatically the next time the app opens (the token is credited once). No migration, no APK.

# Nightly c037–c042 integration — 2026-10-24

- Confirm c025–c036 rewrites are already on main and leave them unchanged. Integrate c037–c039 from their review branch while preserving current detective-tool data; close blind-review shortcuts. Fully rewrite c040–c042 with distinct multi-clue deductions and matching notification teasers. Opening dates, portraits and runtime format stay unchanged. All six are calibrated to difficulty 4.
- Review and validation: `docs/reviews/c037-c042-main-review.md`. Content-only; no APK/release workflow or production database access.

# Nightly content revision — 2026-10-24

- Correct family/name inconsistencies and strengthen multi-clue deductions in c025–c030. Preserve opening dates, portraits and culprit slots; refresh teasers. Details: `docs/reviews/c025-c030-review.md`. c026 is difficulty 5; the other five remain 4.

# Changelog

## app 1.40.5+79 / server 1.41.0: update notice and install source (27 Oct 2026)
- App: reads `latest_version` / `min_version` / `update_url` from /v1/config (ints may be strings). Build below `latest_version`: a dismissible home card «نسخه‌ی تازه‌ی پرونده توی کافه بازار منتشر شده…» with a button to the store (closed for 3 days, per `latest_version`). Build below `min_version`: a full-screen page with the same single button. Fails open: no config, offline or an unreadable value shows nothing. Defaults 1/1 mean nothing shows until the admin raises them. whats_new release 79.
- App reports the installer package (`installer`, small `installer` method in the patched `SystemSettingsBridge`, `PackageManager.getInstallSourceInfo` on API 30+) once per start inside POST /v1/me/client; never blocks.
- Server: `players.install_source` (additive migration 0033, listed in CI COLUMNS); `ClientInfoIn.installer` optional (a bad value is dropped, the version report still lands); admin overview returns and shows `install_sources` (کافه بازار / مایکت / مستقیم یا نامشخص). Old apps without `installer` work unchanged.

## app 1.40.4+78: reliable notifications (27 Oct 2026, app only)
- Turning «یادآوری» on re-asks the Android 13+ permission and, when Android shows no dialog any more, opens the app's notification settings (small channel in the patched `SecureFlutterActivity`, no new permission). Settings shows a line when the phone blocks notifications, a row «اعلان آزمایشی» (shows one notification now) and «اگه اعلان‌ها دیر میاد» (Samsung battery steps + a button to the battery screen; no REQUEST_IGNORE_BATTERY_OPTIMIZATIONS). The home screen shows a dismissible card (closed for 7 days) while reminders are on but the phone blocks them.
- Reminders are planned again whenever the app returns to the foreground; the boot receiver already listens to MY_PACKAGE_REPLACED (now covered by the android-capture-policy test), so an update does not drop the schedule. Enabling reminders in Settings now plans immediately instead of at the next home load. whats_new release 78.

## server 1.40.6: c035, c036 re-reviewed (Astra cases, 27 Oct 2026)
- c035 «کیف شش‌صد میلیونی» and c036 «فلاسک HeLa-7»: dense, lawyer-style puzzles rebuilt into one plain true timeline each (c035: bag swap shown by lily pollen; c036: swap time read from the medium colour), dangling references removed, explanations about 230-260 words, tool lines rewritten under rules §10b, fresh blind tests (c035 final 4/5, c036 final 3.5/5). Details in `docs/case-log.md`. Culprits and publish dates unchanged; c036 notification body updated.

## server 1.40.5: c033, c034 re-reviewed (Astra cases, 27 Oct 2026)
- c033 «کپه‌ی گونی در دودکش» and c034 «سایه‌ی شتر»: story errors fixed (one true timeline, dangling references removed, plain cards, shorter explanations), tool lines rewritten under rules §10b, fresh blind tests passed (both difficulty 4). Details in `docs/case-log.md`. Culprits and publish dates unchanged.

## server 1.40.4: weekend case w004 rewritten in format 3 (Amin, 27 Oct 2026)
- «کاروانسرای آخر خط» (opens Thursday 29 Oct 09:00, night 2 at 21:00, closes Friday 21:00) rewritten by Claude Opus from scratch: format 3 (newcomer Arash on night 2, night-1 question «کی می‌گه کل شب تو اتاقش بوده، ولی نبوده؟» → Roya/e5), 8 suspects, 18 cards, difficulty 5, culprit s5 with an accomplice (two people, one plan + motive inversion: the letter, not the map). Old errors fixed: the "hospital" with the road closed, chapter-2 text about Wednesday night, format 2 without the night-1 parts.
- Blind tests (fresh agents, public file + tool lines, shows answered one by one): night 1 four rounds, hardened each time, last full-run reader rated night 1 alone 4/5 (50–60% on the culprit); two full runs, solved through the intended chain (e3+e4, e10+e11, e18, e12+e17), every lie explained by a card. Notification text updated.

## server 1.40.3 + app build 77 (1.40.3): frame fit, c004 faces (Amin, 27 Oct 2026)
- **Image frames:** the portrait circle was centred on the largest inscribed circle of each frame's opening, which sits off-centre when the ornament is uneven (worst: «تاج برگ و ذره‌بین», also «ماه و ستاره»). `kImageFrames` is now measured from the pictures: centre = middle of the opening, radius = the smallest circle that covers the whole opening without showing outside it (checked on the alpha channel for all 8 frames). The landing page uses the same numbers.
- **c004 «تابلوی گمشده»:** the museum director (s3) and the retired man (s2) used `m_old_flatcap` and `m_old_fisher`, which are practically the same face. s3 now uses `m_old_professor`. No other case has both portraits.

## server 1.40.2: new landing page (Amin, 26 Oct 2026)
- `gaamly.ir/` redesigned: hero with the logo and a scene, a strip of 12 scenes, suspect "photo" cards, the rank path (19 ranks), achievements/album/league/streak cards, avatar + frame showcase, final call to action. The demo case is unchanged.
- Pictures are our own small webp files in `server/app/web/img` (about 600 KB in total, lazy loaded), served only from a fixed list at `/site-img/{name}` (week cache); CSP now allows `img-src 'self' data:`. No external host. The game app is unchanged (no APK).

## server 1.40.1 + app build 76 (1.40.2): bottom bar, about card, public texts (Amin, 26 Oct 2026)
- **Bottom of the screen under the phone's bar (Samsung, three-button navigation, Android 15 edge to edge):** the Dart-side attempt of build 75 did not help, so it is removed. The fix is native: `app/tools/android/EdgeInsetsFix.java` (copied by `patch_android.py`, called from `SecureFlutterActivity.onCreate`). Only when the phone uses three-button navigation (`navigation_mode == 0`, Android 11+) it keeps the bar's height as padding under the app and removes it from the insets Flutter sees (nothing counted twice). Gesture-navigation phones and older Android are not touched. Covered by the javac contract test in `tools/tests/test_capture_policy.py`.
- «درباره‌ی برنامه»: every value is on the same edge (Persian and Latin values were on opposite sides).
- «چه خبر؟» lists the last 2 releases.
- Public pages (`/terms`, `/privacy`, `/support`) rewritten in a more formal voice; the terms now say what coins/warrants/avatars buy, the suitable age, availability and that content may change; the daily lottery no longer says «نفر». Facts re-checked against the code (SMS code, hashed phone, 48 h hidden accounts, 400-character comments, local reminders).

## server 1.40.0 + app build 74: the final Cafe Bazaar version (Amin, 26 Oct 2026)
- **Images:** 44 new faces (pool 124: 68 women, 56 men), 10 new avatars (shop, 600-2400 coins), 8 new picture frames (shop, 400-1800 coins; `assets/frames`, hole position in `kImageFrames`). All faces re-matched to the age and job of the suspect (6 near misses, all middle-aged men). **Size:** every image re-encoded (faces 448 px q72, avatars 384 px q74, scenes q70, logo WebP): assets 8.6 MB -> 8.4 MB although 62 images were added (the 124 faces alone: 1.5 MB).
- **Achievements:** 90 tiers in 23 chains (`achievements.CHAINS`); all old ids, titles and rewards are unchanged. New metrics `weekly_solved`, `weekly_top3`, `album_groups`. Early tiers pay a few coins, tiers from 7 up pay XP only. Each tier is paid automatically, once (no claim button, nothing can be lost). `/v1/achievements` rows carry `chain`, `chain_title`, `unit`, `tier` (old apps ignore them).
- **Ranks:** 9 -> 19 (`economy.RANKS`); the old thresholds are kept for the old titles. Leagues now start at rank index 0/4/8/12 (same XP as before: 0/600/2500/6500). Frames bronze/silver/gold follow the rank titles (now index 5/11/17). Rank badges look up the rank by title.
- **App:** new achievements screen (chains, tier bars that fill right to left, medals, rank ladder tab), new album screen (ring, next goal, frames, filters, big cards), `Medal` widget; the RTL rule applies everywhere.

## server 1.39.2 + app: faces now match the age of the character (Amin, 26 Oct 2026) [on branch]
- A 59-year-old had a 30-year-old face. Every face now has an apparent age (`docs/portrait-ages.json`) and ALL 304 suspects were re-matched: young 20-33, mid 34-52, old 54+ (a stated age such as «۶۸ ساله» wins). Only 5 near misses are left and all are men (old men: 51 needed, 4 old faces). Test `test_portrait_age_matches_the_character`.
- Image prompts for 44 new faces, 10 avatars and 8 frames: `docs/new-faces-avatars-frames-prompts.md`. Release workflow: the live check no longer fails on a missing `httpx`.

## server 1.39.2 + app: 12 more women faces, all women suspects re-spread (Amin, 26 Oct 2026) [on branch, not yet on main]
- 12 more faces (pool now 80: women 54). All woman suspects (not only culprits) were re-spread over the pool, balanced by age, no face twice in one case: 69 suspects changed, 44 of 54 women faces are in use, none more than 3 times. Culprit faces are unchanged. Must ship together with the APK that carries the images.

## server 1.39.1 + app: 20 new women portraits (Amin, 26 Oct 2026)
- 20 new women faces (11 old, 9 middle-aged) added to `app/assets/portraits` (512 px WebP, 645 KB) and to `kPortraits`; the pool is now 68 faces (women: 7 young, 21 mid, 14 old). Needs a new APK (the images ship inside it).
- Culprit faces re-spread over the bigger pool: 9 cases changed their culprit portrait (c008, c033, c034, c037, c039, c044, c052, w001, w003). Every woman culprit now has her own face; only the 9 male faces still repeat (need new male portraits).

## server 1.39.0: anti-cheat relaxed, admin watcher, lost stars given back (Amin, 25 Oct 2026; priority Important)
- **Why:** honest players solved cases correctly but got 1 star and no board place (active time and suspects rules too strict). **Relaxed, env-tunable:** `ACTIVE_TIME_SCALE=0.3` (needed active time about 18/22/27/33/39 s for difficulty 1-5, was 60/75/90/110/130), `MIN_SUSPECTS_SEEN=1` (was 2), `DEPTH_MIN_QUESTIONS=1` (was 2). **Strict values stay reachable by env only:** `ACTIVE_TIME_SCALE=1`, `MIN_SUSPECTS_SEEN=2`, `DEPTH_MIN_QUESTIONS=2`. Everything else (new-account hiding, device/cluster reports, kill switches, delayed answers) is unchanged.
- **Watcher:** `anticheat.strict_verdict` is a pure function with the OLD constants (independent of the env). `GET /admin/anticheat-watch?days=7` (admin only, read-only, 60 s cache, at most 20 000 rows, no player ids) reports the share of solves the strict rules would have made 1-star/unranked (reasons time/suspects/depth, per difficulty, per day, median active seconds, how many the live rules keep). Shown as a green (<5 %) / amber (5-15 %) / red (>15 %) card on the admin panel home, with the Liara values to tighten again. The admin app is a web view of this panel, so there is no new admin APK.
- **Lost stars given back:** `POST /admin/anticheat-restore` (dry run by default; batches of 300; cursor; idempotent through the new column `case_progress.stars_restored`, migration 0032, listed in `ci.yml`; atomic `stars_total` increments; kill switch `ANTICHEAT_RESTORE_ENABLED`). Honest solves that the old rules capped and the relaxed rules accept get their natural stars, `stars_total` and (when depth passes and it is not a paid retry) their board place. Coins, XP and achievements are NOT touched. Button «برگرداندن ستاره‌ها» on the panel home: preview first, second tap applies. See `docs/operations.md` «Anti-cheat».
- Tests: `tests/test_anticheat_relax.py`; the strict tests pin the strict env values.

## server 1.38.7: c029 and c030 re-reviewed (Amin, 25 Oct 2026)
- c029: the 14:15 shelf sighting made the stamp-counter trick unnecessary (folder custody alone named Babak); removed, so the naive reading points at Fazeli (10:08 stamp, folder at 09:55). Shakouri's watch is its own card (e10, proof). Leftover «قانون خیالی» sentence, a real actor's name (cashier), the "unchained stamp" and Maryam's unexplained 11:00 folder entry fixed; cards simplified; new tool lines (§10b).
- c030: intro's unexplained «تور پاره» removed; Elham's hem check is its own card (e11, proof); jeweller renamed (Farzan vs Faraji); Omid's unseen «دفتر اجرا», the two invoices and the box's visibility clarified; Elham's whereabouts stated; new tool lines (§10b). Explanations rewritten in plain Persian. Content only.

## server 1.38.6 (no app change): card ids really gone from the solution text (Amin, 25 Oct 2026)
- 1.37.2 cleaned the accuse result, but the case-detail route (opening a solved case again, or a lost case once its answer is public) still sent the raw `solution.explanation` with «e4، e5». That route now uses `content.readable` too (c026 and every other case). Test added in `test_explanation_readable.py`.

## server 1.38.5: unique culprit faces in the album (Amin, 25 Oct 2026)
- The culprit album showed the same face for different cases (52 culprits used only 31 faces). Now all 58 culprits (daily + weekend) are spread over the 48 shipped portraits by gender, age and job: 47 distinct faces, no APK change (portraits are already in the app). Only men repeat (38 male culprits vs 26 male faces, 11 faces used twice) until Amin sends new male faces; women are all unique. 4 other suspects got a new face only where they would have shared the culprit's face. Other suspects keep their old faces, so a face carries no hint about guilt.
- Rule added to `docs/case-writing-rules.md` §8 and test `test_culprit_portraits_are_unique` (fails if a culprit face is reused while an unused face of that gender exists). Needed: about one new portrait per new case, men first. c043-c050 get a new check when Astra's rewrites arrive.

## server 1.38.4: detective-tool lines c051-c052 rewritten (Amin, 25 Oct 2026)
- c051 and c052 had `camera`/`print` lines written under the old "neutral" rule. They now follow §10b like c001-c028: a sighting with time and place (camera) and a touched object (print) per suspect, equal weight, none decisive alone. No camera is placed where it would have filmed the theft/poisoning itself. c052: Pouyan's answer "یه ساعت بعد" became "کمی بعد" to match the 16:55 sighting. Content only.

## server 1.38.3: detective-tool lines c008-c028 rewritten (Amin, 25 Oct 2026, urgent)
- Same change as 1.38.2 for the remaining 21 cases: every suspect of c008-c028 now has a `camera` line (a sighting with time and place) and a `print` line (what was touched) that answer one concrete question and give the player a next step; none names the culprit alone, all suspects get equal weight, and trace ages the story cannot support say so. Content only (`server/app/content/cases/c008-c028.json`), prices and code untouched.
- Text fixes found while placing the lines on the true timelines: c008 (Amir's "quarter hour" answer vs phone messages until 01:14, Fereshteh's 02:45 vs the fridge sensor at 02:41, evidence e3 "main door" vs the cafe) and c019 (Sahar's 02:15 vs the coffee card at 02:12).

## server 1.38.2: detective-tool lines c001-c007 rewritten (Amin, 25 Oct 2026, urgent)
- Players said the tools were "بی‌فایده بود و چیزی نگفت": the old `camera`/`print` lines were deliberately neutral, so they told nothing. c001-c007 now have a **useful true fact per suspect**: `camera` = a sighting with a time and place, `print` = what was touched. Each fact moves a statement or an alibi, none decides the case alone, every suspect (culprit too) gets a line of equal weight, and trace ages that the story cannot support say "سنِ اثرها معلوم نیست". Content only (`server/app/content/cases/c001-c007.json`), prices and code untouched.
- New rule `docs/case-writing-rules.md` §10b: tool lines must be useful true facts, written with the case and blind-tested. Next: c008-c028 in three more batches.

## server 1.38.1: nightly #1, cases c051 and c052 (24 Oct 2026)
- Content only (`server/app/content`): c051 «چهار ویالِ شیفتِ شب» (publish 2026-11-18, difficulty 4, hospital/medical) and c052 «قفسه‌ی دوم» (publish 2026-11-19, difficulty 5, lab/science), with camera/print lines and notification teasers. Test counts raised to 52 cases. No app change, no APK.

## server 1.38.0, app 1.38.0 (build 71): culprit album and first guess (Amin, 24 Oct 2026; asked 16 Oct, priority Normal)
- **آلبوم مجرم‌ها** (`GET /v1/album`, `server/app/album.py`): every case a player SOLVES (daily, archive or weekend; not story chapters) puts its culprit into an album card (name, role, the culprit's one-line intro, case number, title, plaques; the portrait or the code-drawn character). Unsolved cases arrive as silhouettes with NO title and NO culprit (`tests/test_album.py` checks the abuse path), only the number, the price hint and "open for you". The app opens the archive flow on that case with one tap (it asks before charging). Grouping lives in ONE function, `album.group_of` (today: `category`, scene as fallback).
- **Reward** for completing a group of at least 2 published cases: permanent code-drawn FRAMES (`frame_album` at 1 completed group, `frame_album_noir` at 4), through the existing goal system (`avatars.check_goals`, insert-or-ignore, so once and atomic). No coins, no warrants. Stat `album_groups` only grows, so a case published later never takes a frame away. Opening the album pays players who finished a group before the feature (`GET /v1/album` is a locking GET like `/v1/me`).
- **به نظر تو کیه؟** (`POST/GET /v1/cases/{id}/guess`, `server/app/guess.py`, table `case_guesses`, migration 0031 listed in ci.yml): before the evidence opens the app offers a one-tap first guess (a suspect or «نمی‌دونم», skippable, asked once per case on the phone). One row per player and case (unique, insert-or-ignore, never changed; a second guess returns the first). Refused with `too_late` once hints/questions/evidence/accusations exist. After solving (or a lost case whose answer is public) the result screen shows the first guess next to the truth and the share of detectives who guessed each suspect (grouped counts cached 60 s per worker, bounded; hidden below 20 guesses; never before the player may see the answer). The spoiler-free share text may add «حدس اولم درست بود» (never who). POST uses the cheap `read` rate policy.
- Tests: `server/tests/test_album.py`, `app/test/album_test.dart`, frame list and «چی تازه شده؟» release 71 updated.

## server 1.37.6 (no app change): tonight's case c026 cleaned up (Amin, 24 Oct 2026)
- c026 (live tonight; culprit and proof cards unchanged): clear summary (the phone pallets left, sand pallets with the same labels stayed), the spare key goes from Kiyan back to Sohrab's aunt downstairs before Afshar takes it, the knee brace reaches the clinic by a courier Kiyan ordered at 02:58, Sohrab has a futsal alibi for the truck time, the labels were printed on the home printer and carried to the warehouse, Afshar's meeting (21:00-01:30) and the guarantor Bahman are written out, the clock offset is stated as 40 minutes, the explanation ends with a clear conclusion.
- No place is called «خیالی» any more (c025, c026, c027, c028, c040); a test keeps it out of titles, locations and intros.

## server 1.37.5 (no app change): camera and print lines re-checked after the ChatGPT rewrites (Amin, 24 Oct 2026)
- c025-c030 and c037-c042 were rewritten (new titles, roles, in four of them a new culprit), so the tool lines written for the old versions were re-read against the current files: 41 lines rewritten (clue echoes such as wool, ink, tape or exam sheets; events the new story does not have; a line that made the new culprit stand out); all other lines are untouched. Only `camera`/`print` values changed. Details in `docs/case-log.md`.

## server 1.37.4 (no app change): nightly draw switched off (Amin, 24 Oct 2026)
- Amin does not want the «برنده‌ی قرعه‌ی شب» message sent to players. `DAILY_DRAW_ENABLED` now defaults to **false**: no draw runs and no inbox message or warrant is created (code, table and tests stay; set `DAILY_DRAW_ENABLED=true` to bring it back). Already-sent messages stay in the inbox. The leaderboard «i» sheet and the 1.36 «چی تازه شده؟» line still mention the draw; they are app texts and go in the next APK. Test: `test_draw_is_off_by_default`.

## server 1.37.3 (no app change): the daily-draw message explains itself (Amin, 24 Oct 2026)
- A player who won the nightly draw did not understand the inbox message. It now says what the draw is (one winner per night among detectives who solved that night's case with 3 plaques and a full investigation, nothing to do with speed), what the gift is (one story warrant «حکم بازرسی» that opens a locked story chapter without waiting) and that it stays in the account until used. The draw itself is unchanged (built in the 22 Oct slot, item 3 of the leaked-answer defence, see 1.36.0).

## server 1.37.2 (no app change): no card ids in explanations (Amin, 23 Oct 2026)
- The solution summary showed author references like «e5» (20 cases: c017-c036, w003-w006). `content.readable` now turns every `eN` in `solution.explanation` and `night1.explanation` into «card title» when the server sends it (accuse result, answer call); the case files keep the ids for authors, and future cases are covered. Test: `server/tests/test_explanation_readable.py`.

## Server: weekend stars on the weekly board (23 Oct 2026)
- Confirmed the existing rule: ranked live weekend solves add their stars alongside the publication week's nightly cases, using the same standings for the board and weekly prizes. No historical payouts or economy amounts change.
- Fixed a stale-board path: after committing a solve, invalidate this worker's weekly board cache. A player already present in a warmed board no longer keeps the pre-weekend star total until the cache expires. Other workers retain the existing maximum 45-second TTL.
- API regressions cover both ranking modes, leagues on/off, combined nightly/weekend stars, repeated accusations, prize eligibility, unranked/old-weekend exclusions and the exact Friday 21:00 boundary.

## server 1.37.1, app 1.37.1 (build 70): fingerprint reader rebuilt (Amin, 23 Oct 2026)
- The 1.37.0 fingerprint ("your name appears in N cards") told players nothing they cannot already see under every card, so it is replaced: it now shows an authored physical trace per suspect, `suspect.print` (string or 1-3 lines, 20-160 chars, validated like `camera`, never in the public case). A case without `print` does not offer the tool; "nothing new" costs nothing. `mention_count` is gone. Traces were written for all cases (branch `content/prints`, rules in `docs/case-writing-rules.md` §10).
## server 1.37.0, app 1.37.0 (build 69): detective tools v2 (Amin, 23 Oct 2026, urgent)
- **Fingerprint no longer misleads.** It used to say «توی مدارک اصلی نقش داره» for any suspect named in a proof card, so an innocent could get "yes" and a player paid coins for a wrong lead. Now it only says in how many cards the suspect's name appears and that this is neither guilt nor innocence (`tools.mention_count`); a suspect named in no card gives "nothing new" and costs nothing. `touched_ids`/`fingerprint_safe` are gone.
- **Magnifier works on every case** (also the 35 real cases without `solution.irrelevant`): it falls back to a card that is not a proof card (preferring one the explanation does not cite) with honest wording «جزو مدارک اصلی نیست؛ مکمله». An authored `irrelevant` list still wins and keeps its «بی‌ربط» wording.
- **Weekend cases get tools** (story chapters still do not): once per kind PER NIGHT (`case_tool_uses.kind` = `fingerprint`, then `fingerprint@2`; no migration), answers only about cards and suspects already visible, earlier nights' results stay pinned (`earlier`). Tray payload adds `night`, `how` (where each tool comes from / where it is used) and `earlier`.
- **App:** bolder tray (big icon buttons, title row, «چطور کار می‌کنن؟» help sheet), a confirm sheet before EVERY use or buy (what it shows, what it never does, price, balance, once per case/night, nothing-new is free), pinned results of earlier nights. Camera still needs authored `suspect.camera` lines; they are being written per case (branch `content/camera-lines`).
- Tests: `server/tests/test_tools.py` (fact-not-verdict on every real suspect, magnifier on all real cases, weekend per-night and visibility), `app/test/tools_test.dart`.

## server 1.36.0, app 1.36.0 (build 68): navigation + home (UI batch 1), rating limit, leaked-answer defence (Amin, 22 Oct 2026)
- **Item U, bottom navigation:** five tabs خانه، بایگانی، آخر هفته، برترها، پروفایل on those five screens only (never inside a case or a sheet). The archive is now a TAB (it keeps its filters and search when you switch away and reloads when the tab opens); the story is no longer a tab and opens from «تازه‌ها» on the home screen (`MainShell.openStory`), the weekend tab shows a dot while a weekend case is open and unsolved, Android back from a tab goes to خانه and then leaves. «برو به … بایگانی» jumps in «چی تازه شده؟» now switch to the archive tab. Labels are capped at font scale 1.2 so five labels fit 360 dp.
- **Item U, home:** header (avatar + bell with unread, greeting, rank title, coin chip) → hero for tonight (free pill, number, category, title, location, solvers, the 5-level difficulty bar + label, one primary button) → two quick cards side by side («بایگانی پرونده‌ها» with the REAL number of unsolved old cases, «پرونده‌ی آخر هفته» with its real state: open / «فصل دوم» countdown / solved / lost / closed with the real opening time) → compact missions card → streak row (nights, nights to the next step, the repair offer with a close button) → secure-account row → collapsed «تازه‌ها» (what's new, story, invite, leaderboard, shop). After solving: a result card («پرونده‌ی امشب حل شد», plaques, «مرور نتیجه») + «یک پرونده‌ی دیگر؟» with the real count; a LOST case says it is closed and offers the second chance with the real reopen price from the server (2x), never the answer. Offline strip as before. Tests: `app/test/home_nav_test.dart` (tabs, back, state, hidden in a case, dot, counts, 360x740 fits hero + cards at 1.0 and 1.3, no overflow at 1.0/1.3/2.0), previews from `app/test/home_preview_test.dart` uploaded by CI as the artifact `home-ui-previews`.
- **Item 0, rating limit:** new `POST /v1/cases/{id}/rating` with its own policy `rating` (5/10 s, 200/h per player, relaxed, fail open); `…/comments` keeps the strict `comment` policy for text and replies and still accepts rating-only bodies. The app uses the new route for stars (inline card, rating sheet, archive nudge) and falls back to the old call on 404. The wait text shows seconds / minutes («حدود ۵ دقیقه») / hours. Tests: `server/tests/test_rating.py`, `app/test/rate_case_test.dart`, `app/test/rate_limit_test.dart`.
- **Items 1-4, leaked answers** (details and settings in `docs/operations.md`): (1) spoiler-free share card «پرونده‌ی ۳۴ «عنوان» 🕵️ ۳ پلاک · ۴ مدرک · ۶ دقیقه — تو هم امتحان کن: لینک» (link constant `kShareLinkPlaceholder`, TODO Amin); (2) investigation depth recorded per player per case (cards tapped, questions asked, proof cards, active seconds; migration 0030) and a **ranked** gate with kill switch `DEPTH_GATE_ENABLED`, defaults: 2 questions, cards recorded but not required (a card can be read without a tap); an unranked solve keeps stars and coins and the result screen says why; (3) daily draw: one warrant for one ranked 3-plaque solver per night (table `daily_draws`, deterministic, idempotent, kill switch `DAILY_DRAW_ENABLED`), weekly board now ranks nights solved, then nights on time, then plaques, speed last (`WEEK_RANK_MODE`); (4) admin report `/admin/suspicious-solves`. Tests: `server/tests/test_leak_defence.py`, `app/test/engagement_test.dart`.

## server 1.35.0, app 1.35.0 (build 67): leaderboard calm and honest, weekend chapters, public pages, landing site (Amin, 21 Oct 2026)
- **Leaderboard «برترها», bug a:** the league chips were built inside the list, and an empty league replaced the whole list with one sentence, so the chips vanished (and they also vanished while a new league loaded). The header and the league switch are now ALWAYS built (the last board stays on screen while a new one loads, an empty league shows «هنوز هیچ کارآگاهی توی لیگ … حل نکرده», an error keeps the switch). Widget tests select every league in turn, the empty one included (`app/test/leaderboard_screen_test.dart`).
- **Bug b (reyhoon / «سربازرس»):** there are 9 profile ranks (`economy.RANKS`) and 4 leagues. A league is a RANGE of ranks, decided by the XP at the week's snapshot: تازه‌کار = تازه‌کار..دستیار کارآگاه, کارآگاه = کارآگاه..کارآگاه ارشد, **بازرس = بازرس..سربازرس**, سرپرست = کارآگاه نخبه..افسانه. So no league is named «سربازرس»; a player at 4200 XP plays in «بازرس», and a player promoted DURING the week keeps the week's league (by design, the snapshot is fixed per week) while his row shows his CURRENT rank. Other reasons a player is missing from a board (existing rules, unchanged): no solved ranked case of the week, tester or banned, account younger than 48 h without phone/email. The league table now lives in ONE place (`weekboard.LEAGUE_DEFS`, `league_info`), the API gives each league its `min_xp`, `from_rank`, `to_rank` and each weekly row its `league_name` (additive, old apps ignore them); the «i» sheet lists the ranges. Prizes and the snapshot rule are unchanged. Tests in `server/tests/test_fair_week.py` (seeded XP of سربازرس, promotion in mid-week, every rank in exactly one league).
- **Calmer screen:** one short line on the weekly tab (what it is, when the week ends) and an «i» next to the title (and next to the line) that opens a bottom sheet with the full explanation (weekly clock Friday 21:00, fair week, leagues and their ranks, prizes 120/80/50, ties); one tap closes it.
- **Weekend chapters (items 0b):** every card of a chaptered weekend case shows «فصل N»; cards and suspects of chapter 2+ carry «تازه» / «مظنون تازه · فصل N» until opened (remembered on the phone, `SharedPreferences` per case); a filter row «همه / فصل ۱ …» always shows all OPEN chapters (an empty one shows an empty state) with the count of new cards on the chip; new suspects are listed first and the suspect list says «N مظنون تازه»; a non-blocking banner «فصل ۲ باز شد: ۳ مدرک و ۱ مظنون تازه» (tap = go to that chapter, cross = close) appears when a chapter opens (the screen reloads itself when the next chapter opens). Nightly cases are unchanged. Only existing server fields are used (`chapter` on cards, `appears_chapter` on suspects, `chapters`). Tests: `app/test/weekend_chapters_test.dart`.
- **Public pages rewritten from an audit of the code** (`routers/pages.py`): `/privacy`, `/terms`, `/delete-account` (same URLs) and a new `/support`; dated «۲۹ مهر ۱۴۰۵». `POST /v1/me/delete` now removes every row of the player (coin log, invite payouts, league rows) through `purge.purge_players`, so the page is true. The in-app delete dialog names comments and the phone number. Test: `server/tests/test_pages_site.py`.
- **Landing page at «/»** (`app/site.py`, `app/web/index.html`): self-contained, own font from `/static/fonts`, no external host, ETag + 5 min cache, no database. Playable demo «نسخه‌ی گمشده» (4 مظنون, 6 مدرک, difficulty about 3) written only for the page, not a game case. The Bazaar link is the constant `site.BAZAAR_URL` (TODO: confirm the real address).
## server 1.34.1 (no app change): weekend case w003 reviewed and rewritten (21 Oct 2026)
- **w003 «حراجِ ساعت‌های خاموش»** (opens Thu 22 Oct 09:00): the culprit was named by single cards, the motive options each named a suspect, the watch was never accounted for and several lies were never explained. Rewritten clue chain (clock stopped with the generator tag, theft before the ceremony, fake call from the locked management room, sale to the partner), every innocent's side secret explained, names that clashed with this week's cases changed (Iraj Mostofi, Malihe Roshan). Blind-tested: night 1 leaning (50%), full case 95% in 8 steps with no single giveaway card; difficulty set to **4** (was 5). Details in `docs/case-log.md`.

## server 1.34.0 (no app change): economy health screen and calmer prices (Amin, 21 Oct 2026)
- **Admin tab «🪙 اقتصاد سکه»** (`/admin/api/economy`): coin flow by source and item, desire vs escape spending, balance buckets of active players, hints and tool use, what happens after a loss, first-day spenders vs the rest, plus plain-language notes. Details: `docs/operations.md` «Economy health». Read-only, no new tracking, no player data in the answer. Tests: `server/tests/test_economy_report.py`; the admin menu test now expects 10 tabs.
- **Prices (final for now):** hints **40 / 80 / 120** (was 30/50/80; the 50/90/140 of 1.33.1 was too steep for a stuck player), tools **35 / 65 / 100**. Why: the free income is about 100 coins a day for an engaged player and a solved case pays 6-45, so the third hint at 120 is about a day of income and the first at 40 is one case's reward. Revenue: sinks stay meaningful without making the lost-case moment feel like a trap. Revisit after a week of the new screen.

## server 1.33.1 (no app change): higher hint and tool prices (Amin, 21 Oct 2026)
- Hints 30/50/80 -> **50/90/140**; detective tools 25/45/70 -> **40/70/110** (`economy.HINT_COSTS`, `economy.TOOL_PRICES`). The app reads both from the server (`hint_costs`, the tool tray), so no new APK is needed. Why: a hint cost less than one solve reward (6-45 coins), so nobody needed coins; tools stay a little under the hint beside them because they narrow the search without naming a card. A new player (100 coins) can still buy the first hint; the first tool of each kind stays free. Revenue: every hint and tool now takes a larger share of the free income, which is what sends players to the coin packs (400 / 1300 / 3600).

## server 1.33.0, app 1.33.0 (build 66): detective tools «ابزارهای کارآگاهی» (Amin, 16 Oct 2026; asked as Normal, built 20 Oct)
- **Three consumables on the daily case screen** (a tray above the hint/accuse bar): «ذره‌بین» marks one card «بی‌ربط»; «اثر انگشت‌خوان» says whether a chosen مظنون is touched by the main cards («توی مدارک اصلی نقش داره» / «نقش مهمی نداره»), never guilty/innocent; «دوربین مخفی» shows one extra neutral line about a chosen مظنون. Once per case per kind, results pinned on the case, plaques never change, and a tool never counts as investigation (a solve with tools alone stays unranked). Weekend and story cases: tools off, the tray says so.
- **Prices** (`economy.TOOL_PRICES`): 25 / 45 / 70 coins (hints are 30 / 50 / 80). The first of each kind is free once per player (tutorial). Only other free source: a rare drop at existing reward points (7th chest day in a row; achievements streak_30, cases_50, interrogate_10).
- **Server:** `GET /v1/cases/{id}/tools`, `POST .../tools/{kind}/use|buy`; tables `player_tools` and `case_tool_uses` (UNIQUE per player, case, kind), guarded SQL, one transaction under the player lock, rate limits `tool_buy` (strict) / `tool_use`, kill switch `DETECTIVE_TOOLS_ENABLED=false`, one log line per use (`tool_used ... source=coins` = revenue). Migration 0029 (additive, listed in ci.yml). Tests: `server/tests/test_tools.py` (real case files, double tap, once per case, tutorial, kill switch, abuse, drops), `app/test/tools_test.dart`.
- **Data the tools need, and what the code could not give:** the case files had no "card not needed" mark (new cases cite every card) and every suspect answer is already visible, so the magnifier and the camera read two NEW optional fields (`solution.irrelevant`, `suspect.camera`; rules in `docs/case-writing-rules.md` §10, validated by `content.py`, camera lines never sent to the phone). No existing case has them yet, so at launch only the fingerprint is on offer (29 of 50 cases; the server refuses it where the answer would single out the culprit). The tray shows only what a case supports; nothing is charged when a tool has nothing new.
- Old apps keep working (new routes and optional fields only).

## server 1.32.0, app 1.32.0 (build 65): the streak has a long-term goal (Amin, 16 Oct 2026; asked as Normal, built 20 Oct)
- **Ladder:** 3, 7, 14, 30, 60, 100, 200, 365 nights (`economy.STREAK_MILESTONES`). Existing rewards are unchanged (no new free coins or warrants). 60, 200 and 365 give permanent frames only: «شعله» (`frame_blaze`), «آتشفشان» (`frame_inferno`), «شعله‌ی جاودان» (`frame_eternal`), all drawn in code with flames (`avatar_frame.dart`), plus achievements `streak_60/200/365` with XP and 0 coins. The streak card says «۱۲ شب مونده تا «قاب «شعله»»» and keeps «بهترین زنجیره».
- **Flame:** a small flame with the live streak next to the nickname on all leaderboards and on the profile (`LeaderRow.streak`, 0 for a broken streak, bounded, no extra query).
- **Streak repair:** a streak that broke last night (exactly one missed daily case, no insurance, at least 3 nights) can be mended once per break: `POST /v1/wallet/streak-repair`, price `min(500, 200 + 5 x nights)` (215 at 3, 350 at 30, 500 from 60), atomic and idempotent (player lock + unique row), strict `wallet` rate limit, kill switch `STREAK_REPAIR_ENABLED=false`, one log line per decision. The app shows it once (a sheet on the home screen that closes with one tap, and a button on the streak card); it never blocks tonight's case. Revenue: a coin sink above the insurance price that makes players with a long streak top up coins at the moment they care most.
- Old apps keep working: new fields are optional (`streak_repair`, `streak`, `streak_milestone`); `badge` and `streak_badges` stay 7/30/100. Migration 0028 (additive). Docs: `docs/operations.md`.

## server 1.31.2, app 1.31.2 (build 64): ChatGPT batch merged (Amin, 20 Oct 2026)
- Merged: read-only analytics access, private content-dir prep, result prompts after the explanation, personal claim notes, Android screen-capture protection. Details are in the entries below.

## server 1.31.1, app 1.31.1 (build 63): lost cases stay closed, second chance costs 2x (Amin, 20 Oct 2026)
- A case the player LOST (3 wrong accusations, not solved) no longer opens: `GET /v1/cases/{id}`, its stats and the answer return 402 `locked` with `lost: true` and the reopen price, also after the next case opens or the weekend closes. Story chapters are not affected.
- Reopening costs **2x the archive price of the case difficulty** (200/240/300/360/440; weekend 340-740), `economy.reopen_lost_cost`, kill-free constant `LOST_REOPEN_FACTOR`. VIP pays too. One transaction under the player lock (`reopen:<case>` in the coin log, a double tap charges once), `expected_cost` mismatch gives 409 `price_changed`.
- The reopen gives 3 fresh tries; hints and notes stay; that run is unranked on the daily board. Revenue: a lost case becomes a coin sink instead of a free answer.
- App: the lost row shows the doubled price with «فرصت دوباره» and a dialog that explains it.

## Unreleased — atomic wallet
- Apply wallet deltas with guarded atomic SQL; ledger and related reward/purchase state share one transaction.
- Serialize account mutations and one-time grants across workers; lock referral and weekly-prize state consistently.
- Verify concurrent spending, rewards, claims and rollback with an isolated PostgreSQL CI service.

## app 1.31.0 (build 62): archive fixes + chapter 2 art (Amin, 19 Oct 2026; one slot, one build, app only)

- **Archive card alignment:** the rating and the comments now live in a fixed-size block (`ArchiveStatsSlot`) on the left edge of every card: fixed slot widths, tabular digits, muted placeholders («بدون امتیاز», a grey bubble with ۰) so nothing jumps; comments show even when nobody rated; state text scales down instead of overflowing (tested at 360 dp, font x1/1.5/2).
- **«محبوب‌ترین» was wrong** (it sorted by the number of solvers, so a case solved by many but rated low came first and unrated cases sat in the middle). Now: rated cases first by Bayesian rating (prior 3.5, weight 10 votes, so one 5-star vote does not beat 4.8 from 200), ties by votes, unrated last (newest number first). The old «بهترین امتیاز» duplicated it and is gone. Sorting is done in the app (`app/lib/services/archive_logic.dart`); the server only sends the raw numbers, so no server change.
- **Other sorts and filters reviewed:** newest/oldest tie-break by case number (stable); new «پرنظرترین», «آسان‌ترین», «سخت‌ترین»; filters now «حل‌نشده», «حل‌شده», «۳ پلاک», «بدون قفل» (was the confusing «باز»), «قفل‌دار», «آخر هفته», «امتیاز ندادم»; a search box (title, place, case number; Persian/Arabic digits, ZWNJ, ي/ك handled); chip counts on status and topic chips; chips that would show nothing hide; combined filters + topic + search; a topic that disappears is reset; the empty state has «پاک کردن فیلترها». Unit tests: `archive_logic_test.dart`, `archive_stats_test.dart`.
- **Story chapter 2 art (story stays closed, `opens_at` unchanged):** the five pictures Amin supplied are cropped to webp assets (`app/assets/story/s01ch02/`, about 30 KB each) and shown above the scenes of `s01ch02` (reception, room 311, corridor) plus a before/after toggle (intact / burnt) on the Taban photo clue. Matching is by chapter and scene id in `app/lib/data/story_art.dart`; chapters without art, and the chapter 2 JSON, are unchanged. The ch02 content itself stays on branch `story-inbox`.
- No server change: no push to `main`, no Liara deployment. Build with `git push -f origin slot-0619-archive-story:release`.

## Unreleased: delegated aggregate analytics

- Added an opt-in, expiring report-only credential for `GET /v1/analytics/funnel`. It cannot authorize admin/player endpoints or writes. Server stores only a SHA-256 digest; nested aggregate fields are whitelisted, responses are not HTTP-cached, and reads have a shared fail-closed rate limit. No migration or APK. Activation, expiry, revocation and safe JSON export are documented in `docs/operations.md`.

## server 1.31.0, app 1.30.0 (build 61): Bazaar purchase fix, case categories, weekend format 3 (Amin, 18 Oct 2026)

- **Cafe Bazaar rejection (version code 55) fixed.** The vendored `flutter_poolakey` plugin never answered the `connect` call, so the app's `await connect(...)` hung for ever and the shop always said «برای خرید، اپ کافه‌بازار باید روی گوشی نصب و به‌روز باشه». Now: the plugin answers; the connection is lazy and retried (startup, when buying: 3 tries of 18 s, app resume, after a disconnect); the shop shows «در حال اتصال به کافه‌بازار…» and tells failures apart (not installed → open Bazaar, too old, no answer → retry, key missing, other); the purchase call survives a missing activity and a restored process; patch_android adds the Bazaar `queries`, the `PAY_THROUGH_BAZAAR` permission and R8 keep rules. Unit tests with a fake Poolakey (`app/test/billing_test.dart`). How to test on a phone: `docs/operations.md`.
- **Categories:** `category` on all 53 cases (medical, art, family, business, science, travel, crime), validated by the server, in the case list/detail (optional), shown with the difficulty on the home card, case page and archive, and as filter chips in the archive.
- **Weekend format 3 (two nights):** a newcomer suspect and new cards appear in chapter 2 (`appears_chapter`), night 1 has its own question «کی دروغ می‌گه؟» (one try, 10 coins, `POST /v1/cases/{id}/liar`), the early-solve bonus is 80 coins (was 50) and earns the plaque «پلاک شب اول», and the weekend screen has a «شب اول / شب دوم» card with a countdown. Formats 1 and 2 are unchanged. No case was written for it yet (w003 is the first to use it; Opus).
- **Weekend schedule** is Thursday 09:00 → Friday 21:00 (server constants, app texts, guide). w001 keeps its 48 h window in its file.
- Migration 0027 (`case_progress.night1`, additive). Old apps keep working; new fields are optional.

## server: proof-of-investigation time follows the case difficulty (Amin, 18 Oct 2026)

- A quick reader who reaches the clue was marked «unproven» (1 star, no leaderboard place) by the flat 180 s rule (seen on c019). The needed active time is now 90 s for a difficulty-3 case and scales with the case difficulty: 60 / 75 / 90 / 110 / 130 s for difficulty 1-5 (`economy.min_active_seconds`, `ACTIVE_TIME_FACTOR`). Still needs 2 interrogated suspects. Same rule for the «right person, wrong proof» nudge. No migration, no app change.

## server 1.30.0, app 1.29.2 (build 60): app testers (Amin, 17 Oct 2026)

- New flag `players.tester` (migration 0026, additive). A tester sees the story while it is closed to everybody and never appears on a leaderboard (all-time, daily, weekly, league prizes). Everybody else is unchanged; `opens_at` stays 2099.
- Admin: `POST /admin/players/tester {"phone": "09...", "tester": true|false}` (X-Admin-Key). It finds the player who secured the account with that number (compared as a hash; the number is never stored or logged) and sets the flag. The player must have verified that phone in the app first.
- Game app: the story tab asks the server instead of trusting the global config, so a tester's story opens (needs the next game APK).

## app 1.29.1 (build 59): fix for the black screen at start (builds 57-58)

- **Cause found:** from build 57 on, the CI build resolved a newer `shared_preferences_android` (native side rewritten) than build 56 had; the app waits for saved settings before the first screen, so it stayed on the logo. The APKs prove it: build 56 has the old plugin classes, 57-58 the new ones; nothing else in the plugins differs.
- **Fix:** `shared_preferences_android` pinned to 2.4.28 (`dependency_overrides`), and every start-up step now has a 4 s limit so the app always opens even if a plugin misbehaves. No other change; server stays 1.29.0.

## app 1.29.0 (build 58): everything in one APK (difficulty bar + stars back + all of tonight's changes)

- **Why:** tonight's tasks were scheduled separately and each built its own APK from its own branch; the last build (1.28.0+57) was made from `main`, which had neither the difficulty bar nor the stars fix (1-on-the-right, numbers under the stars), so it still showed hearts and magnifying glasses. This build merges `difficulty-bar` (with `badges-plaques`, i.e. the stars fix) into the latest `main`.
- The rating sheet and the archive «rate old cases» card now use stars too (they were hearts). One widget (`RatingPicker`) everywhere.
- Contains: weekly clock/fair board/leagues (1.27), warrants/rating sheet/rate nudge/weekend time (1.28), difficulty bar (`DifficultyBar`), stars. Server stays 1.29.0 (no server change).
- Rule from now on (Amin, 17 Oct): several tasks for one slot are ONE scheduled task, ONE branch, ONE server version and ONE APK.

## server 1.29.0, app 1.28.0 (build 57): fewer free warrants, rating sheet, rate nudge, exact weekend time

- **Warrants (Amin: players had so many that nobody spent coins on the story).** Cut: tonight's case (1 a day), all daily missions done (1 a day), streak 3 and 7, every weekend case. Kept: the first solved case ever (onboarding), streak 14 and 30, every 2nd live weekend case. New free supply for a normal player: about one warrant per two weeks (before: about 14 a week). Nothing replaces them (no free coins). Warrants already owned stay; only future grants changed (no migration); the grant is still one per solve inside the solve transaction. Rules in `economy.warrants_for_solve`. Story texts, the guide and `docs/story-mode.md` say the new rule; coin skip of the 12 h wait is unchanged and clearly priced.
- **Rating sheet** right after a solve (7 s, once per case, close button, never blocks coins), inline card kept as fallback.
- **Rate nudge** in the archive for solved cases without a rating (every 3 days at most, one tap closes, the button opens the unrated list). Built from the existing case list: no server change.
- **Weekend text:** «معمولاً» removed. The server sends the schedule (`upcoming.weekend.schedule`): «هر هفته چهارشنبه شب ساعت ۲۱ باز می‌شه و تا جمعه ساعت ۲۱ وقت داری.» The guide page (which still said Thursday 9:00 / Sunday) was fixed and the fallback countdown follows the same schedule.
- Tests: `test_story.py` (warrant rules), `test_weekly.py` (schedule text), `app/test/weekend_time_test.dart`. «چی تازه شده؟» release 57. Details: `docs/operations.md`.
- Deploy: server change, then the game APK from the same commit.

## server 1.28.0, app 1.27.0 (build 56): one game clock, a fair weekly board, leagues

- **Problem (Amin):** veterans who solved the whole archive fell behind in the weekly board, because the weekly sum counted every solve of the week including bought archive cases (a newcomer could solve 10-20 archive cases in a week). And the game day (new case at 21:00) and the week (midnight) ran on different clocks.
- **One game clock** `server/app/gameclock.py`: game day = 21:00 to 21:00 Tehran (named by the date it starts on = the case's publish date); **week = Friday 21:00 to the next Friday 21:00** (7 daily cases; the Friday-21:00 case belongs to the NEW week and has a full week). `NEW_CASE_HOUR`, `WEEK_START_WEEKDAY` (4 = Friday) are settings. Everything uses zoneinfo and is compared in UTC; the old Saturday-midnight week and `content.week_start` are gone. Missions keep their labels; login reward, ad limit and riddles stay on the calendar day on purpose. Streaks were already by case (publish date), so they are unchanged across the switch: no stored value is rewritten.
- **Fair weekly board** (`weekboard.py`): only the week's own cases count (7 nightly + the weekend case), derived from the case, not from `day`; a case counts until the next week's first case opens, then it is archive (coins, plaques, album yes; weekly points no). Tie-break: more cases, then faster. The screen says it in one sentence and counts down to the end of the week (server time).
- **Prizes** use the same standings, are paid at Friday 21:10 (a safety margin after the close), exactly once (primary key `week_settlements`, safe with 2 workers), and need at least 2 cases. The week of 16-23 Oct 2026 is the first paid by the new rule; weeks before it were paid by the old one.
- **Leagues** (`week_leagues` snapshot per week, by XP: تازه‌کار / کارآگاه / بازرس / سرپرست): own league by default, a switch for the others, top 3 of each league are paid (120/80/50; at most 1000 coins a week against 1175 before). `LEAGUES_ENABLED=false` returns to one board.
- Migration 0025 (two new tables, listed in ci.yml). `notify_plan` has a `weekresult` entry; the app no longer computes a Saturday itself. «چی تازه شده؟» release 56. Tests: `test_gameclock.py`, `test_fair_week.py`, `test_rewards.py`, `test_anticheat.py`, `app/test/leaderboard_week_test.dart`.
- Deploy: server change (migration + new rule) from this commit, then the game APK.

## server 1.27.0: admin screen «قیف و ماندگاری» (funnel and retention)

- Amin (16 Oct, for the Cafe Bazaar launch): real numbers right after publishing. New panel tab **🧭 قیف و ماندگاری** and the call `GET /admin/api/funnel?days=30` (max 90, admin key, cached 60 s per worker).
- **It works for the current players too:** everything is derived from tables that already exist (`players`, `case_progress`, `purchases`); no tracking table. **Retention is derived from case activity** (a case opened or finished on day 1/3/7 after the signup day, Tehran days), so a player who only opened the app does not count as returned. DAU/WAU use `last_seen`.
- Sections: signups per day; funnel (registered → opened a case → finished the first case → solved the first case → solved on 3 different days, the invite-paid rule) per signup-day cohort and in total; D1/D3/D7 (cohorts too young show a dot and are left out of the total) plus DAU, WAU and DAU/WAU; where players stop (last stage reached, top 10 cases opened but not finished); money (payers, conversion of registered and of D7-retained, median hours to the first purchase, purchases and coins by pack, coin quartiles of players seen in 7 days); gameplay quality (plaque 3/2/1 shares, median active seconds, average hints, failed share, per case of the last 14 days).
- Test accounts (device id «smoke-…») and banned players are left out of every number. (The existing player list does not hide smoke accounts; this screen does.)
- Plain SQL aggregates (medians and quartiles with window functions, nearest rank), no rows loaded into Python, no ids, names or emails in the answer or logs. A failing section returns `{"error": "section_failed"}` and the rest of the page works (the failure is logged as one line with the exception class only; partial answers are not cached).
- «کپی به‌صورت متن» copies a plain-text summary (also in the answer as `text`) that Amin can paste to Claude.
- Migration 0024 (additive, skipped when present): `ix_players_created_at`, `ix_players_last_seen`, `ix_progress_opened_at`, `ix_progress_finished_at`; listed in `.github/workflows/ci.yml`.
- Tests: `server/tests/test_funnel.py` (seeded cohorts, retention math with too-young cohorts, smoke/banned excluded, zero-data page, one failing section, the 90-day cap, no personal data). Details: `docs/operations.md` «Funnel and retention».
- Deploy: server only (no APK). Amin deploys version 1.27.0 from the Liara panel.
## app 1.26.3 (build 57): difficulty is a 5-level colour bar, not magnifying glasses

- One widget, `DifficultyBar` (`app/lib/theme.dart`), replaces the old `Difficulty` magnifier row: 5 equal rounded segments, level 1 on the RIGHT filling toward the left, filled segments in the level colour (1 green, 2 light green, 3 yellow, 4 orange, 5 red), the rest muted. Label per level: آسان، نسبتاً آسان، متوسط، سخت، خیلی سخت. The count and the label carry the meaning too (colour-blind safe); semantics «سختی ۴ از ۵». Null/out-of-range is clamped to 1..5.
- Shown in: archive card (compact, fixed 12 dp slot, no label), case intro (normal, with label), weekend screen header (compact, level 5 = خیلی سخت).
- No server text used «ذره‌بین» for difficulty (only avatar/frame names and case story text, left as is). App only: no push to `main`; APK from a branch pushed to `release`. Tests: `app/test/difficulty_bar_test.dart`.

## app 1.26.2 (build 56): rating is stars again, 1 on the right, a number under each star

- Amin did not like the hearts: the case rating is **stars** again (the solving score stays «پلاک»). The app reads right to left, so **1 star is on the right and 5 on the left** (it was reversed), and each star has its **number under it** so the player knows what he gives. One widget (`RatingPicker`) is used by the rating card and the write sheet; `RatingRow` shows a given rating the same way.
- App only: no server change, no push to `main` (APK from branch `release`). «چی تازه شده؟» release 56 replaces the unreleased 55 text.

## server 1.26.1, app 1.26.1 (build 55): «پلاک کارآگاهی» for solving, hearts for rating

- Amin: stars for solving and stars for rating together confused players. Now **solving gives plaques** («پلاک کارآگاهی», police-badge shield icon, brass): 3 = no mistake, 2 = one, 1 = more. **Rating a case used red hearts** (1-5; stars again in app 1.26.2) and the word «امتیاز». The data is unchanged: the server still stores `stars` for the plaque count and `rating` for hearts, so the leaderboard, weekly prizes, XP and achievements behave exactly as before. Only words and icons changed.
- Why «پلاک» and not «نشان»: «نشان‌ها» is already the achievements tab and the profile counter, so a second «نشان» would have recreated the confusion. To switch the word, replace «پلاک» in the app texts and the few server texts.
- Server texts only: mission, achievements (`stars_1`, `stars_10`), avatar `ex_threestar`, the weekly prize message and the privacy page now say plaques/امتیاز. No new call, no migration.
- «چی تازه شده؟» release 55 lists both changes.

## server 1.26.0, app 1.26.0 (build 54): invite codes explained, stars after every case, new archive

- **Invite codes (why testers got no coins):** the redeem itself works (the new player gets 100 coins at once; a test now proves it, and proves the inviter's 150 coins arrive as an inbox gift after the friend solved on 3 different days and the gift is claimed). What failed was the path around it: the only field was hidden in the profile, the first run never asked although the share text says «موقع شروع کد دعوت من رو بزن», accounts older than 7 days are refused (a tester with an older account sees an error), and the card promised the inviter's coins immediately. The app default coin numbers (300/150) did not match the server (150/100) when the config was missing; fixed.
- First run: after the guide, one optional screen «کد دعوت داری؟» (asked once, one tap on «بعداً» closes it). The invite card in the profile now says the rule in plain Persian, shows the closest friend's progress («x از ۳ روز»), how many friends came and were paid, and, for an invited player, his own progress. The share text names the 100 coins.
- New `GET /v1/referrals/status` (bounded, migration 0023 adds `ix_players_referred_by`).
- **Ratings and comments:** a big rating card right after a solve and on every finished case, including archive cases (one tap on a star rates and counts at once; an optional sentence; «بعداً» closes it). Case rows carry the average, the number of ratings and approved comments and the player's own rating (`rating_avg`, `rating_count`, `comment_count`, `my_rating`, cached 30 s per worker). The home card and the archive cards show them. A player who gave only stars may add words once; the stars stay.
- **Archive screen redesigned:** progress header (solved, stars, the price hint), coin chip that opens the shop, sort (newest, oldest, best rated, most solved), filters (all, unsolved, open, 3 stars, «ستاره ندادم»), wide cards with the scene, state (stars / lost / a brass «price · باز کن» button), difficulty and rating.
- «چی تازه شده؟» release 54 lists the three changes. Tests: `server/tests/test_invites_ratings.py`, `app/test/invite_rating_test.dart`.
- Deploy: server change (new call, migration), then the game APK from the same commit. Details: `docs/operations.md` «Invite codes, ratings, archive».

## server 1.25.7: less CPU per request on the app-start calls

- Why: the 500-player load test from Iran (15 Oct) stopped at 40-50 requests per second; the runtime meter showed each worker at about 50 % CPU (one core in all), the pool full and no 5xx. The app was CPU bound, about 24 ms of CPU per request.
- **Not measured:** the workspace could not install the server dependencies (PyPI unreachable), so nothing was profiled. These are code-review fixes of work that was clearly repeated per request; the speed gain is an estimate until the load test is repeated.
- `content.opens_at` is memoised on its pure inputs (publish day, hour, timezone). Before, `GET /v1/cases` asked `todays_case()` once per row, and every `todays_case()` rebuilt the opening time of all 50 cases (about 2,500 timezone computations per request). The list now asks once, and `_opened_case` no longer builds the opened list.
- `GET /v1/cases`, `GET /v1/cases/<id>` and `GET /v1/feed` send the model they already built (`fast_json`: same bytes) instead of validating it again and walking it a third time. The OpenAPI schema is unchanged.
- The bell/feed (`/v1/me` and `/v1/feed`): the "a case / a weekend chapter opened" items are built once per worker (60 s, bounded, nothing per player; the per-player `born` filter and the clock check still run per request) and only the `news` setting is copied instead of the whole config.
- Rate limiter: the trusted-proxy CIDR list is parsed once per setting value, not on every request.
- Same answers: `tests/test_perf.py` compares the new output with the old computation. No migration, no new setting, no rule changed (coins, stars, time and answers stay server-side).

## server 1.25.6: runtime meter (find the real limit of one worker)

- The 500-player load test (15 Oct) stopped at about 40-50 requests per second whatever the pool size or `WEB_CONCURRENCY`, and the Liara graphs showed idle CPU. This release adds a meter per worker so the next test says why: CPU share, event-loop lag, database connections in use, requests in flight, 5xx count.
- One WARNING line `runtime busy pid=... cpu=...% lag_ms=... pool=out/max inflight=...` at most every 10 s, only while the worker is busy (CPU 70 %+, loop lag 200 ms+, 50+ requests in flight or every connection checked out). No personal data.
- New admin call `GET /admin/api/runtime` (X-Admin-Key): the last minute of THIS worker (ask a few times, `pid` tells workers apart). No database use, no new setting, no migration.

## server 1.25.5: capacity for the small Liara plan

- New `server/tools/load_test.py` (N virtual players do what the app does at 21:00; ramp or `--burst`; reports requests, 429/5xx, p50/p95/p99, requests per second) and a 30-player sanity step in CI. New admin call `POST /admin/players/smoke-bulk`. How to run it from Iran: `docs/operations.md` «Capacity».
- Database pool per worker is bounded and configurable (`DB_POOL_SIZE`/`DB_MAX_OVERFLOW`/`DB_POOL_TIMEOUT`/`DB_POOL_RECYCLE`, defaults 5+5, 10 s).
- Per-worker TTL caches (`app/cache.py`) for the config rows, the solver counts on the case list and the public pieces of `/v1/config` (dropped when a case opens). Nothing per player or secret is cached.
- Rate limit: requests with a valid token are limited per player (`global_player`), the per-IP ceiling for them is a high flood guard (`global_ip_auth`); only requests without a valid token keep `global_ip`. Phones behind one carrier IP no longer block each other. Registration limits are unchanged (see the note in «Capacity»).
- Migration 0022 (additive): indexes `ix_progress_case_solved` and `ix_progress_rank` on `case_progress`.
- Docs: workers advice for 0.5 CPU, what to watch, upgrade advice.

## server 1.25.4, app 1.25.2 (build 53): weekend case, new format

- Timing: new weekend cases open Wednesday 21:00 and close Friday 21:00 (48 h), two chapters (0 h and 24 h). The reminder for a weekend opening is moved two minutes so it does not collide with the nightly one. This week's case is a one-off (Thursday 09:00 to Saturday 09:00).
- Accusing is allowed from chapter 1. Right + right early: 3 stars and +50 coins (`WEEKLY_EARLY_BONUS`); wrong costs a try.
- Two-part accusation (who + why/how, `format: 2` cases): both right = 3 stars, culprit only = at most 2 stars, wrong culprit = a try is lost and the case stays open. Older cases keep suspect + proof + motive.
- «نشان دادن مدرک»: show an evidence card to a suspect and hear a reaction written in the case file (3 shows per opened chapter, server-side count, repeats free, new `case_progress.shows` column). The reaction is never in the public case.
- Expired weekend cases are in the archive for 250 coins (`WEEKEND_ARCHIVE_COST`), «آخر هفته» badge, both chapters open, normal archive reward; a player who solved it live keeps it. Not buyable while it is open.
- Format guide for case writers: `docs/weekend-format.md`.
- App: «چی تازه شده؟». After an update the home screen shows a one-line banner (once per build; a fresh install shows nothing) that opens a titles-only sheet with «برو به …» jumps; the list is also in Settings as «چه خبر؟». Small red «تازه» tags (weekend tab and row, «نشان دادن مدرک») vanish when opened or after 7 days. The list is data in `app/lib/data/whats_new.dart`.

## server 1.25.3, app 1.25.1 (build 52): avatars and frames

- Profile avatars: 10 free faces (`det_01`-`det_10`), 8 earned by a challenge (10 cases, 7-night streak, 30-night streak, 25 three-star cases, 10 cases without hints, 3 weekend cases, story chapter 5, top 3 of a week) and 8 sold for coins (600-2500, `economy.AVATAR_PRICE`). Buying is once and forever.
- Frames drawn in code (`AvatarWithFrame`, one widget everywhere): free brass; earned bronze/silver/gold (ranks 3/6/9), ember (14-night streak), tape (50 cases), loupe (top 3 of a week); shop fingerprint 300, blinds 400, cuffs 600, stamp 600, neon 900, royal 1500 (`economy.FRAME_PRICE`). Only ember and neon move, and only on the profile and the leaderboard podium, and not when the phone asks to reduce motion.
- Server: table `player_avatars` (unique per player, kind and id) and columns `players.avatar_id`, `players.avatar_frame` (migration 0020, additive). `GET /v1/avatars` (catalog, owned, goal progress; unlocks reached goals), `POST /v1/avatars/{id}/buy` (402 not enough coins, 409 already owned, 422 not for sale), `PATCH /v1/me` accepts `avatar_id` / `avatar_frame` (422 `not_owned`). Goal unlocks are kept forever and shown as a banner (`gains.avatars`). Leaderboard rows and the profile carry `avatar_id` and `avatar_frame`. The buy route uses the `wallet` rate limit.
- App: «چهره و قاب» screen (tabs چهره‌ها / قاب‌ها, filter همه / باز‌شده / قفل‌دار, locked cards with goal and progress bar, price chips, confirm before buying). Old profiles keep their face (`det_NN` from the old index).
- Operator: nothing to set. The champion avatar and the loupe frame are granted on the player's next visit after the weekly prizes are paid.

## server 1.25.2: no more «smoke-» test players in the database

- `tools/smoke_test.py` now deletes its own throw-away player at the end (`DELETE /v1/me/smoke`, only accepted for device ids starting with `smoke-`, a real player gets 403), so every test run leaves nothing behind.
- Admin call `POST /admin/players/purge-smoke` removes all old «smoke-» players completely (every row of theirs, up to 1000 per call; call again if `more` is true). Call it once after this version is live.

## server 1.25.1, app 1.25.0 (build 51): stars without a comment, red marks on wrong accusations

- Rating a case needs only stars now: the text is optional. Stars alone are counted at once (they are in the average, not listed as a comment); a written comment still waits for the admin. One rating per player and case, as before.
- After a wrong accusation the wrong suspect, the wrong evidence card (right suspect only) and the wrong motive (weekend case) stay on screen with a red frame and a «اشتباه» tag and cannot be picked again. A selected choice now has a brass frame, so red always means wrong. A card is never marked wrong after a wrong SUSPECT (we cannot know if it was right).
- The server remembers each player's wrong accusations (`case_progress.wrong_tries`, at most 10, additive column), so the marks survive a reinstall or a new phone.
- The result screen of a SOLVED case shows «اشتباه‌های تو در این پرونده» with every wrong accusation in order; it never shows for a lost case or a clean solve.

## server 1.25.0: coins are scarcer, missions change at 21:00

- Economy (numbers only, existing players keep their coins): solving a case pays 30/20/10 for 3/2/1 stars (was 60/40/20); daily bonus 15; streak bonus 60; login calendar 10,10,15,15,20,25 and envelope 40-80; mission chest 30 (+60 every 7th day); archive case 150 coins (was 120); invites pay 150 to the inviter and 100 to the new player. Start coins and the secure-account reward stay 100.
- Achievements pay about 60% less (total about 3,410 coins instead of 8,570). «حساب امن» now says phone number and pays 10 (the 100-coin secure reward is paid separately).
- Daily missions now run from 21:00 to 21:00 (`content.mission_day_str`), the same moment the new case opens, instead of resetting at midnight; the countdown in the app reads `next_at` from the server. One-time effect of the switch: a player who already claimed the chest earlier tonight may be able to claim one more.

## server 1.24.5: case c018 rewritten, story chapter 1 in the choices format

- Content: nightly case c018 «سؤال هفتم» (opens 16 Oct) rewritten under the case-writing rules: difficulty 4, type 8 (the helpful witness is the culprit), people-first clues, side secrets for every suspect; blind-tested. Its notification body is updated.
- Story: s01ch01 «هفت‌ستاره» now plays as a real choices chapter (5 scenes, two real branches, a locked option, board people and clues); the case itself is unchanged. Story stays paused (`opens_at` 2099).
- Rules: CLAUDE.md gets «Business priority» and «Story opening gate».

## server 1.24.4: take a phone number over from another account

- «وصل کردن شماره» has a checkbox «اگر این شماره به حساب دیگری وصل است، از آن بگیر»: the number is removed from the other account (it stays, as a guest, nothing deleted) and linked to this one. Logged as `release_phone` (last 4 digits only). Without the checkbox it is still refused with 409.

## server 1.24.3: admin can link a phone number to a player

- Admin panel, player page: «📱 وصل کردن شماره» attaches (or replaces) the phone of an account, so its owner signs in with that number. No SMS, no coins; refused if the number belongs to another account (409 `phone_taken`). Logged as `link_phone` with the last 4 digits only. `POST /admin/api/players/{id}/phone`. The player page also shows the masked number.

## server 1.24.2, app 1.24.2 (build 50): email sign-up removed

- The app no longer offers email + password (it was never verified). Securing an account is phone-only. Existing email accounts keep working: the sign-in sheet has a small «ایمیل قدیمی» tab and the phone gate asks them to link a number. The change-password row is gone.
- Server: `POST /v1/auth/email` answers 403 `email_closed` for an account without an email unless `EMAIL_SIGNUP_ENABLED=true` (default false), so old app builds can't create new email accounts. Google login is postponed until we know it works for players in Iran.

## server 1.24.1, app 1.24.1 (build 49): email accounts must link a phone

- Profile has `needs_phone` (email-secured, no phone yet). The app then shows a full-screen, non-closable «حسابت رو به شماره‌ات وصل کن» until the phone is verified; everything stays on the account and no second reward is paid. Guests are never forced; new installs keep the soft prompts. Kill switch: `REQUIRE_PHONE_FOR_EMAIL=false`. Email login still works as a backup. Old app versions do not show the screen.

## server 1.24.0, app 1.24.0 (build 48): messages hub, missions card, suspect intros

- App Home: the mail icon is gone. The avatar (top right) now has a small bell and a red unread pill; tapping it opens the new «پیام‌ها و نشان‌ها» screen (profile card, messages/notifications with filters and «خواندن همه», gifts with «دریافت N سکه», and the badge wall: gold for earned, grey dashed for locked, tap a badge for how to earn it). The same bell sits at the top of the weekend, story, leaderboard and profile screens and in the case header; the number is one shared value, so all bells change together.
- App Home: «مأموریت‌های امروز» is now a big card right under tonight's case (chest, progress ring, three missions with bars, a button to the right place «ادامه: …» or «باز کردن صندوقچه», chest streak, countdown to midnight). The case hero card is unchanged.
- App case screens: «آدم‌های پرونده» snap rail under the case text (portrait, name, role, intro), small portrait chips on evidence cards that name a suspect (tap = quick peek, then the full suspect sheet), intro line in the Suspects tab. Old cached cases without intros show nothing extra.
- Server: `GET /v1/feed` (merged feed: gifts, badges, nightly/weekend openings, announcements; max 40, last 14 days), `POST /v1/feed/seen`, `unread` in `GET /v1/me`. New `players.feed_seen_at` (migration 0018, additive, listed in CI). Gifts are still claimed with the existing inbox claim (pays once).
- Content: every suspect of all 50 nightly cases, w001, w002 and s01ch01 has a neutral `intro` (20–90 characters, 270 in all). The validators now require it; `docs/case-writing-rules.md` tells the writing tasks to add it to new content.
- Deploy: needs the server to be deployed (new endpoint and intros); the app works with the old server (no bell number, no intros) until then.

## server 1.23.0, app 1.23.0 (build 47): secure the account with a phone number

- App: «امن کردن حساب» is now phone-first (number, 5-digit SMS code, resend countdown; email stays as a link). Offers: a sheet after the first solved case (once), a sheet before the first coin purchase (once per app start, «ادامه‌ی خرید بدون امن کردن» closes it and the purchase goes on), a bold card on Home until secured, a red dot on the Profile tab, «ورود با شماره‌ی موبایل» in the sign-in sheet. Profile/Settings show the masked number.
- `SECURE_REWARD` 200 → 100 (coin rebalance). Privacy and delete-account pages mention the phone number.
- Needs on Liara: `SMS_MODE=ghasedak`, `SMS_API_KEY`, `SMS_TEMPLATE`, `PHONE_PEPPER` (see 1.22.0).

## server 1.22.1: «پیامک تست» in the admin panel

- Health tab: type a mobile number and send one real code SMS to check Ghasedak (key, template, plan). Shows what the provider answered when it fails. Limits as for players (1 a minute per number, daily ceiling). `POST /admin/api/sms-test`.

## server 1.22.0: phone-secured accounts (SMS code, Ghasedak)

- New endpoints: `POST /v1/auth/phone/send` + `/verify` (a logged-in player adds a phone number; one number per account; the one-time `SECURE_REWARD` is paid like for email), `POST /v1/auth/phone/login/send` + `/login` (new device: code to the number, logs the old device out). `secured` in the profile is now true for email OR phone; new field `phone` (masked, last 4 digits).
- Only a keyed HMAC of the number is stored (`players.phone_hash`, unique) plus the last 4 digits; codes are 5 digits, hashed, valid 5 minutes, 5 wrong tries burn them. Migration 0017 (+ table `phone_codes`), listed in CI.
- SMS costs money, so everything is strict and fail-closed: `sms_send` (per IP 3/10 min, 10/day), `sms_phone` (1/min, 3/h, 6/day per number), `sms_device` (6/day), `sms_daily` (3000/day for all, `RL_SMS_DAILY`), `sms_verify` (10/10 min per number). A number that is already taken, or unknown at login, costs no SMS. `SMS_ENABLED=false` is the kill switch. Setup in `docs/operations.md`.
- Error codes: `bad_phone`, `phone_taken`, `phone_already_set`, `bad_code`, `code_expired`, `sms_unavailable`, `sms_failed`.

## server 1.21.2: no culprit hint for hasty accusations

- «Right person, wrong proof» told a probing throwaway account who the culprit is. Now only a player who investigated (180 s active, 2 suspects interrogated: the same bar as 3 stars) gets that nudge and the free proof misses; a hasty accusation of the culprit with wrong proof gets the plain «wrong_suspect» answer and costs a try. Players who read the case first see no difference. Server only, no app build.

## server 1.21.1, app 1.22.1 (build 46): anti-cheat

Every case has one answer, so the threats are a throwaway account that loses a case and reads the answer for the main account, and farming coins with many accounts. Rules (details in `docs/operations.md`, section Anti-cheat):

- **Delayed answer.** A lost case no longer returns the culprit, proof or explanation until the case closes: nightly case, the next case opening; weekend case, its closing; story chapter, 24 h after the failure; archive cases, at once. The result screen shows «پاسخ ‹وقت› منتشر می‌شه» with a countdown and the case page shows the solution by itself once it is public. Solvers still see the explanation. `/stats`, the case detail and the story outro/thread are closed the same way (new `case_progress.reveal_at`, `answer_at` in the API).
- **Proof of investigation.** 3 stars and a leaderboard place (daily, weekly) need `MIN_ACTIVE_SECONDS` = 180 s of active time and 2 interrogated suspects; otherwise the case is still solved but with 1 star, the normal 1-star reward, no leaderboard entry. The result screen says «برای ۳ ستاره، پرونده رو کامل بررسی کن». Old apps that send no active time can only get 1 star. (`case_progress.ranked`)
- **Throwaway accounts earn little.** `START_COINS` 150 → **100**. The inviter's reward is paid only after the invited player solved cases on **3 different days**, at most **5 paid invites a week** per inviter and **1 per device** (table `referral_payouts`, unique rows, `players.referral_paid`); the invited player still gets his 150 at once. New registrations: **3 per device and 10 per IP per day** (HTTP 429 with a friendly message the app shows). Accounts younger than **48 h** without email are hidden from all leaderboards and weekly prizes (they still play).
- **Per-player shuffle** of suspects and evidence (deterministic from player id + case id, ids unchanged).
- **Scripts.** `accuse` was already 1 request / 3 s and 20 / h per player; registration limits above; Myket/Bazaar tokens were already verified with the store and unique (`purchases.purchase_token`), nothing to change.
- **Cheat report.** `GET /admin/cheat-report?days=7` (admin key): devices with 3+ accounts, solves under 60 s of active time, 4+ new accounts with the same first answer within 10 minutes. A short weekly summary is written to the admin log (`cheat_report`). Ban with `POST /admin/players/{id}/ban`.
- Migration 0016 (columns `players.referral_paid`, `case_progress.ranked`, `case_progress.reveal_at`, table `referral_payouts`), listed in CI. Rate-limit counter rows are now kept 49 h (daily windows).

## server 1.21.0, app 1.22.0 (build 45): story chapters with choices

- **Story mode becomes interactive** (Bandersnatch style): a chapter is a few short scenes, each with 2-3 options; a choice can lock or open paths and relationships, an option can be locked until a clue from earlier is held, and nothing blocks finishing the chapter. After the last scene the normal interrogation and accusation continue unchanged. New **season case board** («تابلوی پرونده»): people with a relationship state, clues held, locked or skipped clues in gray.
- Server: `scenes` / `ending` / `board` in the chapter JSON, validated by `validate_story` (reachable, no dead ends or loops, locked clues obtainable earlier); endpoints `GET /v1/story/chapter/{id}/state`, `POST /v1/story/chapter/{id}/choose`, `GET /v1/story/board`; table `story_state` (migration 0015, listed in CI). Chapters in the old format still play (one scene, one «شروع» option); chapter 1 is only wrapped in the new structure. Format and authoring rules: `docs/story-mode.md` (`FORMAT_READY: choices-v1`).
- **Story is still paused** on production (opens_at 2099); it is reactivated after the new app is installed and tested.

## server 1.20.2: admin panel look

- All tabs are visible on a phone (they wrap into rows instead of hiding to the right), so players, comments and actions are easy to find. New quick buttons on the first screen: pending comments, message/gift to everyone, players (ban, coins).
- The panel uses the game's font (Vazirmatn, served from `/static/fonts/`, three fixed files) with bigger, tabular numbers.
## admin app 1.0.1 (build 2): panel questions work

- The admin app now shows the panel's confirm / notice boxes as normal dialogs, so ban, gift / message to everyone, unlock IP and delete comment work even with an older panel (server 1.20.0). Build with `release-admin`.

## app 1.21.1 (build 44): comments button on every finished case

- The case screen of a solved or failed case (daily, archive, weekend) now has the «نظر کارآگاه‌ها» button under the statistics, not only the result screen.
## server 1.20.1: admin panel works in the admin app again

- Ban, gift / message to everyone, unlock IP and delete comment did nothing inside the admin app: its web view shows no browser pop-ups, so `confirm()` answered «no». The panel now asks in the page itself (`ask()`) and shows a small notice instead of `alert()`. No admin APK rebuild is needed.

## server 1.20.0, app 1.21.0 (build 43): case comments, stars and replies

- A detective who **finished a case** can leave 1-5 stars and a comment (3-300 characters, no links or @ids), once per case; others can reply (2-200 characters) to approved comments. Everything waits for the admin: the writer sees their own comment marked «در انتظار تأیید», nobody else does. A rejected comment can be rewritten. Entry point: «نظر کارآگاه‌ها» button on the result screen.
- **Admin panel**: new tab «💬 نظرها» (pending / approved / rejected / hidden, filter by case with pending count and average stars). Actions: approve, reject, hide, delete (logged in `admin_log`). The admin app shows the panel, so no admin APK rebuild is needed.
- Server: table `case_comments` (migration 0014, listed in CI), routes `GET/POST /v1/cases/{id}/comments`, `/admin/api/comments*`, rate limit policy `comment` (2/20 s, 10/h per player), kill switch `COMMENTS_ENABLED=false`. Also carries the «کارآگاه» wording build (app 1.20.6).

## app 1.20.6 (build 42): «کارآگاه» instead of «نفر»

- Everywhere the app counts players it now says «کارآگاه» («۱۰ کارآگاه حلش کردن», «۱۰ کارآگاه اول», «اولین کارآگاه باش!», invite-code message, guide). Story text of the cases still says «نفر» for people in the story; suspects are counted as «مظنون» in the new cast strip.

## server 1.19.2, app 1.20.5 (build 41): Cafe Bazaar billing + detective icon

- **Payments now go through Cafe Bazaar** (Poolakey plugin) instead of Myket; Myket is switched off for now (the server still understands `store: myket`, nothing sends it). The app needs the secret `BAZAAR_RSA_KEY` (GitHub secret, the RSA public key from the Bazaar developer panel) at build time; the server needs `BAZAAR_MODE` (`api_secret` or `oauth`) and its credentials on Liara (see docs/operations.md). Share/update links point to the Bazaar page; the health screen flags `BAZAAR_MODE=fake` in production.
- **New app icon**: the detective with magnifier and case file (launcher, adaptive icon, in-app logo, 512 px store icon `app/tools/launcher/store/icon_512.png`).

## server 1.19.1: admin panel look, tab fix, readable charts

- Panel: new look (gradient header, pill tabs that scroll sideways, coloured KPI cards); the open tab is remembered, and a slow answer from a previous tab can no longer overwrite the current one. «فعالیت زنده» rows no longer jump to «بازیکن‌ها» when tapped by accident: only the player name is a link.
- «نمای کلی» charts now print the value on every bar, show today / total / daily average / best day (and the change since yesterday), an average line, and tapping a bar shows that day's date and number.
- Admin app: branded splash, lock and key screens, gradient app bar (rebuild with `release-admin`).

## server 1.19.0, app 1.20.4 (build 40): rate limiter + «درباره‌ی برنامه»

- **Rate limiter** rewritten: a policy table (burst + sustained tiers, every value overridable with `RL_<NAME>`), shared counters
  for the strict limits (`rate_hits` table, or Redis when `REDIS_URL` is set), bounded in-memory counters for the generous ones,
  player-or-IP keys, spoof-proof client IP, fail-open/closed rules, `429` JSON with `Retry-After` and `X-RateLimit-*`,
  admin lockout (5 wrong keys → IP locked 15 min). See `docs/operations.md` «Rate limits». `start.sh` now runs uvicorn with
  `--no-proxy-headers` (the IP is worked out by the limiter).
- Admin panel: Health shows blocked requests, top blocked keys and active lockouts, with a button to clear a lockout (admin log);
  Overview shows how many players use each app version; the player page shows version, platform, OS and device model.
- Migrations 0012 (`rate_hits`) and 0013 (player client columns).
- App: handles `429` (message with countdown, a retried GET at most twice with exponential backoff + jitter, saved copy shown),
  reports its version once per start (`POST /v1/me/client`), and Settings has the new «درباره‌ی برنامه» card (tap = copy support info).
  Not released yet (the avatars task ships the APK).

## server 1.18.0 + admin app 1.0

- New small **admin app** (`admin_app/`, Flutter): a full-screen wrapper of the web panel `/admin/ui` for Amin's own phone. The admin key is typed once on the phone and kept in the Android Keystore (never in the APK or repo); the app opens `/admin/ui#k=<key>` and the page signs in from the URL fragment, then removes it from the address bar. Device-lock gate and screenshot block are switchable in the app. APK: workflow `release-admin.yml`, branch `release-admin`, GitHub release `admin-latest`. See `docs/operations.md`.
- Panel «سلامت» (Health) screen rebuilt: server (version, uptime, workers, DB latency and size), TLS days left for gaamly.ir and thecase.liara.run, content ahead / next weekend case / story chapters / validation, players today, app versions, security flags, Liara balance card. New admin endpoints `GET /admin/api/health2` and `GET /admin/api/liara` (token `LIARA_API_TOKEN` read on the server only; 5 min cache, one real call per 30 s). Panel also refreshes on pull-down on touch screens. No migrations.

## app 1.20.3 / server 1.17.2: dead address removed

- Removed the dead thecase.liara.run address; the only server address is https://gaamly.ir. Players on old APKs that only know the old address stay offline until they update. The uptime watch, release smoke test, docs and tests now use gaamly.ir only; the one-off probe workflow is deleted.

## content: story season 1 chapter 1

- Story mode season 1 «کبریت سوخته» has its bible (`server/app/content/story/s01/bible.md`) and chapter 1 «هفت‌ستاره» (`s01/ch01.json`). From 2026-10-12 00:00 Tehran `/v1/config` shows `upcoming.story.open = true`. Chapters 2–3 follow on the next nightly runs.

## app 1.20.2: new domain gaamly.ir

- The app now tries `https://gaamly.ir` first and falls back to `https://thecase.liara.run`. The uptime watch and release check use the same two addresses. The package name `ir.gammly.parvandeh` is unchanged. Players on older builds only reach the server through thecase.liara.run, so they need this update if that address stays down.

## server 1.17.1: admin disabled without a real key

- The admin API and panel now refuse every request while `ADMIN_API_KEY` is still the built-in dev value, whatever `ENV` is (that value is public in the repo). Set a long random `ADMIN_API_KEY` on Liara to use them.

## server 1.17.0: admin panel

- Admin panel at `/admin/ui` (asks for the admin key; nothing is stored on the page): overview charts, live activity feed, player search and full player timelines (cases, coins, purchases, missions, same-device accounts), per-case difficulty stats, money, health, gift / broadcast / ban buttons. JSON under `/admin/api/*`, all behind `X-Admin-Key`. New table `admin_log` records gifts, broadcasts and bans.

## Package name: ir.gammly.parvandeh

- The store package name changes from the placeholder `ir.aminsalem.the_case` to `ir.gammly.parvandeh` (reverse of the gammly.ir domain + the game), set in `app/tools/patch_android.py`. Server defaults for Myket/Bazaar package names and store links follow. It must never change again after publishing. This build is a NEW app for Android: older test installs do not update to it.

## 1.20.1 (app build 37, server 1.16.2): missions and arrows

- The mission «۲ پرونده حل کن» is no longer picked: a free player gets one new case a day (archive cases cost coins), so it could not be finished by everyone. Every daily mission can now be completed for free.
- Chevron arrows (›) in lists and buttons were showing as `>` in the right-to-left layout; they now point `<` for «go in» and `>` for «previous» everywhere.

## 1.20.0 (app build 36): intro and full guide

- New `GuideScreen`: an 8-page intro (welcome, nightly case, investigating, accusing and stars, weekend case, story, coins/rank/prizes, reminders) shown once to new players before the home screen (players who already solved a case never see it), followed by the existing in-case coach marks.
- Settings → «راهنمای کامل بازی» opens the same guide any time.

## server 1.16.1: weekend case w002

- New weekend case w002 «فانوسِ نارنجستان» (Thursday 2026-10-15): opens 09:00 (`open_hour` 9), chapters Thursday/Friday/Saturday 09:00 (`at_hours` 0/24/48), closes Sunday 21:00 (`closes_hours` 84); with its notification teaser.

## 1.19.0 (app build 35, server 1.16.0): story mode

- The «داستان» tab is now the real story mode (it opens by itself once the opening time has passed AND chapters exist; until then the banner and countdown stay). A career map shows the season's chapters as a path: finished ones with stars, the open one, and locked ones with a countdown, «با یک حکم باز کن» or «رد شدن با سکه». A warrant chip («N حکم») shows what the player holds.
- Each chapter is a full case played on the normal case screen. Before it, سرگرد ناصری introduces it in a speech card with his portrait; after the accusation he reacts (win or lose) and leaves the chapter's season thread. His own wording of the hints is supported (`partner_hints`).
- Rules (server, `/v1/story`): chapters 1–3 are free and open one after another; from chapter 4 the next one opens when the previous is finished AND the player spends 1 warrant, or 12 hours have passed, or coins skip the wait (120 coins at the start of the wait, falling to 10 as it runs out). Wrong order is refused. The story tab asks the phone to announce when the wait ends.
- Warrants «حکم بازرسی»: +1 for solving tonight's case, +1 when all the day's missions are done (once a day), +1 at streaks of 3, 7, 14 and 30 nights, +1 for the weekend case. They appear in the profile and in `gains` (a banner and a «+۱ حکم بازرسی» note on the result screen).
- New: table `story_progress`, column `players.warrants` (migration 0010, no data changes). Chapter files live in `server/app/content/story/sNN/chNN.json` (see docs/story-seasons.md); no folder or no files means «به‌زودی». No chapters are written yet.

## 1.18.0 (app build 34, server 1.15.10): notifications written for each case

- Every night's notification now carries that case's own teaser (all 50 cases have a hand-written, spoiler-free title and line in `server/app/content/notify.json`, all different), the evening streak reminder names tonight's case, the weekend case announces itself on Thursday 09:00 and again when chapters 2 and 3 open, and the story announces its opening. The server sends the plan in `/v1/config` (`notify`); if a teaser is missing it builds a text from the case's title and place. `Reminders.storyReady` is ready for the story chapter wait (the story build wires it).
- The case-writing rules now require a teaser entry for every new or rewritten case.

## server 1.15.9: weekend mission can always be finished

- The mission «توی پرونده‌ی آخر هفته با ۲ مظنون صحبت کن» only counted suspects a player had never opened before, so someone who had already talked to the suspects (or solved the case) on an earlier day could not finish it, which also blocked that day's chest. Now each suspect counts once per day, even if met before. Lifetime counters (achievements) are unchanged. The mission text lost the confusing «تو».

## 1.17.8 (app build 33): suspect marks are kept

- Fix: tapping «مشکوک» / «بی‌گناه» on a suspect was only kept if the sheet was closed with «بستن». Swiping the sheet down, tapping outside it or pressing back lost the mark. Now the mark is saved the moment it is tapped.

## 1.17.7 (app build 32): store name in the shop texts

- The shop texts say «مایکت» or «کافه‌بازار» depending on the build's STORE setting (default stays Myket). Real Cafe Bazaar payments still need the Bazaar billing code in the app (not built yet).
- Checked all case, weekend and story files for typing slips (Arabic letters, doubled words, «تو تو», spacing): nothing to fix.

## 1.17.6 (app build 31): wording clean-up

- Fixed awkward or wrong Persian in the app: «تو تو ۱۰ نفر اولی» is now «جزو ۱۰ نفر اولی!», the archive line reads «۳ از ۱۰ پرونده رو حل کردی», and about 20 more texts were smoothed (countdown labels, the weekend tab, story how-it-works, invite rewards, error messages, the quick-riddle mention removed from the rank text).

## 1.17.5 (app build 30, server 1.15.8): weekend case moves to the mornings

- New weekend cases open **Thursday 09:00**, chapter 2 on **Friday 09:00**, chapter 3 on **Saturday 09:00**; accusing is possible from chapter 3 until **Sunday 21:00**. They no longer collide with the 21:00 nightly case. A weekend case file may set `open_hour` and `closes_hours`; without them (like w001) the old timing (21:00, closes Sunday 00:00) is kept.
- The weekend tab texts and the "next opening" fallback countdown follow the new schedule.

## 1.17.4 (app build 29): real music

- New recorded sounds, converted to real Ogg Vorbis (the files were MP3 data with an .ogg name, which some phones refuse), loudness-matched, and the 60 s loops cross-faded so they repeat without a click: `amb_home` (home and other tabs), `music_weekend` (آخر هفته tab), `music_story` (داستان tab), `music_result` (a short ending after a solved case).
- Each main tab fades into its own music. Total size about 2.3 MB.

## server 1.15.7: nightly cases c020–c024 rewritten harder

- Five nights (18–22 October) get new, harder stories under the case-writing rules: «ساعتِ ایستاده‌ی برج» (two people, one plan), «صندوق آهنی سرای گلشن» (motive inversion), «پالتوی شتری» (one coat through five hands), «کوپه‌ی شماره‌ی هفت» (a timetable alibi) and «عطردانِ شاه‌نشین» (a hidden marriage). Same ids, numbers, dates and scenes; new portraits; all blind-tested; case log updated.

## 1.17.3 (app build 28, server 1.15.6): weekly ranking prizes

- When a week (Saturday to Friday) ends, the top 10 on the weekly leaderboard get coins in their inbox with a message: 1st 300, 2nd 200, 3rd 150, 4th to 10th 75. Paid once per week, automatically (hourly check + when the inbox opens). The week that ended on Fri 9 Oct is paid right after this deploy.
- The phone shows a notification when a prize arrives, and a weekly Saturday 10:00 reminder to look at the result.

## server 1.15.5: weekend case w001 rewritten harder

- «شب برفی ویلای صدری»: chapters 2 and 3 rewritten so the answer can't be guessed, only proven by combining cards from all three chapters. Chapter 1 (intro, suspects, first cards) is unchanged; a few suspects got extra answers. Blind-tested; case log updated.

## 1.17.2 (app build 27, server 1.15.4): no accusing before the last chapter

- Weekend case: the server refuses an accusation until the last chapter is out (the proof cards are in it), so no try is wasted; the app shows «متهم کردن از فصل آخر» instead of the button until then.
- Everyone who accused «شب برفی ویلای صدری» (w001) on the first night gets their tries back (database migration 0009); nobody could have solved it yet.

## 1.17.1 (app build 26): two server addresses, server watch

- The app knows both server addresses, https://gammly.ir and https://thecase.liara.run, and uses whichever answers (it remembers the last one that worked). A request that could not connect is tried on the other address; one that timed out is not sent twice.
- New GitHub workflow «Server watch»: every 30 minutes it checks /health on both addresses and fails (GitHub notifies the owner) when neither answers. Optional Liara wallet check with the LIARA_API_TOKEN secret and LIARA_MIN_BALANCE variable.
- Release notes also show gammly.ir health.

## 1.17.0 (app build 25): redesigned home, archive, accuse, result, shop and leaderboard

- Home: a top bar with portrait, name and rank (tap: profile), a red 🔥 streak chip (tap: the streak card with insurance in a small sheet), coins (tap: shop) and the inbox. One big card for tonight's case (scene, crime tape, «پرونده‌ی امشب · شماره‌ی N», title, place · how many solved it, «شروع تحقیقات» or how it went) with «پرونده‌ی بعدی: hh:mm:ss» inside it. Under it only one-line rows: «مأموریت‌های امروز» with three progress pills, «آخر هفته: …» with the time left or «به‌زودی», «بایگانی پرونده‌ها» (N پرونده · M تا حل کردی), and for guests «حسابت رو امن کن». The separate next-case card, the big streak card, the weekend card and the inline archive list are gone from home.
- New archive page: «بایگانی» with «X از Y حل شده», filters همه / حل‌نشده / رایگان / ۳ ستاره, a two-column grid (locked cases dimmed with a lock and the coin price), pull to refresh. Tapping opens or unlocks a case exactly as before.
- Accusing is now a stepper with «مرحله‌ی N از M» and a bar: the suspect, then the proof card, then (weekend case) the motive, with «ادامه» / «قبلی». Above the final button an amber card «اتهام تو: … · با …». A wrong try goes back to the step that was wrong. Same API call and messages.
- Result: the big stamp and stars, one small row of rewards (coins, nights in a row, rank; tap the rank for the leaderboard), a slim new-badge banner, the culprit with the explanation folded to three lines («ادامه‌ی توضیح ▾»), «بقیه چی فکر می‌کردن؟», then a red «پز بده» (a short text with the case number, the stars and the app link) and «برگشت به خانه».
- Shop: the 30-day VIP on top as a brass «پیشنهاد ویژه» card with a red «بخر»; three equal coin packs (محبوب / بهترین ارزش), the starter pack, then «با سکه» (streak insurance). No green buttons anywhere (green only means correct).
- Leaderboard: a podium for the top three (2 – 1 – 3, a crown on the first, brass / silver / bronze rings), the list from 4, and your own row pinned at the bottom: «تو · N رتبه تا ۱۰ نفر اول» or «تو تو ۱۰ نفر اولی!».
- Case: the evidence tab shows «X از Y مدرک دیده شده» (cards you tapped or pinned, kept with your notes).
- First case ever: three short coach marks over the case (مدارک رو بخون → از مظنون‌ها سؤال کن → با مدرک متهم کن), skippable with «رد کن», shown once. Players who already solved cases don't see it.

## 1.16.0 (app build 24): profile and settings

- The profile is now just the detective: a header card (portrait with a pencil to change it, name with a pencil to rename, rank, XP and how many points to the next rank; tap it for the rank ladder), three numbers (پرونده‌ی حل‌شده، زنجیره، بهترین زنجیره), the four latest badges with «همه» for every achievement, and the invite card with «بفرست» and «کد دوستت رو داری؟». Guests see one amber line «حسابت هنوز امن نیست…» with «امنش کن». The streak badges moved out (they are achievements already).
- New Settings page behind the ⚙ at the top of the profile: حساب (امن کردن حساب / عوض کردن رمز, ورود یا انتقال از گوشی دیگر), ظاهر (فونت و اندازه‌ی متن), صدا و اعلان (صدا و موسیقی, یادآوری پرونده‌ی هر شب), پشتیبانی و قوانین (تماس با ما when the server config has `support_url` or `support_email`, حریم خصوصی, قوانین), then «حذف حساب» and the app version.
- Every account form opens in a bottom sheet. Signing in from another phone is one sheet with two tabs, «با ایمیل» and «با کد انتقال», and a warning that this phone's progress is replaced. Same API calls as before.

## server 1.15.3: harder cases 13–16

- c013 «جام برف‌چال» (staged scene), c014 «اسطرلاب ریگ‌سفید» (hidden relationship), c015 «خروجیِ بسته» (guilty knowledge) and c016 «آزمایشگاه ۲۰۴» (not what it seemed) rewritten under the case-writing rules: difficulty 4, new plots, painted portraits, blind-tested. Case log updated.

## server 1.15.2: daily missions without riddles

- Every day: «پرونده‌ی امشب رو حل کن», one skill mission (۳ ستاره / بدون سرنخ / بدون اتهام اشتباه) and one investigation mission (بازجویی از همه / حرف زدن با ۳ مظنون / حل ۲ پرونده). Friday and Saturday, while the weekend case is open, the third one is «تو پرونده‌ی آخر هفته از ۲ مظنون بازجویی کن».
- No mission makes you spend coins any more (buying a hint / unlocking an archive case are out). Riddle achievements are hidden while riddles are off.

## 1.15.1 (app build 23, server 1.15.1): quieter home, weekend countdown fix

- Quick riddles are hidden for now: no «روزانه» tab and no riddle card on home; daily missions no longer ask for riddles (the missions list opens from the home row).
- Weekend countdown: when the server does not send the next opening time it now counts to the next Thursday 21:00 (it wrongly showed tonight's 21:00). The rules card says the case stays open until the end of Saturday.
- Story countdown falls back to Mon 12 Oct 00:00.

## 1.15.0 (app build 22, server 1.15.0): weekend and story tabs

- Two new main tabs: «آخر هفته» (this weekend's big case, or a banner with a countdown to the next one, opening Thursday 21:00) and «داستان» (season 1 «کبریت سوخته» with سرگرد ناصری, counting down to Monday 12 Oct 00:00).
- The shop moved to the coin chip; the bottom bar is now خانه، روزانه، آخر هفته، داستان، برترها، پروفایل.
- Server: /v1/config has `upcoming.weekend` and `upcoming.story` (title, time, open).

## 1.14.1 (app build 21, server 1.14.1): permanent signing key

- The APK is now signed with the permanent release key (the same one Myket will use). This is the last version that needs an uninstall; every later version installs over it and keeps the player's data.

## 1.14.0 (app build 20, server 1.14.0): font and text size

- Profile → «فونت و اندازه‌ی متن»: choose the font (وزیرمتن، ساحل، شبنم، استعداد) and the text size (کوچک، معمولی، بزرگ، خیلی بزرگ), with a live sample. The choice is saved on the phone and applies to every screen right away.

## server 1.13.3: harder cases 11 and 12

- c011 «مرواریدهای اتاق ۲۱۴» and c012 «سیصد پرس» rewritten under the case-writing rules (difficulty 4, blind-tested). Case log updated.

## server 1.13.2: harder case 10, weekend case reviewed

- c010 rewritten under the case-writing rules (difficulty 4, «پرده‌ی دوم», blind-tested).
- w001 reviewed before it opens: surface-only motives, side secrets with explaining clues for every innocent suspect, spoken Persian answers, a second left-hand ring so chapter 3 is needed (two new clues: e17–e19). Plot, chapters and solution unchanged.

## server 1.13.1: harder case 9

- c009 rewritten under the case-writing rules (difficulty 4, new plot «لنگرگاه چهار قلاچ», blind-tested).

## 1.13.0 (app build 19, server 1.13.0): crime-scene tape

- Opening a case: two yellow police tapes («صحنه‌ی جرم • وارد نشوید») snap across the screen and are pulled away.
- A strip of tape stays across the case intro and along the bottom of the case header.
- Evidence cards carry numbered yellow evidence markers, like the tents at a real scene.

## 1.12.0 (app build 18, server 1.12.0): "Evidence room" colors

- New palette: neutral charcoal backgrounds (no pure black), warm off-white text, police-tape amber accents, a softer red for stamps and buttons, calmer green. Easier on the eyes at night; portraits and scenes stand out more.

## 1.11.1 (app build 17, server 1.11.1): 8 more portraits

- Exact faces for roles that borrowed one: boat captains (c027, c049), train conductors (c023, c043), the male night
  nurse (c028), receptionists (c019, c031, c039, c044, c048), archaeologists (c014, c034), IT specialists (c002,
  c022, c042) and wedding DJs (c017, c037). 48 portraits in all.

## 1.11.0 (app build 16, server 1.11.0): painted art

- 20 painted scene backgrounds replace the drawn ones, with a slow camera drift and rain, snow or floating dust.
- 40 painted suspect portraits; every one of the 257 suspects in the 50 cases and the weekend case now has one,
  matched by gender, age and job (no repeats inside a case; the twins in c021 share a face).
- 10 painted detective avatars for players (home, profile, leaderboards).
- All art is WebP: about 1.6 MB in total.

## 1.10.0 (app build 15, server 1.10.0): weekend case and fair time

- «پرونده‌ی آخر هفته»: a much harder case every Thursday 21:00 until Saturday night, free for everyone.
  Eight suspects, 16 clues in three chapters (Thursday night, Friday 10:00, Friday 21:00), a twist in the last
  chapter, and the player must also pick the motive. Reward 300/200/120 coins and 150/100/60 XP. First case:
  «شب برفی ویلای صدری» (8 Oct). It does not affect the nightly streak.
- Fair solving time: only the time the case screen is open counts. It pauses when the player leaves the case,
  switches app or locks the phone; the server caps every report so the time can't be faked upward. Old app
  versions keep the old clock.

## 1.9.1 (app build 14, server 1.9.1): first painted portraits

- Suspects can have a painted portrait (assets/portraits, WebP ~25 KB each) shown with slow breathing motion;
  nervous suspects sway, the caught culprit darkens. Others are still drawn in code.
- First 4 portraits: c007 (customs inspector, crane operator) and c008 (cleaner, night nurse; the nurse is now
  «فرشته عزیزی»).

## 1.9.0 (app build 13, server 1.9.0): bottom tabs and harder cases

- Bottom navigation with five tabs: خانه, روزانه (quick riddles + missions), برترها, فروشگاه, پروفایل. The home page
  now shows only tonight's case, the next-case timer, short riddle/mission summaries, the streak and the archive.
- The reminder sentence in the profile now says clearly what happens at 21:00 and 22:30.
- Cases c008-c012 (6-10 Oct) rewritten to be harder: no card that gives the answer away on its own, a red herring in
  each, and the proof only makes sense when two cards are read together.

## 1.8.0 (app build 12, server 1.8.0): achievements

- 33 achievements in 7 groups (cases, skill, streaks, quick riddles, missions, account, rank), each with coins
  and XP: first 3-star case, cases without hints, solved under 5 and 2 minutes, solved in the first half hour,
  3/7/30/100-night streaks, 10/50 riddles, error-free riddle days, 7 days of missions in a row, and more.
- Computed on the server from lifetime counters; ones already deserved (streaks, secured account, invites) are
  granted on the next visit. A banner shows each one as it is earned.
- Achievements screen with progress bars, reachable from the home page and the profile.

## 1.7.0 (app build 11, server 1.7.0): detective rank

- XP for everything: solved cases (25/40/60 by stars, +15 on its own day, 5 for a lost case), quick riddles
  (10 right, 2 wrong) and the mission chest (40). Nine ranks from «کارآگاه تازه‌کار» to «افسانه» (15,000 XP).
- Rank bar on the home page, the full ladder in the profile, rank titles next to names on every leaderboard,
  and a banner on rank-up. Existing players start with XP for the stars they already have.

## 1.6.0 (app build 10, server 1.6.0): daily missions

- Three daily missions for everyone (one about quick riddles, one about cases, one extra), picked from a pool of
  12. Progress comes from real actions on the server: answering riddles, solving cases (with 3 stars, without
  hints), interrogating every suspect, buying a hint, opening archive cases or locked riddles.
- When all three are done, a chest gives 80 coins; every 7th day in a row adds 150 more.
- A banner slides in on any screen when a mission is finished.

## 1.5.0 (app build 9, server 1.5.0): quick riddles

- «معمای سریع»: five one-minute mini mysteries every day, the same set for everyone (60 original riddles,
  shuffled per 12-day cycle). The first three are free, the others open for 20 coins; a right answer pays 10.
  Answers are checked on the server and the explanation is shown after answering.
- A card on the home page shows today's riddles at a glance.

## 1.4.0 (app build 8, server 1.4.0): ready for Myket

- Real payments through Myket; every purchase is checked by the server with Myket before coins are added, and a
  purchase paid while offline is credited later. Prices come from Myket (fallback labels in remote config).
- VIP is a 30-day pass. Ad-removal and rewarded ads are hidden until a real ad network is added.
- Privacy policy, terms and account deletion (in the app and at /privacy, /terms, /delete-account).
- Release builds can be signed with a permanent key (GitHub secrets) and carry the Myket RSA key.

## 1.3.0 (app build 7, server 1.3.0): fairness and sound

- Suspects and evidence are shuffled per case (same order for everyone); the culprit is no longer usually first.
- Every card that breaks the culprit's story is accepted as proof (c001, c047, c049 fixed). The right suspect with
  the wrong proof now costs a star instead of a try (twice).
- Contradictions fixed in c006, c020, c027, c040, c049 and c050.
- All women are drawn with hijab; real religious and state places renamed to fictional or generic ones.
- Sound: even loudness on phone speakers, no hiss or sub-bass drone, no clicks; new gentle wrong/lose/heartbeat
  sounds; buttons make a soft tap; the verdict lowers the background; plays alongside your music.

## 1.2.2 (app build 6)

- **Plays without internet**: the app always opens. Opened cases, the case list, profile and notes are kept on the
  phone; a calm banner shows when offline and it reconnects by itself. Things that need the server (accusing, hints,
  shop, leaderboard, account) say so instead of failing.
- **Only friendly messages**: no technical error text in the app any more.
- **Buttons no longer hide under the phone's navigation bar** (the «متهم کن» bar, sheets, dialogs); the case intro
  scrolls on small phones and with big system fonts.
- Suspect marks and pinned evidence are saved per case.
- CI renders 39 real screens to the `screens-out` branch for design review.

## 1.2.1 (app build 5, server 1.2.0)

**App icon**
- New icon: a fingerprint on paper, with a magnifier that shows the night sky and a clock at 9. Adaptive icon for
  Android 8+ (fits round and rounded-square masks), a themed (monochrome) version for Android 13, a white
  notification icon for the reminders, the logo on the start screen, and a 512×512 store icon.

## 1.2.0 (app build 3, server 1.2.0)

**Coming back every night**
- **Share card** after a case: tries, stars, time, hints and streak as emoji, with the app link. It never shows the
  culprit or the evidence.
- **What others thought**: after finishing a case, bars show who players accused first, plus solved % and first-try %.
- **Streak insurance**: 150 coins, hold up to 2. If a nightly case is missed, one is spent and the streak survives.
- **Streak badges** at 7, 30 and 100 nights in a row (account screen, and a banner when one is earned).
- **7-day login calendar**: 20, 30, 40, 50, 60, 80 coins, and a sealed envelope (100–250) on day 7. Missing a day starts
  again from day 1.
- **Reminders** on the phone (no Firebase): 21:00 "tonight's case is open", 22:30 "your streak is in danger" when the
  case isn't solved yet. A switch in the account screen turns them off.

**Server**
- New: `POST /v1/wallet/streak-freeze`, `GET /v1/cases/{id}/stats` (only after finishing). Migration 0002 adds three
  columns. Config has `share_url` and the new numbers.
- `app/tools/patch_android.py` prepares the manifest and Gradle for the reminders; `build_release.sh` runs it.

## 1.1.0 (app build 2, server 1.1.0)

**Cases**
- 44 new cases: **50 in total**, one every night until 17 Nov 2026. 34 are difficulty 4, five are difficulty 5.
- New cases have five suspects, 8–9 pieces of evidence, decoys and a real chain of reasoning (logs, clocks, time zones,
  forged stamps, calendars, arithmetic, logic puzzles).
- The server now refuses a case file with an unknown scene, difficulty outside 1–5, fewer than 5 pieces of evidence or
  fewer than 2 questions per suspect.

**Look and animation**
- 14 new animated scenes (harbor, hospital, library, theater, hotel, kitchen, snow lodge, desert, subway, lab, wedding,
  school, airport, clock tower); fog, floating dust and film flicker on every scene.
- New screen transitions, count-up coins and rewards, confetti on a solved case, pins on evidence, a pulsing "new" tag,
  a collection progress bar, torchlight on the start screen, difficulty shown out of 5.

**Sound**
- A mystery sound bed for every theme, a sting when a case opens, interface sounds, a mute button. All synthesised.

**Checks**
- `server/tools/smoke_test.py` checks that a running server answers every call the app makes.
- Server tests play all 50 cases through the API; app tests check every case parses, every scene paints and every
  sound exists.
- `/health` now also reports the server version.

## 1.0.1
- Server version bump to trigger a Liara deploy.

## 1.0.0
- First release: daily cases, interrogation, accusation with proof, coins, archive, leaderboards, shop, inbox.
