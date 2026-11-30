const E = require('./engine.js');
// node generate.js [perLevel=30] > ../../app/content/kikoja/puzzles.json   (three levels; each puzzle carries `level`)
const PER = +process.argv[2] || 30;
// three women and five men, each with the portrait the page ships (tools/kikoja_page/build.py) and roles that fit his or her age
const ROLES_OF = {
  mina: ['خواهرزاده', 'همسایه', 'عکاس', 'مهمان'], nasrin: ['نوه', 'خواهرزاده', 'همسایه', 'مهمان'], taraneh: ['خواهرزاده', 'نوه', 'عکاس', 'مهمان'],
  kaveh: ['پسرعمو', 'همسایه', 'دوستِ خانواده', 'مهمان'], bahram: ['نوه', 'پسرعمو', 'خواهرزاده', 'مهمان'],
  mansour: ['دوستِ قدیمی', 'همسایه', 'پسرعمو', 'مهمان'], farhad: ['همسایه', 'پسرعمو', 'دوستِ خانواده', 'مهمان'],
  reza: ['دوستِ قدیمی', 'همسایه', 'عکاس', 'مهمان'] };
const PEOPLE = Object.keys(ROLES_OF);
const EXTRA = ['مهمان', 'آشنای خانواده', 'مهمانِ شب', 'دوستِ دوستان', 'همکارِ قدیمی'];
function assignRoles(r, ids) { const used = new Set(); return ids.map(id => { const free = shuffle(r, ROLES_OF[id].filter(x => x !== 'مهمان')).concat(shuffle(r, EXTRA)).filter(x => !used.has(x)); const role = free[0] || 'مهمان'; used.add(role); return role; }); }
// level -> house, suspects, hours, engine difficulty, id prefix, numeric difficulty (1..3)
const LEVELS = {
  easy:   { house: 'qolhak', n: 4, T: 4, diff: 'easy',   prefix: 'e', d: 1 },
  medium: { house: 'qolhak', n: 5, T: 5, diff: 'medium', prefix: 'm', d: 2 },
  hard:   { house: 'kashan', n: 6, T: 5, diff: 'hard',   prefix: 'h', d: 3 },
};
// the thing that went missing and the evening it went missing in; two lists per house (easy and medium never share a scenario)
const SCEN = {
  qolhak: [
    ['ساعتِ جیبی', 'ساعتِ جیبیِ پدربزرگ', 'شامِ تولدِ پدربزرگ در خانهٔ باغِ قلهک'],
    ['انگشتر', 'انگشترِ عقیقِ مادربزرگ', 'مهمانیِ کوچکِ عصرانه در خانهٔ باغِ قلهک'],
    ['نامه', 'نامهٔ وصیت', 'دورهمیِ خانوادگی در خانهٔ باغِ قلهک'],
    ['کلید', 'کلیدِ گاوصندوق', 'شبِ نشینیِ پاییزی در خانهٔ باغِ قلهک'],
    ['آلبومِ تمبر', 'آلبومِ تمبرِ قدیمی', 'مهمانیِ شامِ دوستانه در خانهٔ باغِ قلهک'],
    ['گردنبند', 'گردنبندِ فیروزه', 'شبِ یلدا در خانهٔ باغِ قلهک'],
    ['خودنویس', 'خودنویسِ طلاییِ سردبیر', 'جشنِ انتشارِ کتاب در خانهٔ باغِ قلهک'],
    ['دفتر', 'دفترچهٔ حسابِ قدیمی', 'جلسهٔ خانوادگیِ آخرِ هفته در خانهٔ باغِ قلهک'],
    ['مدال', 'مدالِ افتخارِ جدّ', 'شبِ بزرگداشتِ جدّ در خانهٔ باغِ قلهک'],
    ['جعبهٔ موسیقی', 'جعبهٔ موسیقیِ عتیقه', 'مهمانیِ تولدِ کودکان در خانهٔ باغِ قلهک'],
    ['سند', 'سندِ زمینِ باغ', 'گردهماییِ وارثان در خانهٔ باغِ قلهک'],
    ['دوربین', 'دوربینِ قدیمیِ عکاس', 'نمایشِ عکس در خانهٔ باغِ قلهک'],
    ['سکه', 'سکهٔ طلایِ کمیاب', 'شبِ بازدیدِ کلکسیونرها در خانهٔ باغِ قلهک'],
    ['قاب', 'قابِ نقرهٔ عکسِ خانوادگی', 'مهمانیِ سالگردِ ازدواج در خانهٔ باغِ قلهک'],
    ['پاکت', 'پاکتِ پولِ اجاره', 'شبِ تسویه‌حساب در خانهٔ باغِ قلهک'],
    ['النگو', 'النگوی عروس', 'شبِ حنابندان در خانهٔ باغِ قلهک'],
    ['قلمدان', 'قلمدانِ نقاشی‌شده', 'شبِ شعر در خانهٔ باغِ قلهک'],
    ['ساعتِ مچی', 'ساعتِ مچیِ جدّ', 'شامِ بازنشستگیِ عمو در خانهٔ باغِ قلهک'],
    ['گوشواره', 'گوشوارهٔ مروارید', 'جشنِ فارغ‌التحصیلی در خانهٔ باغِ قلهک'],
    ['کتابچه', 'کتابچهٔ یادداشتِ مادربزرگ', 'شبِ یادبودِ مادربزرگ در خانهٔ باغِ قلهک'],
    // puzzles 11-17: easy (7 rows), then medium (7 rows); each row fits the room its seed picks as the target
    ['تسبیح', 'تسبیحِ شاه‌مقصودِ پدربزرگ', 'شبِ عیددیدنیِ فامیل در خانهٔ باغِ قلهک'],
    ['قالیچه', 'قالیچهٔ ابریشمیِ کوچک', 'شبِ خواستگاری در خانهٔ باغِ قلهک'],
    ['دسته‌چک', 'دسته‌چکِ پدربزرگ', 'شامِ آشتی‌کنانِ فامیل در خانهٔ باغِ قلهک'],
    ['عینک', 'عینکِ دورطلاییِ پدربزرگ', 'شبِ تماشای عکس‌های قدیمی در خانهٔ باغِ قلهک'],
    ['نقشه', 'نقشهٔ قدیمیِ باغ', 'شبِ مشورت برای فروشِ باغ در خانهٔ باغِ قلهک'],
    ['قندان', 'قندانِ نقرهٔ مادربزرگ', 'شبِ آش‌رشتهٔ نذری در خانهٔ باغِ قلهک'],
    ['دفترِ آشپزی', 'دفترِ آشپزیِ مادربزرگ', 'شبِ تدارکِ عروسی در خانهٔ باغِ قلهک'],
    ['شمعدان', 'شمعدانِ نقرهٔ سفرهٔ عقد', 'شبِ پاتختی در خانهٔ باغِ قلهک'],
    ['تابلو', 'تابلوی خطِ نستعلیق', 'شبِ چهارشنبه‌سوری در خانهٔ باغِ قلهک'],
    ['سماور', 'سماورِ کوچکِ برنجی', 'شبِ سمنوپزان در خانهٔ باغِ قلهک'],
    ['استکان', 'استکانِ لب‌طلاییِ قاجاری', 'شبِ افطاریِ خانوادگی در خانهٔ باغِ قلهک'],
    ['هاون', 'هاونِ برنجیِ قدیمی', 'شبِ ترشی انداختن در خانهٔ باغِ قلهک'],
    ['قوری', 'قوریِ چینیِ گل‌سرخی', 'شبِ برگشتنِ مسافر از سفر در خانهٔ باغِ قلهک'],
    ['قباله', 'قبالهٔ ازدواجِ مادربزرگ', 'شبِ مرورِ خاطراتِ قدیمی در خانهٔ باغِ قلهک'],
    // puzzles 18-30: pairs of easy, medium (e018, m018, e019, ...)
    ['ملاقه', 'ملاقهٔ نقرهٔ مادربزرگ', 'شبِ حلیم‌پزان در خانهٔ باغِ قلهک'],
    ['دیوان', 'دیوانِ خطیِ حافظ', 'شبِ فال گرفتنِ فامیل در خانهٔ باغِ قلهک'],
    ['ذره‌بین', 'ذره‌بینِ دسته‌برنجیِ پدربزرگ', 'شبِ وارسیِ تمبرهای قدیمی در خانهٔ باغِ قلهک'],
    ['زعفران‌دان', 'زعفران‌دانِ نقرهٔ مادربزرگ', 'شبِ شله‌زردِ نذری در خانهٔ باغِ قلهک'],
    ['کفگیر', 'کفگیرِ مسیِ جهیزیه', 'شبِ آشِ پشتِ پا در خانهٔ باغِ قلهک'],
    ['شطرنج', 'شطرنجِ خاتمِ پدربزرگ', 'شبِ مسابقهٔ شطرنجِ فامیلی در خانهٔ باغِ قلهک'],
    ['گلاب‌پاش', 'گلاب‌پاشِ نقره', 'شبِ مولودیِ خانگی در خانهٔ باغِ قلهک'],
    ['فنجان', 'فنجانِ گل‌مرغیِ قدیمی', 'شبِ فالِ قهوه در خانهٔ باغِ قلهک'],
    ['تقویم', 'تقویمِ جیبیِ یادگاریِ جدّ', 'شبِ مرتب کردنِ کتاب‌ها در خانهٔ باغِ قلهک'],
    ['ترازو', 'ترازوی برنجیِ عطاریِ جدّ', 'شبِ مرباپزان در خانهٔ باغِ قلهک'],
    ['شکرپاش', 'شکرپاشِ بلورِ سرنقره', 'عصرانهٔ همسایه‌ها در خانهٔ باغِ قلهک'],
    ['دیگچه', 'دیگچهٔ مسیِ یادگاری', 'شبِ تدارکِ ناهارِ عید در خانهٔ باغِ قلهک'],
    ['عصا', 'عصای دسته‌نقرهٔ پدربزرگ', 'دورهمیِ دوستانِ قدیمی در خانهٔ باغِ قلهک'],
    ['قاشق', 'قاشقِ نقرهٔ دورانِ نوزادیِ پدربزرگ', 'جشنِ دندانیِ نوزادِ فامیل در خانهٔ باغِ قلهک'],
    ['نشانِ کتاب', 'نشانِ کتابِ طلاکوب', 'شبِ کتاب‌خوانیِ جمعی در خانهٔ باغِ قلهک'],
    ['رومیزی', 'رومیزیِ ترمهٔ مادربزرگ', 'شبِ چیدنِ هفت‌سین در خانهٔ باغِ قلهک'],
    ['مینیاتور', 'مینیاتورِ کوچکِ قاب‌دار', 'شبِ خداحافظی پیش از اسباب‌کشی در خانهٔ باغِ قلهک'],
    ['رادیو', 'رادیوی چوبیِ پدربزرگ', 'شبِ مرورِ نوارهای قدیمی در خانهٔ باغِ قلهک'],
    ['صفحه', 'صفحهٔ کمیابِ گرامافون', 'شبِ ترانه‌های قدیمی در خانهٔ باغِ قلهک'],
    ['دوات', 'دواتِ نقرهٔ جدّ', 'شبِ مشقِ خطِ نوه‌ها در خانهٔ باغِ قلهک'],
    ['شال', 'شالِ ابریشمیِ مادربزرگ', 'شبِ تولدِ مادربزرگ در خانهٔ باغِ قلهک'],
    ['قطب‌نما', 'قطب‌نمای برنجیِ پدربزرگ', 'شبِ برنامه‌ریزی برای سفرِ خانوادگی در خانهٔ باغِ قلهک'],
    ['آلبومِ کارت‌پستال', 'آلبومِ کارت‌پستالِ قدیمی', 'شبِ نوشتنِ کارت‌های تبریک در خانهٔ باغِ قلهک'],
    ['آجیل‌خوری', 'آجیل‌خوریِ نقره', 'مهمانیِ برگشتن از مشهد در خانهٔ باغِ قلهک'],
    ['نمکدان', 'نمکدانِ فیروزه‌نشان', 'شبِ کوفته‌پزانِ فامیل در خانهٔ باغِ قلهک'],
    ['سنجاقِ سینه', 'سنجاقِ سینهٔ یاقوت', 'جشنِ قبولیِ دانشگاه در خانهٔ باغِ قلهک'],
  ],
  kashan: [
    ['سینیِ نقره', 'سینیِ نقرهٔ قاجاری', 'شبِ پیش از حراج در خانهٔ تاریخیِ کاشان'],
    ['قلمدان', 'قلمدانِ لاکی', 'شبِ بازدیدِ کارشناسان در خانهٔ تاریخیِ کاشان'],
    ['فرمان', 'فرمانِ قدیمی', 'شبِ افتتاحِ موزه در خانهٔ تاریخیِ کاشان'],
    ['آینه', 'آینهٔ دست‌سازِ مرصع', 'مهمانیِ شامِ حراج در خانهٔ تاریخیِ کاشان'],
    ['گلدان', 'گلدانِ کاشیِ هفت‌رنگ', 'شبِ مرمت در خانهٔ تاریخیِ کاشان'],
    ['زنجیر', 'زنجیرِ طلایِ ساعت', 'شبِ ارزیابیِ میراث در خانهٔ تاریخیِ کاشان'],
    ['مُهر', 'مُهرِ دیوانیِ قدیمی', 'شبِ گردهماییِ وارثان در خانهٔ تاریخیِ کاشان'],
    ['دستنویس', 'دستنویسِ خطی', 'شبِ رونمایی در خانهٔ تاریخیِ کاشان'],
    ['خنجر', 'خنجرِ قدیمیِ قاب‌گرفته', 'شبِ بازدیدِ مجموعه‌داران در خانهٔ تاریخیِ کاشان'],
    ['بقچه', 'بقچهٔ ترمهٔ عروس', 'شبِ مراسمِ سالگرد در خانهٔ تاریخیِ کاشان'],
    // puzzles 11-17
    ['کوبه', 'کوبهٔ برنجیِ درِ قدیمی', 'شبِ جشنِ پایانِ مرمت در خانهٔ تاریخیِ کاشان'],
    ['پارچه', 'پارچهٔ زریِ دست‌باف', 'شبِ نمایشِ پارچه‌های قدیمی در خانهٔ تاریخیِ کاشان'],
    ['قندیل', 'قندیلِ مسیِ فیروزه‌کوب', 'شبِ چراغانیِ خانه در خانهٔ تاریخیِ کاشان'],
    ['تار', 'تارِ قدیمیِ استاد', 'شبِ موسیقی در خانهٔ تاریخیِ کاشان'],
    ['صندوقچه', 'صندوقچهٔ خاتم‌کاری', 'شبِ اقامتِ مهمان‌های نوروزی در خانهٔ تاریخیِ کاشان'],
    ['تُنگ', 'تُنگِ بلورِ تراش‌خورده', 'شبِ ضیافتِ بزرگ در خانهٔ تاریخیِ کاشان'],
    ['کاسه', 'کاسهٔ مسیِ قلم‌زده', 'شبِ آشپزی به سبکِ قدیم در خانهٔ تاریخیِ کاشان'],
    // puzzles 18-30
    ['لاله', 'لالهٔ بلورِ قاجاری', 'شبِ بیرون آوردنِ وسایلِ زمستانی در خانهٔ تاریخیِ کاشان'],
    ['جام', 'جامِ برنجیِ چهل‌کلید', 'شبِ آشِ نذریِ محله در خانهٔ تاریخیِ کاشان'],
    ['شاهنامه', 'شاهنامهٔ مصور', 'شبِ شاهنامه‌خوانی در خانهٔ تاریخیِ کاشان'],
    ['جعبهٔ جواهر', 'جعبهٔ جواهرِ میناکاری', 'شبِ بله‌برون در خانهٔ تاریخیِ کاشان'],
    ['فانوس', 'فانوسِ برنجیِ قدیمی', 'شبِ قصه‌گویی روی ایوان در خانهٔ تاریخیِ کاشان'],
    ['کمربند', 'کمربندِ نقرهٔ قاجاری', 'شبِ نمایشِ لباس‌های قدیمی در خانهٔ تاریخیِ کاشان'],
    ['ساعتِ رومیزی', 'ساعتِ رومیزیِ فرنگی', 'شبِ پذیرایی از گردشگرانِ خارجی در خانهٔ تاریخیِ کاشان'],
    ['بشقاب', 'بشقابِ مینای اصفهان', 'مهمانیِ اهالیِ محله در خانهٔ تاریخیِ کاشان'],
    ['اسطرلاب', 'اسطرلابِ برنجی', 'شبِ فهرست‌برداری از وسایلِ خانه در خانهٔ تاریخیِ کاشان'],
    ['قفل', 'قفلِ رمزیِ فولادی', 'شبِ تحویلِ خانه به مدیرِ تازه در خانهٔ تاریخیِ کاشان'],
    ['کاشی', 'کاشیِ نقش‌برجسته', 'شبِ نصبِ کاشی‌های مرمت‌شده در خانهٔ تاریخیِ کاشان'],
    ['کشکول', 'کشکولِ کنده‌کاری‌شده', 'شبِ نقالی در خانهٔ تاریخیِ کاشان'],
    ['پیمانه', 'پیمانهٔ مسیِ وقفی', 'شبِ سحریِ دسته‌جمعی در خانهٔ تاریخیِ کاشان'],
  ],
};
const NOT_TARGET = ['court', 'hall', 'yard', 'r1', 'r2', 'r3'];
function rng(seed) { let s = (seed >>> 0) || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
const pick = (r, a) => a[Math.floor(r() * a.length)];
function shuffle(r, a) { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
function unsatSet(list, X, P) {
  const cons = []; for (const s of list) cons.push(...s.cons);
  cons.push([X, P.k, P.target, false]); for (let q = 0; q < P.n; q++) if (q !== X) cons.push([q, P.k, P.target, true]);
  return !E.feasible(cons, P.n, P.T, P.roomIds, P.nb, P.lockSet);
}
// Which SCEN row puzzle i of a level uses. Shipped puzzles must never change, so the rows are only appended:
// qolhak 0-9 easy 1-10, 10-19 medium 1-10, 20-26 easy 11-17, 27-33 medium 11-17, 34-59 easy/medium 18-30 in turns; kashan 0-29 hard 1-30.
function scenarioIndex(level, i) {
  if (level === 'easy') return i < 10 ? i : (i < 17 ? i + 10 : 34 + 2 * (i - 17));
  if (level === 'medium') return i < 10 ? i + 10 : (i < 17 ? i + 17 : 35 + 2 * (i - 17));
  return i;
}
function build(level, i, tried) {
  const LV = LEVELS[level], seed = 1000 + tried * 37 + LV.d * 7919, r = E.rng ? E.rng(seed) : rng(seed);
  for (let w = 0; w < 12; w++) r();   // warm up: neighbouring seeds must not make the same first picks
  const house = LV.house, rooms = E.HOUSES[house].rooms.map(x => x.id);
  const T = LV.T, n = LV.n;
  const target = pick(r, rooms.filter(x => !NOT_TARGET.includes(x)));
  const k = 1 + Math.floor(r() * (T - 2));
  const ob = SCEN[house][scenarioIndex(level, i)];
  if (!ob) throw new Error(`no scenario for ${level} puzzle ${i + 1}: add rows to SCEN`);
  const ids = shuffle(r, PEOPLE).slice(0, n), roles = assignRoles(r, ids);
  const cfg = { house, n, T, k, target, diff: LV.diff };
  let g = E.generate(cfg, seed); if (!g) return null;
  // puzzles 11 on: a thief who denies ever going near the target room gives himself away. Draw the night again (same room, same
  // cast, so the scenario row still fits); puzzles 1-10 are shipped and must stay as they are.
  const bareDenial = x => { const l = x.S.find(s => s.id === x.lie); return l.kind === 'never' && l.r === target; };
  for (let again = 1; i >= 10 && bareDenial(g) && again <= 20; again++) { g = E.generate(cfg, seed + again * 100003); if (!g) return null; }
  if (i >= 10 && bareDenial(g)) return null;
  const P = E.ctx(g);
  // the engine favours low person numbers as thief: relabel the people at random so the order says nothing
  const perm = shuffle(r, [...Array(n).keys()]), mp = x => (x >= 0 ? perm[x] : x);
  const S = g.S.map(s => { const c = Object.assign({}, s); c.p = mp(s.p); if (s.y != null) c.y = mp(s.y); if (s.ys) c.ys = s.ys.map(mp); c.cons = s.cons.map(([q, ...rest]) => [mp(q), ...rest]); return c; });
  const paths = []; g.paths.forEach((pa, old) => { paths[perm[old]] = pa; }); g.paths = paths; g.thief = perm[g.thief]; g.S = S;
  const Pn = E.ctx(g); Object.assign(P, Pn);
  if (E.suspects(S, P).join() !== String(g.thief)) return null;
  for (const s of S) if (s.id !== g.lie && !E.trueOf(s, g.paths)) return null;
  const L = S.find(s => s.id === g.lie);
  if (E.trueOf(L, g.paths)) return null;
  const cons = {};
  for (const c of S) {
    if (c.id === L.id || c.p === g.thief || !E.pairUnsat(L, c, P)) continue;
    if (c.p < 0 || unsatSet([L], c.p, P)) { cons[c.id] = []; continue; }          // fact, or the rule alone clears the speaker
    const others = S.filter(s => s.p !== c.p && s.id !== L.id), wits = [];
    for (let a = 0; a < others.length; a++) {
      if (unsatSet([L, others[a]], c.p, P)) wits.push([others[a].id]);
      for (let b = a + 1; b < others.length; b++) if (unsatSet([L, others[a], others[b]], c.p, P)) wits.push([others[a].id, others[b].id]);
    }
    if (wits.length) cons[c.id] = wits;
  }
  if (!Object.keys(cons).length) return null;
  const hintTime = L.t != null && L.kind !== 'never' ? L.t : g.k;
  const c0 = S.find(s => s.p >= 0 && s.p !== g.thief && E.pairUnsat(L, s, P));
  const pair = (seed % 2) ? [g.thief, c0.p] : [c0.p, g.thief];
  return { id: LV.prefix + String(i + 1).padStart(3, '0'), level, house, diff: LV.d, n, T, k, target, locks: g.locks || [],
    title: ob[1], obj: ob[0], story: `${ob[2]}. ${ob[1]} توی ${E.HOUSES[house].rooms.find(x => x.id === target).n} بود.`,
    cast: ids.map((id, j) => [id, roles[j]]), S,
    answer: { thief: g.thief, lie: g.lie, paths: g.paths, cons, hints: { time: hintTime, pair } } };
}
const out = [];
for (const level of Object.keys(LEVELS)) {
  let made = 0, tried = 0;
  // puzzles 18 on: spread the nights. No thief (person) more than twice or two nights running, no thief role more than three times
  // among them. A rejected night only moves on to the next seed, so puzzles 1-17 are not touched.
  const spread = [];
  while (made < PER && tried < PER * 60) {
    const p = build(level, made, tried++); if (!p) continue;
    if (made >= 17) {
      const th = p.cast[p.answer.thief], last = out[out.length - 1];
      if (th[0] === last.cast[last.answer.thief][0] || spread.filter(x => x[0] === th[0]).length >= 2 || spread.filter(x => x[1] === th[1]).length >= 3) continue;
      spread.push(th);
    }
    out.push(p); made++;
  }
  process.stderr.write(`${level}: ${made}/${PER} (tried ${tried})\n`);
}
process.stdout.write(JSON.stringify(out));
