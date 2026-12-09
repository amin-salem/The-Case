# c124 «رونوشت برای شاکی» — logic plan

Batch-3 idea #42. Style S5 (پرونده‌ی اسنادی), puzzle type 8الف (the reporter is the culprit), شکل شب: سندمحور, scene `school`
(notes fix: office → school; the guild's complaints office on the ground floor of the guild's training school, «آموزشگاه فنی انجمن صنفی
تعمیرکاران خودروی کوشک‌دشت», fictional), category `crime`, difficulty 3 (idea's 5 overridden). Number 124, publish 2027-01-30 (before
the spread step). 7 cards, 2 questions per suspect.

## Culprit, motive, trick
- Culprit: **s1 حمیده نراقی**, head of the complaints office (slot s1: c123 is s2; s1 last used c116).
- Real motive: on 20 Dey the accused mechanic «قربان‌علی حیدرزاده» (not a suspect) gave her 30 m cash «as a guarantee»; she told him the
  receipt would come from the guild account and had him write it on the BACK of his undertaking, under his line about the remainder, and
  signed it. The 30 m never reached the guild account (Mehrshad Q1). She was reprimanded last year for late cash deposits (Mehrshad Q2).
  The original's back is the only written proof of the cash. Surface motive (field): «she protects the accused».
- Trick (8الف): her official report (e2) is read as one more statement. It tells a discovery she had prepared: she took the original from
  the archive at 11:40, AFTER the guild rep had left (11:32), made a two-sided copy with the bottom of the back folded away (11:48-11:52),
  stamped it «true copy» and gave it to the plaintiff (11:55) so the case could go on without the original, then shredded the original
  alone in her office (11:57-12:08) and «found» it missing at 12:10, blaming the rep who had sat alone with the folder.

## Changes from the idea (and why)
- Names (raw grep + `case_index.py --find`): دلارام (w007), فرخنده (c051, c076), گلرخ (w003), فرهی‌نیا (w007), سیاوش (4 files),
  نیکنام (c060), دادفر (c053) are taken. Renames: دل‌آرام فرخنده → **حمیده نراقی**; گلرخ فرهی‌نیا → **آناهید آذریان** (sister of
  مهرشاد آذریان, same surname); سیاوشان نیکنام → **آرتاش پیرنیا**; مهین‌تاج دادفر → **مهین‌تاج محتشم**; مهرشاد آذریان kept. Accused:
  **قربان‌علی حیدرزاده** (free). City «کوشک‌دشت» free.
- Ages: the culprit takes a female face no culprit has used and not used in the last 15 cases: f_neutral_36_round (31-41) → Hamideh
  46 → **39**. Anahid 42 → 44, Mahintaj 62 → 64 (face ranges).
- Medium and «people first»: forms/receipts that clear people: only the archive carbon book (e4). The copy-room record becomes the copy
  clerk (a person, e5); the plaintiff's copy is an object (e6). Golrokh's «independent letter» is replaced by the accused's phone call
  (e7) and Anahid's answer; Mahintaj's unregistered deposit is cleared by the object itself (old intact dusty seal, e1) and her answer,
  not by a receipt. One strong false trail: Artash (named by the report, alone with the folder, lies about where he went).
- The final delivery of the original is documented (e4, signed by her); the copying (e5) and the stamped copy (e6) only place the
  original in her hands after that; copying alone is not the proof.

## True timeline (Tuesday 6 Bahman 1405 = 26 Jan 2027)
| When | What | Source |
|---|---|---|
| Sun 20 Dey | first session; undertaking signed (front: 90 m damages); 3 one-sided copies stamped; accused gives Hamideh 30 m, writes two lines on the back (remainder by 15 Esfand; 30 m cash to Ms Naraqi), she signs; original to the archive 12:45 | e7, e1, e4 |
| Sun 4 Bahman | Anahid meets the accused in a café; private deal | e7, Anahid Q1 |
| 08:00 | janitor empties bins and shredders | e3 |
| 09:20-10:05 | Mehrshad borrows the copies folder of case 198 | e4 |
| 11:15-11:30 | Artash reads folder 214 (copies only) alone; photographs the copies; Hamideh on the phone in the corridor | e2, Artash, s1/s4 camera |
| 11:30 | Anahid arrives, sits in the waiting hall until 12:15 | Anahid, s3 camera |
| 11:32 | Artash rides off on his motorbike with a courier box (second job) | e3, Artash Q1 |
| 11:35-11:57 | Mehrshad in the stairwell on the phone with his bank; 11:58 into the meeting room | e3, Anahid Q2, s2 camera |
| 11:40 | archive: Mahintaj hands the original (one sheet) to Hamideh, carbon entry with time, Hamideh signs | e4, s5 camera |
| 11:45 | students' break bell | e5 |
| 11:48-11:52 | copy room: Hamideh puts the sheet on the glass herself, bottom of the back folded («staple mark»); one two-sided copy | e5 |
| 11:53 | stamps it «true copy» in her office | s1 print |
| 11:55 | gives the copy to Anahid in the waiting hall | Anahid statement, e6 |
| 11:57-12:08 | door closed; Mahintaj knocks 11:57, hears the shredder; Hamideh shreds the original | Mahintaj Q2, e1 |
| 12:10 | Hamideh calls Mehrshad: «the original is missing» | Mehrshad, e2 |
| 12:10-13:00 | search: folder, shredder strips (cream paper, blue ink), sealed old envelope in the archive drawer | e1 |
| 12:40 | her report | e2 |
| 14:00 | the accused phones | e7 |

## Clue chain (proof = e4, e5, e6)
1. e2 (her report) + her statement: original in the folder from 11:00; Artash alone with it 11:15-11:30; nobody touched it until 12:10;
   she says she was in her office from 11:30 to 12:10 (Q2).
2. e4: the original was in the archive since 20 Dey and left it at 11:40, signed for by her: Artash (gone 11:32, e3) never had it near.
3. e5 + e6 (+ Anahid's statement): at 11:48-11:55 the original was in her hands, copied two-sided and stamped by her.
4. After that she was alone behind a closed door with the shredder running (Mahintaj Q2; strips in e1).
5. Motive: e7 (two lines on the back, the second her 30 m cash receipt) + e6 (copy shows only the first line, then a blank band under a
   straight fold shadow) + e5 (bottom folded) + Mehrshad Q1 (no deposit) + Q2 (reprimand for late cash deposits). Her report quotes only
   the first line (e2).

## False trails
- **Artash (strong):** named by the report, alone with the folder, the shredder in that room, guild rep «on the members' side», lies
  («meeting at the guild building»). Cleared: e4 (the original came after he left, e3); his lie hides his courier job (e3 helmet and box,
  his Q1, Mahintaj is his old teacher, Artash Q2).
- Mahintaj (mild): last legal holder, unnumbered envelope, lie «nothing unnumbered». Cleared: she handed the original over with a timed
  carbon (e4); the envelope is old, sealed, dusty, from 1400 (e1), a dead master's deposit for his son (her Q1).
- Mehrshad (mild): brother of the plaintiff, late on loan payments, lie «in the meeting room». Explained by e3 and Anahid Q2.
- Anahid (mild): secret deal with the accused, lie «never spoke to him». Explained by e7 and her Q1; she never entered the office.

## Objects
Original: archive (20 Dey-11:40) → Hamideh → copy room → her office → shredder (e1 strips). Two-sided copy: Anahid's bag (e6). Three
one-sided copies: folder (e1). Envelope: archive drawer, sealed (e1). Carbon book: archive (e4). Stamp: Hamideh's desk (s1 print).

## Tool lines
- s1 Hamideh: camera 11:15-11:30 phone in the corridor (fits the report); print fresh thumb on the «true copy» stamp.
- s2 Mehrshad: camera 11:58 stairwell → meeting room, phone in hand; print fresh on the stairwell door handle and railing.
- s3 Anahid: camera 11:30-12:15 waiting hall, once held a sheet up to the window light; print hers and the office head's on her copy.
- s4 Artash: camera 11:20 photographs each copy at the reading table; print on all three one-sided copies and the complaint form.
- s5 Mahintaj: camera 11:40 writes the carbon time from the wall clock; print only her old prints on the envelope's wax seal.

## Self-review
- No single card names her: e4 alone is a routine delivery; e5 alone a routine copy; only against her report/statement do they break.
- First three cards (scene, report, janitor) do not solve it.
- Times: 11:32 < 11:40 < 11:48-11:52 < 11:55 < 11:57 < 12:10. Amounts: 90 m damages, 30 m cash guarantee, remainder by 15 Esfand.

## Fix round after blind test 1 (95 %, felt 3, no single card decides)
- e5 (copy clerk) now says the cream sheet headed «تعهدنامه، شکایت ۲۱۴» was the ORIGINAL: association form paper, pen signatures, blue
  handwriting on the back; the office's copies are on white paper.
- e4 (carbon book) now describes the original handed over at 11:40: one cream association-form sheet, back handwritten in blue pen. So the
  cream strips with blue ink in the shredder (e1) match the original's paper and ink; alone they decide nothing (all association forms are
  cream), only together with custody after 11:55. The explanation says so.
- Proof unchanged (e4, e5, e6; 3 of 7). File about 14.7k characters.
