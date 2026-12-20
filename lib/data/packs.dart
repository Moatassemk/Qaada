import '../models.dart';
import 'content/describe_extra.dart';
import 'content/extra_packs.dart';
import 'content/expanded_pools.dart';
import 'content/dialect_extra.dart';
import 'content/forehead_extra.dart';
import 'content/proverbs_extra.dart';
import 'content/removals.dart';
import 'content/songs_extra.dart';

// ---------------------------------------------------------------------------
// كروت «نفس المحرّك، محتوى جديد».
// كل كارت فيه التعليمة متاعو، خاطر المحرّك يخلط الباكات.
// ---------------------------------------------------------------------------

GameCard _forehead(String word) => GameCard.taboo(
      word,
      const [],
      instruction:
          'خمّن اللي على جبينك، وخلي الفريق يوصفلك بلا ما يقول الكلمة.',
    );

GameCard _proverb(String start, String rest) => GameCard.taboo(
      start,
      const [],
      instruction: 'كمّل المثل.',
      answer: rest,
    );

GameCard _song(SongEntry song) => GameCard.taboo(
      song.title,
      const [],
      instruction: 'دندن بلا كلمات',
      performer: song.performer,
      performerIsFamousVersion: song.famousVersion,
    );

GameCard _describe(String text, List<String> forbidden) =>
    GameCard.taboo(text, forbidden,
        instruction: 'وصّف واللي معاك يخمّن. ما تقولش الكلمات الممنوعة.');

GameCard _dialect(String word, String meaning) => GameCard.taboo(
      word,
      const [],
      instruction: 'شنوة معناها بالدارجة؟',
      answer: meaning,
    );

const List<String> _foreheadWordsCore = [
  'طبيب',
  'معلّم',
  'حلاق',
  'طاكسيست',
  'نجّار',
  'خبّاز',
  'صيّاد',
  'سائق',
  'جمل',
  'قطوس',
  'كلب',
  'دجاجة',
  'ثور',
  'حمار',
  'نعامة',
  'قرد',
  'فار',
  'نملة',
  'عصفور',
  'نحلة',
  'حنبعل',
  'عليسة',
  'بورقيبة',
  'أم كلثوم',
  'ميسي',
  'رونالدو',
  'سوبرمان',
  'سبايدرمان',
  'بابا نويل',
  'سندريلا',
];

final List<String> _foreheadWords = withoutRemovedStrings(
  uniqueContentStrings([
    ..._foreheadWordsCore,
    ...foreheadWordsExtra,
    ...expandedForeheadWords,
  ]),
  removedForehead,
);

final List<GameCard> _foreheadCards = [
  for (final word in _foreheadWords) _forehead(word),
];

const List<(String, String)> _proverbsCore = [
  ('الجمل...', 'ما يشوفش حدبتو.'),
  ('اللي ما يعرفك...', 'ما يقدّركش.'),
  ('يا داخل بين البصلة وقشرتها...', 'ما ينول غير ريحتها.'),
  ('الصبر...', 'مفتاح الفرج.'),
  ('الدنيا...', 'دوّارة.'),
  ('اللي فات...', 'مات.'),
  ('خير الكلام...', 'ما قلّ ودلّ.'),
  ('القرد في عين أمه...', 'غزال.'),
  ('الطيور على أشكالها...', 'تقع.'),
  ('عصفور في اليد...', 'خير من عشرة على الشجرة.'),
  ('الجار قبل...', 'الدار.'),
  ('دقّ الحديد...', 'وهو سخون.'),
  ('اللي يحب العسل...', 'يصبر لقريص النحل.'),
  ('ما يحسّ بالجمرة...', 'غير اللي يعفس عليها.'),
  ('اللي يعمل الخير...', 'يلقاه.'),
  ('الوقت...', 'من ذهب.'),
  ('الصمت...', 'حكمة.'),
  ('اللي يستنى في خير الناس...', 'يبات بلا عشا.'),
  ('اللي يخاف من العفريت...', 'يظهرلو.'),
  ('ما يحكّ جلدك...', 'غير ظفرك.'),
];

final List<(String, String)> _proverbs = uniqueContentPairs([
  ..._proverbsCore,
  ...proverbsExtra,
  ...expandedProverbs,
]);

final List<GameCard> _proverbCards = [
  for (final (start, rest) in _proverbs) _proverb(start, rest),
];

final List<GameCard> _songCards = [
  for (final song in songEntries) _song(song),
];

final List<GameCard> _describeCardsCore = [
  _describe('سوسة', ['ساحل', 'قنطاوي', 'سياحة']),
  _describe('جربة', ['جزيرة', 'غريبة', 'صيف']),
  _describe('القيروان', ['عقبة', 'جامع', 'أغالبة']),
  _describe('تونس العاصمة', ['مدينة', 'سوق', 'باردو']),
  _describe('بنزرت', ['شمال', 'ميناء', 'قنطرة']),
  _describe('قفصة', ['فوسفات', 'جنوب', 'واحة']),
  _describe('توزر', ['واحة', 'تمر', 'صحراء']),
  _describe('نابل', ['ياسمين', 'فلفل', 'ساحل']),
  _describe('باجة', ['زيتون', 'شمال', 'قمح']),
  _describe('المهدية', ['ساحل', 'فاطميين', 'سمك']),
  _describe('صفاقس', ['عاصمة الجنوب', 'صابون', 'قرقنة']),
  _describe('الكاف', ['شمال غربي', 'جبل', 'قلعة']),
  _describe('زغوان', ['جبل', 'ماء', 'قريب']),
  _describe('دوز', ['صحراء', 'جمل', 'مهرجان']),
  _describe('مطماطة', ['جبال', 'كهوف', 'جنوب']),
  _describe('شط الجريد', ['ملح', 'بحيرة', 'توزر']),
  _describe('الزيتونة', ['شجرة', 'أرض', 'تونس']),
  _describe('النخلة', ['تمر', 'صحراء', 'جريد']),
  _describe('الفريجيدير', ['ثلج', 'ماكلة', 'باب']),
  _describe('الشاشية', ['راس', 'أحمر', 'لباس']),
  _describe('اللواج', ['كرهبة', 'تاكسي', 'يتعمّر']),
  _describe('المترو', ['ريل', 'تذكرة', 'محطة']),
  _describe('الحفرة', ['طريق', 'مطر', 'كرهبة']),
  _describe('الكانون', ['فحم', 'نار', 'شتاء']),
  _describe('بوطبيلة', ['رمضان', 'سحور', 'يفيّق']),
];

final List<GameCard> _describeCards = uniqueGameCards(
  withoutRemovedCards(
    [..._describeCardsCore, ...describeCardsExtra, ...expandedDescribeCards],
    removedDescribe,
  ),
);

const List<(String, String)> _dialectWordsCore = [
  ('ياسر', 'برشا، كثير.'),
  ('برشا', 'ياسر، كثير.'),
  ('شكون', 'من.'),
  ('علاش', 'لماذا.'),
  ('قدّاش', 'كم.'),
  ('توا', 'الآن.'),
  ('باهي', 'مليح، جيّد.'),
  ('طاح', 'وقع، سقط.'),
  ('برّا', 'اذهب، ولا خارج.'),
  ('نحبّ', 'أريد، ولا أحبّ.'),
  ('بقدّاش', 'بكم الثمن.'),
  ('خدمة', 'عمل.'),
  ('باش', 'من أجل، ولا سوف.'),
  ('خاطر', 'لأنّ.'),
  ('كيما', 'مثل.'),
  ('اسقسي', 'اسأل.'),
  ('منيش', 'لست.'),
  ('وليد', 'صغير.'),
  ('عيّط', 'نادى.'),
  ('شوف', 'انظر.'),
  ('هزّ', 'احمل.'),
  ('مدّ', 'أعطى.'),
];

final List<(String, String)> _dialectWords = uniqueContentPairs(
  withoutRemovedPairs(
    [..._dialectWordsCore, ...dialectWordsExtra, ...expandedDialectWords],
    removedDialect,
  ),
);

final List<GameCard> _dialectCards = [
  for (final (word, meaning) in _dialectWords) _dialect(word, meaning),
];

final CardPack foreheadPack = CardPack(
  id: 'forehead',
  name: 'على جبينك',
  taboo: _foreheadCards,
  charades: const [],
  instruction: 'خلي الفريق يوصفلك الكلمة، وإنت تخمّن. الفريق ما يقولش الكلمة.',
);

final CardPack proverbsPack = CardPack(
  id: 'proverbs',
  name: 'كمّل المثل',
  taboo: _proverbCards,
  charades: const [],
  instruction: 'كمّل المثل الشعبي، ولا فسّرو كان ما تعرفوش.',
);

final CardPack songsPack = CardPack(
  id: 'songs',
  name: 'دندن الأغنية',
  taboo: _songCards,
  charades: const [],
  instruction:
      'دندن اللحن بلا كلمات، والفريق يخمّن العنوان. اسم المغنّي على الكارت تلميح ليك، وقولو للفريق كان تعسّرت عليهم.',
);

final CardPack describePack = CardPack(
  id: 'describe',
  name: 'خمّن من الوصف',
  taboo: _describeCards,
  charades: const [],
  instruction: 'وصّف الولاية ولا الأكلة ولا البلاصة، بلا الكلمات الممنوعة.',
);

final CardPack dialectPack = CardPack(
  id: 'dialect',
  name: 'شنوة معناها؟',
  taboo: _dialectCards,
  charades: const [],
  instruction: 'فسّر معنى الكلمة بالدارجة، والفريق يخمّن.',
);

final CardPack familyPack = CardPack(
  id: 'family',
  name: 'العايلة',
  taboo: familyTaboo,
  charades: familyCharades,
);

final CardPack sportsPack = CardPack(
  id: 'sports',
  name: 'الرياضة',
  taboo: sportsTaboo,
  charades: sportsCharades,
);

final CardPack oldTunisPack = CardPack(
  id: 'old_tunis',
  name: 'تونس القديمة',
  taboo: oldTunisTaboo,
  charades: oldTunisCharades,
);

/// الباكات الجديدة: كلها محتوى فوق نفس المحرّك.
final List<CardPack> newPacks = [
  foreheadPack,
  proverbsPack,
  songsPack,
  describePack,
  dialectPack,
  familyPack,
  sportsPack,
  oldTunisPack,
];
