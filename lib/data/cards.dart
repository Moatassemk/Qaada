import '../models.dart';
import 'packs.dart';

/// كروت "ما تقولهاش": الكلمة + 3 كلمات ممنوعة.
const List<GameCard> _basicTaboo = [
  GameCard.taboo('كسكسي', ['سميد', 'كسكاس', 'لحم']),
  GameCard.taboo('بريك', ['بيضة', 'تن', 'مقلي']),
  GameCard.taboo('سيدي بوسعيد', ['أزرق', 'أبواب', 'بمبالوني']),
  GameCard.taboo('اللواج', ['كرهبة', 'تاكسي', 'يتعمّر']),
  GameCard.taboo('الشاشية', ['راس', 'أحمر', 'لباس']),

  // أكلات
  GameCard.taboo('لبلابي', ['حمّص', 'خبز', 'كمّون']),
  GameCard.taboo('مقروض', ['سميد', 'تمر', 'القيروان']),
  GameCard.taboo('بمبالوني', ['مقلي', 'سكر', 'بحر']),
  GameCard.taboo('شكشوكة', ['بيض', 'طماطم', 'فلفل']),
  GameCard.taboo('مرقاز', ['سوسيس', 'حار', 'مشوي']),
  GameCard.taboo('كسكروت', ['خبز', 'تن', 'زيتون']),
  GameCard.taboo('الهريسة', ['فلفل', 'حار', 'ثوم']),
  GameCard.taboo('الشخشوخة', ['خبز', 'مفتّت', 'لحم']),
  GameCard.taboo('الزلابية', ['رمضان', 'عسل', 'مقلي']),
  GameCard.taboo('عصيدة الزقوقو', ['المولد', 'صنوبر', 'حلو']),
  GameCard.taboo('ملسوقة', ['بريك', 'رقيقة', 'عجين']),
  GameCard.taboo('طاجين', ['بيض', 'فرن', 'جبن']),

  // بلايص
  GameCard.taboo('جربة', ['جزيرة', 'غريبة', 'صيف']),
  GameCard.taboo('الحمامات', ['ياسمين', 'نابل', 'شاطئ']),
  GameCard.taboo('قرطاج', ['حنبعل', 'آثار', 'روما']),
  GameCard.taboo('الجم', ['كوليزي', 'روماني', 'مسرح']),
  GameCard.taboo('سوق المدينة', ['عتيق', 'شراء', 'حانوت']),
  GameCard.taboo('دوز', ['صحراء', 'جمل', 'رمل']),
  GameCard.taboo('الكورنيش', ['بحر', 'مشي', 'شاطئ']),
  GameCard.taboo('باب بحر', ['باب', 'فرنسا', 'سور']),

  // حياة يومية
  GameCard.taboo('المترو', ['ريل', 'تذكرة', 'محطة']),
  GameCard.taboo('الكرهبة', ['عجلات', 'بنزين', 'سواقة']),
  GameCard.taboo('الحفرة', ['طريق', 'مطر', 'كرهبة']),
  GameCard.taboo('الفريجيدير', ['برد', 'ثلج', 'ماكلة']),
  GameCard.taboo('الفوطة', ['حمّام', 'نشّف', 'بحر']),
  GameCard.taboo('الكانون', ['فحم', 'نار', 'شتاء']),
  GameCard.taboo('الشاي بالنعناع', ['سخون', 'كاس', 'أخضر']),
  GameCard.taboo('الباك', ['امتحان', 'معهد', 'نجاح']),
  GameCard.taboo('الحنة', ['عروس', 'نقش', 'لون']),
  GameCard.taboo('الزردة', ['وليمة', 'ضريح', 'جماعة']),
  GameCard.taboo('بوطبيلة', ['رمضان', 'سحور', 'يفيّق']),
  GameCard.taboo('السبّاط', ['رجل', 'مشي', 'جلد']),
  GameCard.taboo('الحمّام', ['بخّار', 'سخون', 'ساونا']),
];

/// مواقف للتمثيل من غير كلام.
const List<GameCard> _basicCharades = [
  GameCard.charades('تفوتك اللواج'),
  GameCard.charades('تتفاجأ بالفاتورة'),
  GameCard.charades('تفتح الفريجيدير وتلقاه فارغ'),
  GameCard.charades('تفرح بهدف في ماتش'),
  GameCard.charades('تقطّع بصل وتبكي'),
  GameCard.charades('تعمل زغرودة'),
  GameCard.charades('تنوّم طفل صغير'),
  GameCard.charades('تستنى في صف طويل'),
  GameCard.charades('المفتاح ما يدورش في الباب'),
  GameCard.charades('تدخل لعرس وما تعرف حد'),
  GameCard.charades('تشوف عقرب في الدار'),
  GameCard.charades('تتزحلق في الشتاء'),
  GameCard.charades('تلحق في اللواج وهي تتحرّك'),
  GameCard.charades('تاكل هريسة حارّة بزّاف'),
  GameCard.charades('تستنى دورك عند الحلاّق'),
  GameCard.charades('تعرف إنّك نجحت في الباك'),
  GameCard.charades('تحاول تسكّت طفل يبكي'),
  GameCard.charades('تمشي حافي على رمل سخون'),
  GameCard.charades('تتعثّر وتحاول تخبّي الحكاية'),
  GameCard.charades('تلقى فلوس في جيبك ما كنتش تتوقّعها'),
];

/// باك رمضان: كروت "ما تقولهاش".
const List<GameCard> _ramadanTaboo = [
  GameCard.taboo('الفطور', ['مغرب', 'أكل', 'صيام']),
  GameCard.taboo('السحور', ['فجر', 'ليل', 'يفيّق']),
  GameCard.taboo('الأذان', ['مغرب', 'جامع', 'مؤذّن']),
  GameCard.taboo('التراويح', ['جامع', 'صلاة', 'ليل']),
  GameCard.taboo('ليلة القدر', ['دعاء', 'سبعة', 'ليل']),
  GameCard.taboo('الشربة', ['سخون', 'لحم', 'ملعقة']),
  GameCard.taboo('دڨلة نور', ['تمر', 'توزر', 'نخلة']),
  GameCard.taboo('الكاميرا الخفية', ['مقلب', 'تلفزة', 'ضحك']),
  GameCard.taboo('مسلسل رمضاني', ['تلفزة', 'حلقة', 'ممثّل']),
  GameCard.taboo('الإمساك', ['فجر', 'صيام', 'أكل']),
  GameCard.taboo('الدعاء', ['ربّي', 'يدّين', 'رجاء']),
  GameCard.taboo('العصير', ['فاكهة', 'برد', 'كاس']),
  GameCard.taboo('الغريبة', ['عيد', 'بسكويت', 'سميد']),
  GameCard.taboo('العيد', ['كسوة', 'حلوى', 'سلام']),
];

/// باك رمضان: مواقف للتمثيل.
const List<GameCard> _ramadanCharades = [
  GameCard.charades('تفيّق على بوطبيلة وإنت نعسان'),
  GameCard.charades('تستنى الأذان وإنت جوعان'),
  GameCard.charades('تنسى إنّك صايم وتاكل ثمّ تتفكّر'),
  GameCard.charades('تجري باش تلحق الفطور'),
  GameCard.charades('تشمّ ريحة الشربة وإنت صايم'),
  GameCard.charades('تقوم للسحور وإنت تحاول ما تنعسش'),
  GameCard.charades('تحاول تخبّي إنّك عطشان في آخر النهار'),
  GameCard.charades('تضحك على الكاميرا الخفية'),
  GameCard.charades('تستنى دورك عند الخبّاز قبل الفطور'),
  GameCard.charades('تفطر بتمرة وتحسّ بالراحة'),
];

const CardPack basicPack = CardPack(
  id: 'basic',
  name: 'الأساسي',
  taboo: _basicTaboo,
  charades: _basicCharades,
);

const CardPack ramadanPack = CardPack(
  id: 'ramadan',
  name: 'رمضان',
  taboo: _ramadanTaboo,
  charades: _ramadanCharades,
);

/// كل الباكات بالترتيب اللي يتعرضو بيه في شاشة التجهيز.
final List<CardPack> allPacks = [basicPack, ramadanPack, ...newPacks];

/// تحدّيات خفيفة ومضحكة للفريق الخاسر.
const List<String> dares = [
  'قلّد صوت راجل كبير يحكي على الطقس لمدّة 30 ثانية.',
  'قلّد حيوان يختارو الفريق الربّاح.',
  'غنّي أغنية معروفة وإنت تهمس.',
  'ارقص 20 ثانية على أغنية يختارها الفريق الربّاح.',
  'قدّم نشرة أخبار على حاجة تافهة، كيما الكسكسي تبرّد، بصوت جدّي بزّاف.',
  'ما تحكيش لمدّة دقيقة، وتواصل بالإشارات برك.',
  'اعمل إشهار لأي حاجة في الدار بحماس زايد.',
  'جاوب على كل سؤال يسألك فيه الفريق الربّاح بقافية، لمدّة دقيقة.',
  'قلّد لاعب كورة يفرح بهدف.',
  'احكي نهارك في 30 ثانية كأنّو مسلسل رمضاني.',
  'اعمل أكبر زغرودة تنجّم عليها.',
  'اعمل وجه مضحك وحافظ عليه 30 ثانية من غير ما تضحك.',
];
