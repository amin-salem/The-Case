/// The in-app guide. This file is DATA: a new topic is one more [GuideTopic] in [kGuideTopics]; the welcome page lists it and the
/// tour plays its steps. Short colloquial texts, at most two sentences, only what the app really does.
library;

/// The part of the screen a step lights up (widgets/guide_tour.dart holds the keys).
enum GuideTarget { tonight, kikoja, board }

/// What the server must have switched on for a text to be true.
enum GuideNeeds { nothing, kikoja, friends, kikojaFriends }

class GuideStep {
  const GuideStep(this.title, this.body, this.target);
  final String title, body;
  final GuideTarget target;
}

class GuideTopic {
  const GuideTopic(this.id, this.title, this.steps, {this.needs = GuideNeeds.nothing});
  final String id, title;
  final List<GuideStep> steps;
  final GuideNeeds needs;
}

const kGuideTopics = <GuideTopic>[
  GuideTopic('tonight', 'پرونده‌ی هر شب', [
    GuideStep('پرونده‌ی هر شب', 'هر شب ساعت ۹ یه پرونده‌ی تازه باز می‌شه. مدارک رو بخون، از مظنون‌ها بپرس و آخر سر متهم کن.', GuideTarget.tonight),
  ]),
  GuideTopic('kikoja', '«کی کجا؟» در سه دقیقه', needs: GuideNeeds.kikoja, [
    GuideStep('«کی کجا؟» هر صبح', 'هر روز ساعت ۹ صبح سه معمای کوتاه؛ آسان رایگانه. یه چیزی گم شده و فقط دزد دروغ می‌گه.', GuideTarget.kikoja),
    GuideStep('دروغ رو پیدا کن', 'یه ساعت رو بزن و ببین هر مظنون کجا بوده. دو حرفی که با هم جور نیستن رو سنجاق کن؛ یکیشون دروغه.', GuideTarget.kikoja),
    GuideStep('ثابتش کن', 'بگو دزد کیه، کدوم حرفش دروغه و کدوم حرف ردش می‌کنه. گاهی یه شاهد هم لازمه که گوینده‌ی اون حرف رو تبرئه کنه.', GuideTarget.kikoja),
    GuideStep('چی می‌گیری؟', 'پلاک، تا ۱۵ تجربه در روز، زنجیره‌ی روزها و جایی توی برترها. آسانِ امروز با سه پلاک، ۵ سکه هم داره.', GuideTarget.kikoja),
  ]),
  GuideTopic('friends', 'رقابت با دوستان', needs: GuideNeeds.friends, [
    GuideStep('دوستت رو اضافه کن', 'توی «برترها» دکمه‌ی افزودن دوست رو بزن و کد کارآگاهی دوستت رو بفرست. وقتی قبول کنه، دوست می‌شین.', GuideTarget.board),
    GuideStep('نتیجه‌ی دوستات', 'توی «برترها» دکمه‌ی «دوستان» رو بزن تا پلاک و زمانشون رو ببینی. تب «کی کجا؟» هم همین دکمه رو داره.', GuideTarget.board),
  ]),
];
