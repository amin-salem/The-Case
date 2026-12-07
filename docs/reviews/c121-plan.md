# c121 «هفت ثانیه» — logic plan

Batch-3 idea #39 «کوپه‌ای بدون مکث». Style S2 (impossible crime / locked box), puzzle type 13 (غیبتِ سرنخ), شکل شب: غیبت‌محور,
scene `train`, category `science`, difficulty 3 (medium; the idea's 5 is overridden by the brief).
Culprit: s3 آذرمین زرین‌کلک (head of the crystal project). Real motive: the demo crystal cracked in the annealing oven during a power cut
(night of 21 Dey); a cracked crystal does not ring, the investor's second payment depends on a seven-second ring in front of the board,
and she personally owes the investor 300 m. A "theft on the train" hides the failure. Surface motive (field): «she hid it herself for fear
the research would be stolen».

## Changes from the idea (and why)
- Names (checked with `case_index.py --find` AND a raw grep of server/app/content, because the index missed some, e.g. «هومن» in c020,
  «فرهود» as a suspect name in c075/c089, «آل‌داوود» in c099): مهرجو, دادمهر, نیک‌آیین, کیخسرو, «رامین‌فر» (not a real first name),
  and my first picks هومن, فرهود, ملکان, نوبخت are used elsewhere. Renames: آذرمین مهرجو → **آذرمین زرین‌کلک**; رامین‌فر دادمهر → **آریو ایرانپور**;
  فرهود نیک‌آیین → **ولی‌الله روشن‌پور** (same surname as his sister شهرناز روشن‌پور, so the sibling tie needs no explanation);
  کیخسرو بهرام‌پور → **عطاالله بهرام‌پور**. Free in the raw grep: آذرمین, زرین‌کلک, آریو, ایرانپور, شهرناز, روشن‌پور, ولی‌الله, بهرام‌پور.
  Only «عطاالله» appears once elsewhere, as a passing non-suspect name in c067 (no free natural first name for a 57-year-old was left).
- Azarmin's age 42 → 46 so that a female face never used by any culprit and not used in the last 15 cases fits (f_neutral_49_reserve32, range 44-54).
- Papers cut to people and objects (batch-3 note): the shipping order becomes an engraved plate inside the lid (object); the hand-over sheet
  becomes the baggage-car attendant's words (person); the sealed spare-key envelope is dropped (the spare lid key is useless without the
  three-pin key, and its print line shows it unused); the rival's reply letter becomes the interview invitation in Ario's bag (the only
  "form" clearing a person besides the gate log). Forms/receipts that clear people: e4 (gate log, the one machine card) and e7. Machine cards: e4 only.
- The «short ritual» is a human habit: every time the crystal goes into or out of the stand Azarmin taps it with her ring and the investor
  counts the ring (about seven seconds; a cracked crystal only goes «تق»). His pocket notebook logs every count. On the platform there was
  no ring and no «تق» (attendant, Ario, Shahrnaz), and no count.
- The weight is not decisive: Azarmin herself says the crystal was NOT in the box at the gate (she claims she carried it in her handbag and
  loaded it on the platform), so 3.2 kg fits her story. It matters only after the platform loading is shown impossible.
- Sample: a grown quartz crystal (heart of a precise frequency standard), harmless. Institute «پژوهشکده‌ی بلور سپیدار», city «ارغوان‌آباد»,
  rival «آزمایشگاه نگین‌کاو», all fictional.

## The box (e2)
Aluminium case س-۳ (lid lock: Azarmin's key on her neck, Valiollah's spare on his key ring). Inside, the stand is bolted to the floor; the crystal
sits in a clamp under a cover held by three flat three-hole screws that only the three-pin key turns (not by hand, not with other tools).
Weights: ready case with stand, cover and foam, no crystal: 3.2 kg; crystal 1.4 kg (full 4.6). Nothing else belongs in the box.
Only one three-pin key exists (Valiollah made it, his statement); even a hypothetical copy does not help the culprit's story (no ring, see below).

## True timeline (Tue 29 Dey 1405 = 19 Jan 2027; checked: 1 Farvardin 1405 = 21 Mar 2026)

| When | What | Card / answer |
|---|---|---|
| 12 Mehr … 19 Dey | every in/out of the stand: tap + ~7 s ring, counted by Atollah; last real ring 19 Dey (out of the stand into the annealing oven) | e5, Ario A2 |
| night 21 Dey | power cut, annealing oven off 40 min; the crystal cracks | e5, Ario A2, Azarmin A2 |
| 23 Dey | Azarmin alone takes it out of the oven, says «سالمه», puts it in her office safe; phones Atollah «it is fine»; nobody sees it again | e5, Ario A2, Azarmin A2 |
| Tue 13:25-13:55 | Ario's phone interview with Negin-Kav (glaze QC job) in the stairwell; Shahrnaz guards the stairwell door | e7, Ario A1, Shahrnaz A1 |
| 13:30-13:55 | Azarmin ALONE in the workshop: closes the empty stand cover with the three-pin key, locks the lid | (deduced) e2, e4, e7 |
| 14:00 | at the workshop door Azarmin gives the key to Ario; he puts it in the tool bag and zips it (box already locked) | Ario statement, Shahrnaz A1, Ario print |
| 14:10 | gate scale: case س-۳ locked, 3.2 kg, carried out by Azarmin by taxi | e4 |
| 14:20-14:25 | Shahrnaz tapes and signs the bag; 14:25 gate: tool bag 4.8 kg + 2 suitcases, Shahrnaz, institute van | e4, Shahrnaz statement |
| 14:40-15:00 | Shahrnaz stops at the gold-sellers' row to pay the instalment on her pawned bangle (money from Valiollah); bag stays in the locked van | Shahrnaz camera, Valiollah A2 |
| 15:10 | baggage car office: tool bag (tape signed; list incl. the three-pin key) + 2 suitcases; no box («with Dr Malakan») | e3 |
| 19:20 | baggage car sealed (not opened until 06:35 in Tehran) | e3 |
| 19:35 | Azarmin out of the taxi, box in her arms, small leather handbag | Azarmin camera |
| 19:50 | at the door of coach 4, quiet platform, before the whistle: Azarmin opens the lid with her back to the others, takes a navy velvet cloth from her bag, bends in for under a minute, closes and locks: «تمومه». No ring, no tap. Atollah ten steps away, back turned, on the phone | e6, Atollah camera, Shahrnaz A2, Ario A2, Atollah A2 |
| 20:00 | departure; compartment 9: Azarmin, Ario, Shahrnaz, Valiollah; Atollah alone in compartment 2 | statements |
| 22:00-02:00 | Ario's watch beside the box | Ario statement, Ario camera |
| 00:50-01:30 | Atollah in the restaurant car shouting on the phone with his brother (father's orchard) | Valiollah A1, Atollah A1 |
| 00:55-01:40 | Valiollah to the restaurant car: sells a small aluminium case made from institute sheet; sees Atollah | Ario statement, Valiollah A1, Atollah A1 |
| 02:00-06:00 | Shahrnaz's watch; she never touches the box | Shahrnaz statement, Shahrnaz print |
| Wed 06:30-06:38 | arrival; baggage car unsealed 06:35; bag handed back with tape intact 06:38 | e3 |
| 06:45-06:47 | Azarmin opens the lid; Valiollah tests the screws by nail (tight), opens the cover with the three-pin key: clamp and foam empty; folded velvet beside the stand; search of compartment, luggage, bags, pockets with consent: no crystal; windows fixed | e1, Valiollah camera |

## Clue chain (proof = e2, e3, e6; 3 of 7)
1. e2: the cover opens and closes only with the three-pin key; e1: at 06:45 it was tight and needed that key.
2. e4 + e3: that key left the institute in the taped bag at 14:25, was in the sealed baggage car from 15:10/19:20 to 06:38. At 19:50 nobody had it.
   So the platform loading Azarmin describes («با دست بازشون کردم، با دست سفت کردم») is impossible (contradicts her statement and A1).
3. The absence: e5 shows the tap-and-count every time the crystal moved; e6 (quiet platform, attendant two steps away) heard neither ring nor
   «تق»; Ario and Shahrnaz heard nothing; Atollah did not count. Her «صاف و بلند زنگ زد» is false (even with a hypothetical key copy).
4. e4 + e2: the box left the gate at 3.2 kg = the ready case without the crystal (the only missing item is the 1.4 kg crystal). With 2-3 the
   crystal never entered the box: the box boarded empty. The cover was last closed before 14:00 in the workshop, where Azarmin was alone
   (e7, Ario A1, Shahrnaz A1); from 14:10 to boarding the box was only with her (e4, her own words).
5. Motive: e5 (crack → «تق»; 23 Dey «سالمه») + Ario A2 (nobody saw it after 23 Dey; her office safe) + Atollah A3 (300 m personal loan; second payment needs a 7 s ring).

## False trails and what clears them
- Ario (main): applied to the rival, alone awake with the box 22-02, lies twice (was at the packing; no contact with Negin-Kav).
  Cleared/explained: e7 + his A1 + Shahrnaz A1 (glaze QC job, unrelated; interview 13:30). He had no lid key and no three-pin key; the box was empty anyway.
- Valiollah: maker, spare lid key, left the compartment 00:55-01:40, lies «slept all night». Explained: his A1 + Atollah A1 (sold a private case made
  from institute sheet). The spare key opens only the lid (e2); print shows it untouched.
- Shahrnaz: debt, had the three-pin key alone 14:20-15:10, lies «straight to the station». Explained: Valiollah A2 + her camera (pawned bangle). She never had the box (e4, e3).
- Atollah: surface motive (contract), lies «never left my compartment». Explained: Valiollah A1 + his A1 (family quarrel over the orchard).

## Objects
Crystal: cracked 21 Dey; last seen 23 Dey going into Azarmin's office safe (Ario A2, Azarmin A2); never in the box, never on the train (e1 search, e4).
Three-pin key: Azarmin → Ario 14:00 → taped bag → Shahrnaz → baggage car → Valiollah 06:45. Lid key: Azarmin's neck (her print); spare: Valiollah's ring (his print).
Velvet: from Azarmin's handbag into the box at 19:50 (e6), found folded beside the stand (e1). Tool bag + 2 suitcases: e4, e3. Private aluminium case: sold 01:00 (Valiollah A1).
Notebook + pocket watch: Atollah (e5, his print). Interview invitation: Ario's bag (e7, found in the e1 search).

## Tool lines (all on the true timeline, none decisive, none repeats a card or answer)
- s1 Shahrnaz: camera 14:40 van at the gold-sellers' row (weakens «straight to the station»); print: no trace on the lid or lock (supports her watch).
- s2 Atollah: camera 19:50 ten steps away, back turned, on the phone (explains why he did not count); print: his watch's chronometer still shows the last count, 7 s.
- s3 Azarmin: camera 19:35 out of the taxi with the box in her arms and a small handbag (fits her statement); print: only her prints on the lid-key cord (fits her statement).
- s4 Ario: camera 00:55 did not get up, only opened the door for Valiollah (supports his watch); print: his prints on the bag zip under the signed tape (supports the 14:00 hand-over).
- s5 Valiollah: camera 06:47 tested the screws with a nail, none moved (weakens «hand-tightened» only with e2); print: spare lid key carries only old prints under pocket lint.

## Self-review (rules §9 and Amin's list)
- No single card names the culprit: e2, e3, e4, e6 each fit her story alone; only e2+e3 (+e6) break the platform loading, and e4+custody then point to her.
- Every alibi has a card or answer: Ario/Shahrnaz 13:25-13:55 (e7 + two answers), Valiollah/Atollah 01:00 (two answers), Shahrnaz 14:40 (Valiollah A2 + camera).
- Counts: weights 3.2 + 1.4 = 4.6; bag 4.8 kg; times 14:00 < 14:10 < 14:20 < 14:25 < 14:40-15:00 < 15:10 (25 min drive after the stop).
- No leftover names; first names unique (شهرناز، عطاالله، آذرمین، آریو، ولی‌الله). Compartment 9, coach 4 (compartment 7 is in other teasers).

## Notification teaser (do not edit notify.json; coordinator adds it)
- head: «هفت ثانیه، یه جعبه‌ی خالی 🚆»
- body: «قفل سالم، درپوش سفت، یه نفر تا صبح بیدار. پس بلور کجا رفت؟»

## Checks
- File: about 15.0 thousand characters (7 cards, 2-3 questions per suspect). `check_case.py c121`: only failure is the missing notify.json
  entry (coordinator adds it; teaser above). `pytest tests/test_content.py` cannot run here (httpx / pydantic_settings missing);
  `test_case_art_contract.py` run with `--noconftest`: 15 passed (culprit album unique, lookalikes, gender). Faces: culprit
  f_neutral_49_reserve32 (never a culprit, last used c105), f_mid_baker (c091), m_neutral_53_square (c104), m_neutral_38_brownotch (c100),
  m_neutral_44_nose (c088); none in the previous 15 cases; all ages inside the faces' ranges.
- Blind test not yet run (no helper agent in this writer session).

## Blind-test fixes (round 1: solved, 92 %, felt 3)
- Card order changed so the two mechanism cards are not both early. New ids: e1 scene, e2 investor's notebook (was e5), e3 interview
  invitation (was e7), e4 gate log, e5 key plate (was e2), e6 coach attendant, e7 baggage-car attendant (was e3), e8 NEW. Proof = e5, e7, e6.
  Read the clue chain, false trails and timeline above with this mapping (old e2→e5, e3→e7, e5→e2, e7→e3).
- Where the crystal is now: e8 (institute deputy, Wed 09:40) found the cracked crystal in cold annealing oven No. 2 in the workshop; tapped, it
  only goes «تق»; four people hold workshop keys (all except the investor), so the card alone names nobody. It went back into the oven on
  Tuesday 13:30-13:55, while she was alone in the workshop (she says it was in her safe until Tuesday). The explanation cites e8.
- Second three-pin key: closed plainly. The crystal never left the institute (e8, e4), and there was no ring on the platform (e6), so a copied
  key could not matter; the explanation says so.
- s2 print: the chronometer has not been touched since the 19 Dey count in the workshop (no clash with «I didn't count»).
