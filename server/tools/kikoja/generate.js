const fs = require('fs');
const path = require('path');
const E = require('./engine.js');
const FACES = require('./faces.json');
const DATA = require('../../app/content/kikoja/houses.json');
// node generate.js [perLevel=30] [--keep N]
// Rewrites ../../app/content/kikoja/puzzles.json in place (three levels; each puzzle carries `level`).
//
// «کی کجا؟: تنوع» — the rules for whoever writes puzzles next (Amin, 1-2 Dec 2026; see docs/operations.md)
// * Day n is pool[n-1] FOR EVER. A puzzle that may have been played never changes. By default EVERY puzzle already in the file is
//   kept byte for byte and only new ones are appended: `node generate.js 45` adds 31-45 to each level and touches nothing else.
//   `--keep N` regenerates everything after puzzle N of each level; use it only for days nobody has reached yet.
//   After a change update the digests in tests/test_kikoja.py.
// * puzzles.json is the pool of the current app page. puzzles_classic.json is what builds 109 and older can draw (two houses,
//   eight names); it is frozen. Puzzles 1-6 are byte for byte the same in both.
// * Places and names are data: houses.json (places, room plans, roles, object + evening rows) and faces.json (names, portraits).
//   Among puzzles 7-30 of a level: no place more than 4 times, never two nights running in one place, no name in two nights
//   running, never the same thief role two nights running and no thief role more than 4 times.
// * Scenario: every puzzle takes its own object + evening row; when a place runs out of rows, add rows (never edit one).
// * The kind of lie and the kind of statement that exposes it are balanced (score() below).
// * Faces: `faces` is stored with the puzzle, chosen from faces.json by puzzle id + person (never per view). Women's portraits must
//   have a head covering in docs/art-registry.json. The page embeds exactly the files in faces.json.
// * A new place or name is drawn by the page from its data, but the page ships inside the app: it needs an app build.
// Nights 31+ carry `pv: 3` (page version 3): the server shows them only to pages that draw every place and name (kikoja.PAGE_VERSION).
// The variety test (test_variety_inside_each_level) checks these rules.
const OUT = path.join(__dirname, '../../app/content/kikoja/puzzles.json');
const argv = process.argv.slice(2);
const PER = +(argv[0] && !argv[0].startsWith('--') ? argv[0] : 30);
const KEEP = argv.includes('--keep') ? +argv[argv.indexOf('--keep') + 1] : Infinity;
const NEW_FROM = 6;     // puzzles 1-6 of each level are the published ones; the varied format starts at puzzle 7
const BAND = {};
for (const gr of FACES.groups) for (const p of gr.people) if (FACES.names[p]) BAND[p] = gr.band;
const PEOPLE = Object.keys(BAND);
function assignRoles(r, ids, house) {
  const table = DATA.roles[E.HOUSES[house].kind], used = new Set();
  return ids.map(id => { const free = shuffle(r, table[BAND[id]]).filter(x => !used.has(x)); const role = free[0] || 'مهمان'; used.add(role); return role; });
}
// level -> suspects, hours, engine difficulty, id prefix, numeric difficulty (1..3)
const LEVELS = {
  easy:   { n: 4, T: 4, diff: 'easy',   prefix: 'e', d: 1 },
  medium: { n: 5, T: 5, diff: 'medium', prefix: 'm', d: 2 },
  hard:   { n: 6, T: 5, diff: 'hard',   prefix: 'h', d: 3 },
};
// the thing that went missing and the evening it went missing in, one list per house. A puzzle takes the first unused row of its house.
const SCEN = {
  qolhak: [
    ['بادبزن', 'بادبزنِ صدفیِ مادربزرگ', 'شبِ گرمِ تابستانی و هندوانه‌خوری در خانهٔ باغِ قلهک'],
    ['ساز', 'سنتورِ کوچکِ نوه‌ها', 'شبِ تمرینِ گروهِ موسیقیِ فامیل در خانهٔ باغِ قلهک'],
    ['دستکش', 'دستکشِ چرمیِ یادگاریِ جدّ', 'شبِ برف‌بازی و آشِ داغ در خانهٔ باغِ قلهک'],
    ['پیپ', 'پیپِ آبنوسیِ پدربزرگ', 'شبِ مرورِ نامه‌های قدیمی در خانهٔ باغِ قلهک'],
    ['کیف', 'کیفِ چرمیِ اسناد', 'شبِ جلسه با وکیلِ خانواده در خانهٔ باغِ قلهک'],
    ['تخته‌نرد', 'تخته‌نردِ منبت‌کاری', 'شبِ مسابقهٔ تخته‌نرد در خانهٔ باغِ قلهک'],
    ['بلیت', 'بلیتِ برندهٔ قرعه‌کشی', 'شبِ جشنِ برنده شدنِ فامیل در خانهٔ باغِ قلهک'],
    ['دفترِ شعر', 'دفترِ شعرِ دست‌نویسِ عمه', 'شبِ رونماییِ شعرهای عمه در خانهٔ باغِ قلهک'],
    ['تمبر', 'تمبرِ کمیابِ قاب‌شده', 'شبِ دیدنِ مجموعه‌ی پدربزرگ در خانهٔ باغِ قلهک'],
    ['کلاه', 'کلاهِ نمدیِ پدربزرگ', 'شبِ نمایشِ خانگیِ نوه‌ها در خانهٔ باغِ قلهک'],
    ['لوح', 'لوحِ تقدیرِ نقره‌کوب', 'شبِ بزرگداشتِ سال‌های کارِ پدربزرگ در خانهٔ باغِ قلهک'],
    ['چراغ', 'چراغِ نفتیِ برنزی', 'شبِ خاموشی و قصه‌گویی در خانهٔ باغِ قلهک'],
    ['نقاشی', 'نقاشیِ کوچکِ آبرنگ', 'شبِ بازگشتِ دخترعمو از فرنگ در خانهٔ باغِ قلهک'],
    ['دستبند', 'دستبندِ عقیق', 'شبِ بله‌برونِ نوه‌ی بزرگ در خانهٔ باغِ قلهک'],
    ['جاسوزنی', 'جاسوزنیِ مخملِ دست‌دوز', 'شبِ دوختنِ رختِ عروسی در خانهٔ باغِ قلهک'],
    ['سبد', 'سبدِ حصیریِ پر از عکس', 'شبِ چیدنِ آلبومِ خانوادگی در خانهٔ باغِ قلهک'],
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
    ['پردهٔ قلمکار', 'پردهٔ قلمکارِ قدیمی', 'شبِ آویختنِ پرده‌های شسته‌شده در خانهٔ تاریخیِ کاشان'],
    ['منقل', 'منقلِ برنجیِ کنده‌کاری', 'شبِ چله‌نشینی در خانهٔ تاریخیِ کاشان'],
    ['مجمع', 'مجمعِ مسیِ بزرگ', 'شبِ پختِ نانِ محلی در خانهٔ تاریخیِ کاشان'],
    ['عطردان', 'عطردانِ بلورِ کهنه', 'شبِ گلاب‌گیری در خانهٔ تاریخیِ کاشان'],
    ['فرش', 'قالیچهٔ نقشِ شکارگاه', 'شبِ پهن کردنِ فرش‌های مرمت‌شده در خانهٔ تاریخیِ کاشان'],
    ['دفترِ وقف', 'دفترِ وقف‌نامه', 'شبِ خواندنِ وقف‌نامه برای وارثان در خانهٔ تاریخیِ کاشان'],
    ['نی', 'نیِ قدیمیِ استاد', 'شبِ مثنوی‌خوانی در خانهٔ تاریخیِ کاشان'],
    ['آفتابه‌لگن', 'آفتابه‌لگنِ برنجی', 'شبِ مهمانیِ رسمی به رسمِ قدیم در خانهٔ تاریخیِ کاشان'],
    ['گوی', 'گویِ فیروزه‌ایِ تزیینی', 'شبِ عکاسی برای مجله در خانهٔ تاریخیِ کاشان'],
    ['ترنج', 'ترنجِ سوزن‌دوزی', 'شبِ نمایشگاهِ صنایعِ دستی در خانهٔ تاریخیِ کاشان'],
    ['نقاره', 'نقارهٔ کوچکِ مسی', 'شبِ جشنِ نیمهٔ ماه در خانهٔ تاریخیِ کاشان'],
    ['لوحِ کاشی', 'لوحِ کاشیِ وقف', 'شبِ بازدیدِ اهالیِ دانشگاه در خانهٔ تاریخیِ کاشان'],
    ['قاب', 'قابِ آینهٔ منبت', 'شبِ آینه‌کاریِ دوباره در خانهٔ تاریخیِ کاشان'],
    ['خورجین', 'خورجینِ دست‌بافِ قدیمی', 'شبِ بازگشت از کویرگردی در خانهٔ تاریخیِ کاشان'],
    ['جعبه', 'جعبهٔ مارکتریِ مهره‌ها', 'شبِ بازی‌های قدیمی در خانهٔ تاریخیِ کاشان'],
    ['سکه‌دان', 'کیسهٔ سکه‌های قدیمی', 'شبِ شمارشِ یادگاری‌ها در خانهٔ تاریخیِ کاشان'],
    ['طومار', 'طومارِ شجره‌نامه', 'شبِ دیدارِ فامیل‌های دور در خانهٔ تاریخیِ کاشان'],
    ['بخوردان', 'بخوردانِ مشبک', 'شبِ مهمانیِ مهمان‌های خارج از شهر در خانهٔ تاریخیِ کاشان'],
    ['گلیم', 'گلیمِ نقشِ ماهی', 'شبِ رنگرزی در خانهٔ تاریخیِ کاشان'],
    ['کتیبه', 'کتیبهٔ چوبیِ کوچک', 'شبِ نصبِ سردرِ تازه در خانهٔ تاریخیِ کاشان'],
    ['شمشیر', 'شمشیرِ تشریفاتیِ قدیمی', 'شبِ تعزیه‌خوانیِ محله در خانهٔ تاریخیِ کاشان'],
    ['میناچه', 'جعبهٔ مینای کوچک', 'شبِ فروشِ خیریه در خانهٔ تاریخیِ کاشان'],
    ['ساعتِ شنی', 'ساعتِ شنیِ برنجی', 'شبِ قرعه‌کشیِ مهمانان در خانهٔ تاریخیِ کاشان'],
    ['دوربین', 'دوربینِ شکاریِ قدیمی', 'شبِ رصدِ ستاره‌ها از بام در خانهٔ تاریخیِ کاشان'],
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
    ['کوبه', 'کوبهٔ برنجیِ درِ قدیمی', 'شبِ جشنِ پایانِ مرمت در خانهٔ تاریخیِ کاشان'],
    ['پارچه', 'پارچهٔ زریِ دست‌باف', 'شبِ نمایشِ پارچه‌های قدیمی در خانهٔ تاریخیِ کاشان'],
    ['قندیل', 'قندیلِ مسیِ فیروزه‌کوب', 'شبِ چراغانیِ خانه در خانهٔ تاریخیِ کاشان'],
    ['تار', 'تارِ قدیمیِ استاد', 'شبِ موسیقی در خانهٔ تاریخیِ کاشان'],
    ['صندوقچه', 'صندوقچهٔ خاتم‌کاری', 'شبِ اقامتِ مهمان‌های نوروزی در خانهٔ تاریخیِ کاشان'],
    ['تُنگ', 'تُنگِ بلورِ تراش‌خورده', 'شبِ ضیافتِ بزرگ در خانهٔ تاریخیِ کاشان'],
    ['کاسه', 'کاسهٔ مسیِ قلم‌زده', 'شبِ آشپزی به سبکِ قدیم در خانهٔ تاریخیِ کاشان'],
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
function rng(seed) { let s = (seed >>> 0) || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
const pick = (r, a) => a[Math.floor(r() * a.length)];
function shuffle(r, a) { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
function unsatSet(list, X, P) {
  const cons = []; for (const s of list) cons.push(...s.cons);
  cons.push([X, P.k, P.target, false]); for (let q = 0; q < P.n; q++) if (q !== X) cons.push([q, P.k, P.target, true]);
  return !E.feasible(cons, P.n, P.T, P.roomIds, P.nb, P.lockSet);
}

const HOUSE_IDS = Object.keys(E.HOUSES);
const placesOf = h => E.HOUSES[h].rooms.map(x => x.id).filter(x => !(h === 'kashan' && x === 'court'));   // «حیاط و حوض» does not fit the room label
const thiefOf = p => p.cast[p.answer.thief];
const lieOf = p => p.S.find(s => s.id === p.answer.lie);
const placeOf = p => p.house + '/' + p.target;
// the kind of statement that exposes the lie (the first accepted one)
const conOf = p => { const c = p.S.find(s => s.id === Object.keys(p.answer.cons)[0]); return c ? c.kind : ''; };
const count = (list, fn, v) => list.filter(x => fn(x) === v).length;
function hash(text) { let h = 2166136261; for (const ch of text) { h ^= ch.codePointAt(0); h = Math.imul(h, 16777619); } return h >>> 0; }
function facesFor(id, ids) {
  const used = new Set();
  return ids.map(person => {
    const g = FACES.groups.find(x => x.people.includes(person));
    const free = g.pool.filter(f => !used.has(f));
    const face = free[hash(id + ':' + person) % free.length]; used.add(face); return face;
  });
}
// the evening and the object: the old houses' rows say the house inside the evening, the new ones only the evening
const rowsOf = h => DATA.scen[h] || SCEN[h].map(o => [o[0], o[1], o[2].split(' در خانه')[0]]);
// the first row of the place no puzzle has used yet (titles are unique)
function row(house, all) {
  const titles = new Set(all.map(p => p.title));
  const nights = new Set(all.map(p => p.house + '|' + (p.night || '')));
  const ob = rowsOf(house).find(o => !titles.has(o[1]) && !nights.has(house + '|' + o[2]));
  if (!ob) throw new Error(`no scenario left for ${house}: add rows`);
  return ob;
}

// one night: `plan` fixes the place, the thief and the cast; the seed draws everything else
function build(level, i, plan, tried, all) {
  const LV = LEVELS[level], seed = 1000 + tried * 37 + LV.d * 7919 + i * 613, r = rng(seed);
  for (let w = 0; w < 12; w++) r();   // warm up: neighbouring seeds must not make the same first picks
  const { house, target } = plan, T = LV.T, n = LV.n;
  const k = 1 + Math.floor(r() * (T - 2));
  const cfg = { house, n, T, k, target, diff: LV.diff };
  const g = E.generate(cfg, seed); if (!g) return null;
  // a thief who denies ever going near the target room gives himself away
  const own = g.S.find(s => s.id === g.lie);
  if (own.kind === 'never' && own.r === target) return null;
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
  if (level !== 'easy' && !Object.values(cons).every(w => w.length)) return null;   // medium and hard always need a witness
  const hintTime = L.t != null && L.kind !== 'never' ? L.t : g.k;
  const c0 = S.find(s => s.p >= 0 && s.p !== g.thief && E.pairUnsat(L, s, P));
  if (!c0) return null;
  const pair = (seed % 2) ? [g.thief, c0.p] : [c0.p, g.thief];
  // the cast: the planned thief sits where the night put its thief
  const ids = shuffle(r, plan.others); ids.splice(g.thief, 0, plan.thief);
  const roles = assignRoles(r, ids, house);
  if (plan.prevRole && (roles[g.thief] === plan.prevRole || (plan.roleUse[roles[g.thief]] || 0) >= 4)) return null;
  const ob = row(house, all), id = LV.prefix + String(i + 1).padStart(3, '0') + 'n';
  const place = E.HOUSES[house].name;
  const out = { id, level, house, diff: LV.d, n, T, k, target, locks: g.locks || [],
    title: ob[1], obj: ob[0], story: `${ob[2]} در ${place}. ${ob[1]} توی ${E.HOUSES[house].rooms.find(x => x.id === target).n} بود.`,
    place, night: ob[2], names: ids.map(p => FACES.names[p]),
    cast: ids.map((p, j) => [p, roles[j]]), S,
    answer: { thief: g.thief, lie: g.lie, paths: g.paths, cons, hints: { time: hintTime, pair } } };
  out.faces = facesFor(id, ids);
  if (i >= 30) out.pv = 3;   // nights 31+ use places and names only the page of build 117+ (page version 3) can draw
  return out;
}

// lower is better: what this night would repeat too often
function score(p, mine) {
  const prev = mine[mine.length - 1];
  return 10 * count(mine, x => lieOf(x).kind, lieOf(p).kind) + 4 * count(mine, conOf, conOf(p)) + 6 * count(mine, x => thiefOf(x)[1], thiefOf(p)[1])
    + (prev && lieOf(prev).kind === lieOf(p).kind ? 40 : 0) + (prev && thiefOf(prev)[1] === thiefOf(p)[1] ? 100 : 0);
}

function next(level, i, mine, all) {
  const LV = LEVELS[level], r = rng(31 + LV.d * 1009 + i * 97);
  for (let w = 0; w < 12; w++) r();
  const prev = mine[mine.length - 1], fresh = mine.slice(NEW_FROM);
  const sameDay = all.filter(x => x.level !== level && x.night && parseInt(x.id.slice(1), 10) === i + 1);
  const places = [];
  for (const h of HOUSE_IDS) {
    const used = count(fresh, x => x.house, h);
    if (used >= 4 || (prev && prev.house === h)) continue;
    for (const t of placesOf(h)) {
      if (count(mine, placeOf, h + '/' + t) >= 2) continue;
      places.push({ house: h, target: t, w: used * 100 + count(sameDay, x => x.house, h) * 150 + count(mine, placeOf, h + '/' + t) * 40 + count(all, x => x.house, h) * 3 + r() * 30 });
    }
  }
  places.sort((a, b) => a.w - b.w);
  const before = new Set(prev ? prev.cast.map(c => c[0]) : []);
  const usedBy = p => fresh.filter(x => x.cast.some(c => c[0] === p)).length;
  const thiefUse = p => count(fresh, x => thiefOf(x)[0], p);
  const roleUse = {}; for (const x of fresh) roleUse[thiefOf(x)[1]] = (roleUse[thiefOf(x)[1]] || 0) + 1;
  for (const place of places) {
    const found = [];
    for (let tried = 0; tried < 200 && found.length < 24; tried++) {
      const rc = rng(hash(level + i + place.house + (tried >> 3)));
      for (let w = 0; w < 12; w++) rc();
      const free = PEOPLE.filter(p => !before.has(p)).map(p => ({ p, w: usedBy(p) * 100 + rc() * 90 })).sort((a, b) => a.w - b.w).map(x => x.p);
      const cast = [], per = {};
      for (const p of free) { const b = BAND[p]; if (cast.length < LV.n && (per[b] || 0) < (LV.n > 4 ? 2 : 1)) { cast.push(p); per[b] = (per[b] || 0) + 1; } }
      const thief = cast.slice().sort((a, b) => thiefUse(a) - thiefUse(b) || hash(a + i + level) - hash(b + i + level))[0];
      const p = build(level, i, { ...place, thief, others: cast.filter(x => x !== thief), prevRole: prev ? thiefOf(prev)[1] : '', roleUse }, tried, all);
      if (p && !all.some(x => JSON.stringify(x.S) === JSON.stringify(p.S))) found.push(p);
    }
    if (found.length) return found.sort((a, b) => score(a, mine) - score(b, mine))[0];
  }
  throw new Error(`${level} puzzle ${i + 1}: no night found`);
}

const old = fs.existsSync(OUT) ? JSON.parse(fs.readFileSync(OUT, 'utf8')) : [];
const levels = Object.fromEntries(Object.keys(LEVELS).map(lv => [lv, old.filter(p => p.level === lv).slice(0, KEEP)]));
for (const level of Object.keys(LEVELS)) {
  const mine = levels[level];
  while (mine.length < PER) {
    const p = next(level, mine.length, mine, Object.values(levels).flat());
    mine.push(p);
    process.stderr.write(`${p.id} ${p.house}/${p.target} ${thiefOf(p)[0]} ${lieOf(p).kind}/${conOf(p)}\n`);
  }
}
fs.writeFileSync(OUT, JSON.stringify(Object.values(levels).flat()));
