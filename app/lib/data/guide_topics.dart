/// The in-app guide. This file is DATA: a new topic is one more [GuideTopic] in [kGuideTopics]; the welcome page lists it (inside
/// its [GuideGroup]) and the tour plays its steps. Short colloquial texts, at most two sentences, only what the app really does.
/// How to add one: docs/operations.md, «راهنمای داخل برنامه».
library;

/// The part of the screen a step lights up (widgets/guide_tour.dart holds the keys). Everything here lives on the home screen
/// («میز کار») or in the bottom bar, because the tour plays over the home screen.
enum GuideTarget { tonight, kikoja, board, coins, streak, missions, inbox, weekend, archive, profile }

/// What the server must have switched on for a text to be true.
enum GuideNeeds { nothing, kikoja, friends, kikojaFriends }

/// The few rows of the welcome page. One row = several topics, so a long guide does not look long.
enum GuideGroup { cases, kikoja, progress, me }

const kGuideGroupTitles = <GuideGroup, String>{
  GuideGroup.cases: 'حل یه پرونده، قدم به قدم',
  GuideGroup.kikoja: '«کی کجا؟» در سه دقیقه',
  GuideGroup.progress: 'مأموریت‌ها، سکه و جدول برترها',
  GuideGroup.me: 'کارت من، پیام‌ها و تنظیمات',
};

class GuideStep {
  const GuideStep(this.title, this.body, this.target);
  final String title, body;
  final GuideTarget target;
}

class GuideTopic {
  const GuideTopic(this.id, this.title, this.steps, {this.needs = GuideNeeds.nothing, this.group = GuideGroup.cases});
  final String id, title;
  final List<GuideStep> steps;
  final GuideNeeds needs;
  final GuideGroup group;
}

const kGuideTopics = <GuideTopic>[
  // ---------------------------------------------------------------- solving a case
  GuideTopic('tonight', 'پرونده‌ی هر شب', [
    GuideStep('پرونده‌ی هر شب', 'هر شب ساعت ۹ یه پرونده‌ی تازه باز می‌شه. مدارک رو بخون، از مظنون‌ها بپرس و آخر سر متهم کن.', GuideTarget.tonight),
    GuideStep('پرونده، مدارک، مظنون‌ها', 'هر پرونده سه بخش داره. حرف مظنون‌ها رو با مدارک بسنج؛ دروغ معمولاً با کنار هم گذاشتن دو مدرک لو می‌ره.', GuideTarget.tonight),
    GuideStep('علامت بزن', 'روی هر مظنون «مشکوک» یا «بی‌گناه» بزن و مدرک مهم رو سنجاق کن. علامت‌هات روی گوشی می‌مونه.', GuideTarget.tonight),
    GuideStep('متهم کن', 'مجرم رو انتخاب کن و مدرکی که دروغش رو ثابت می‌کنه. سه بار اشتباه کنی، پرونده بسته می‌شه.', GuideTarget.tonight),
    GuideStep('پلاک و کمک', 'حل درست تا ۳ پلاک می‌ده؛ هر اشتباه و کمکِ زیاد پلاک کم می‌کنه. اگه گیر کردی، «کمک» و ابزارهایی مثل ذره‌بین هست.', GuideTarget.tonight),
  ]),
  GuideTopic('weekend', 'پرونده‌ی آخر هفته', [
    GuideStep('پرونده‌ی آخر هفته', 'هر هفته یه پرونده‌ی بزرگ‌تر و دوروزه اینجاست. پنجشنبه باز می‌شه و تا جمعه شب وقت داری.', GuideTarget.weekend),
    GuideStep('روز دوم', 'روز دوم یه مظنون تازه و مدارک جدید میاد. اگه زودتر درست حلش کنی، سکه‌ی اضافه می‌گیری.', GuideTarget.weekend),
  ]),
  GuideTopic('archive', 'بایگانی', [
    GuideStep('بایگانی', 'پرونده‌های شب‌های قبل اینجا می‌مونن. هر کدوم رو خواستی با سکه باز کن؛ قیمت رو قبلش می‌بینی.', GuideTarget.archive),
    GuideStep('پیدا کن، ادامه بده', 'با فیلترها پرونده‌ی دلخواهت رو پیدا کن. پرونده‌ی نیمه‌کاره هم بالای همین صفحه منتظرته.', GuideTarget.archive),
    GuideStep('آلبوم مجرم‌ها', 'مجرم هر پرونده‌ای که حل کنی به آلبوم اضافه می‌شه. یه دسته رو کامل کنی، یه قاب همیشگی می‌گیری.', GuideTarget.archive),
  ]),

  // ---------------------------------------------------------------- «کی کجا؟»
  GuideTopic('kikoja', '«کی کجا؟» در سه دقیقه', needs: GuideNeeds.kikoja, group: GuideGroup.kikoja, [
    GuideStep('«کی کجا؟» هر صبح', 'هر روز ساعت ۹ صبح سه معمای کوتاه؛ آسان رایگانه. یه چیزی گم شده و فقط دزد دروغ می‌گه.', GuideTarget.kikoja),
    GuideStep('دروغ رو پیدا کن', 'یه ساعت رو بزن و ببین هر مظنون کجا بوده. دو حرفی که با هم جور نیستن رو سنجاق کن؛ یکیشون دروغه.', GuideTarget.kikoja),
    GuideStep('ثابتش کن', 'بگو دزد کیه، کدوم حرفش دروغه و کدوم حرف ردش می‌کنه. گاهی یه شاهد هم لازمه که گوینده‌ی اون حرف رو تبرئه کنه.', GuideTarget.kikoja),
    GuideStep('چی می‌گیری؟', 'پلاک، تا ۱۵ تجربه در روز، زنجیره‌ی روزها و جایی توی برترها. آسانِ امروز با سه پلاک، ۵ سکه هم داره.', GuideTarget.kikoja),
  ]),

  // ---------------------------------------------------------------- missions, coins, the boards
  GuideTopic('missions', 'مأموریت‌ها و زنجیره', group: GuideGroup.progress, [
    GuideStep('مأموریت‌های امروز', 'هر روز سه مأموریت کوچیک داری. هر سه رو انجام بدی، صندوقچه‌ی سکه‌ی امروز باز می‌شه.', GuideTarget.missions),
    GuideStep('جایزه‌ی ورود روزانه', 'هر روز که بیای، جایزه‌ی ورودت بزرگ‌تر می‌شه و روز هفتم یه پاکت مهروموم‌شده داره. یه روز نیای، از اول شروع می‌شه.', GuideTarget.missions),
    GuideStep('زنجیره‌ی شب‌ها', 'شعله یعنی چند شب پشت سر هم پرونده رو حل کردی. بزنش تا زنجیره‌ات و جایزه‌ی بعدیش رو ببینی.', GuideTarget.streak),
    GuideStep('بیمه‌ی زنجیره', 'با بیمه، یه شب جا موندن زنجیره رو نمی‌شکنه. بیمه رو با سکه از همون شعله می‌گیری.', GuideTarget.streak),
  ]),
  GuideTopic('coins', 'سکه و فروشگاه', group: GuideGroup.progress, [
    GuideStep('سکه‌هات', 'با حل پرونده، مأموریت‌ها و جایزه‌ها سکه جمع می‌کنی. بزنش تا فروشگاه باز بشه.', GuideTarget.coins),
    GuideStep('سکه به چه کار میاد؟', 'پرونده‌های بایگانی، ابزار کارآگاهی، آواتار و قاب، و بیمه‌ی زنجیره. هر خرید رو قبلش ازت می‌پرسیم.', GuideTarget.coins),
    GuideStep('پرونده‌ی هر شب رایگانه', 'پرونده‌ی هر شب همیشه رایگان باز می‌شه. سکه‌ی بیشتر خواستی، بسته‌ها توی فروشگاهه.', GuideTarget.coins),
  ]),
  GuideTopic('board', 'امتیاز، درجه و برترها', group: GuideGroup.progress, [
    GuideStep('امتیاز و درجه', 'با هر پرونده امتیاز می‌گیری و درجه‌ات بالا می‌ره. پله‌های درجه توی «کارت من» پیداست.', GuideTarget.profile),
    GuideStep('برترها', 'جدول پرونده‌ی امروز، این هفته و همیشه اینجاست. پلاک بیشتر بالاتره؛ اگه برابر بود، زمان کمتر.', GuideTarget.board),
    GuideStep('لیگ و جایزه‌ی هفته', 'هر کارآگاه توی یکی از هشت لیگه. هر هفته سه کارآگاه اول هر لیگ سکه جایزه می‌گیرن.', GuideTarget.board),
  ]),
  GuideTopic('friends', 'رقابت با دوستان', needs: GuideNeeds.friends, group: GuideGroup.progress, [
    GuideStep('دوستت رو اضافه کن', 'توی «برترها» دکمه‌ی افزودن دوست رو بزن و کد کارآگاهی دوستت رو بفرست. وقتی قبول کنه، دوست می‌شین.', GuideTarget.board),
    GuideStep('نتیجه‌ی دوستات', 'توی «برترها» دکمه‌ی «دوستان» رو بزن تا پلاک و زمانشون رو ببینی. تب «کی کجا؟» هم همین دکمه رو داره.', GuideTarget.board),
  ]),

  // ---------------------------------------------------------------- my card, messages, settings
  GuideTopic('profile', 'کارت من و آواتار', group: GuideGroup.me, [
    GuideStep('کارت کارآگاهی', 'اینجا کارت کارآگاهی توئه؛ بزنش تا پشتش رو ببینی. اسمت رو هم از همین‌جا عوض می‌کنی.', GuideTarget.profile),
    GuideStep('کمد کارآگاه', 'چهره و قابت رو از «کمد کارآگاه» عوض کن. بعضی‌ها با دستاورد باز می‌شن و بعضی‌ها با سکه.', GuideTarget.profile),
    GuideStep('دستاوردها', 'هر دستاورد پله‌پله باز می‌شه و هر پله جایزه‌ی خودش رو داره.', GuideTarget.profile),
    GuideStep('دعوت دوستان', 'کد دعوتت پشت کارته. دوستت با کدت همون اول سکه می‌گیره و تو هم وقتی چند روز پرونده حل کنه.', GuideTarget.profile),
  ]),
  GuideTopic('inbox', 'پیام‌ها و تنظیمات', group: GuideGroup.me, [
    GuideStep('پیام‌ها', 'عکست بالای صفحه، در پیام‌هاته. جایزه‌ها و خبرها اینجا میاد و جایزه رو با یه ضربه برمی‌داری.', GuideTarget.inbox),
    GuideStep('تنظیمات', 'چرخ‌دنده‌ی «کارت من» تنظیمات رو باز می‌کنه: یادآوری شب، فونت، صدا و امن کردن حساب.', GuideTarget.profile),
    GuideStep('راهنما همیشه هست', 'هر وقت خواستی، از «راهنما» توی تنظیمات هر بخش رو دوباره ببین.', GuideTarget.profile),
  ]),
];

/// The topics of one welcome row, in the guide's order.
List<GuideTopic> guideTopicsOf(GuideGroup g, [Iterable<GuideTopic> from = kGuideTopics]) => [for (final t in from) if (t.group == g) t];
