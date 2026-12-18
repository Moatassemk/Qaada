import '../../models.dart';

/// حزم كلمات إضافية: العائلة، الرياضة، وتونس القديمة.
/// كلها على نفس محرّك «ما تقولهاش» و«مثّل».

const List<GameCard> familyTabooCards = [
  GameCard.taboo('العايلة', ['أم', 'أب', 'دار', 'لمّة']),
  GameCard.taboo('الأم', ['حنان', 'تربية', 'قلب']),
  GameCard.taboo('الأب', ['مسؤولية', 'تربية', 'عايلة']),
  GameCard.taboo('الميمّة', ['جدّة', 'حكايات', 'طبخ']),
  GameCard.taboo('الجدّ', ['جدّة', 'حكايات', 'قهوة']),
  GameCard.taboo('العيد الصغير', ['كسوة', 'حلوى', 'فرحة']),
  GameCard.taboo('الكسكسي', ['جمعة', 'سميد', 'مرقة']),
  GameCard.taboo('السبت', ['عطلة', 'عايلة', 'خرجة']),
  GameCard.taboo('غرفة الجلوس', ['تلفزة', 'كانابي', 'ضياف']),
  GameCard.taboo('الضيافة', ['قهوة', 'كعك', 'كرسي']),
  GameCard.taboo('الخال', ['خالتك', 'عايلة', 'عيد']),
  GameCard.taboo('العمة', ['عمّك', 'عايلة', 'زيارة']),
  GameCard.taboo('الصحاب', ['خوّة', 'لعبة', 'ضحك']),
  GameCard.taboo('الجيران', ['حيّ', 'سلم', 'زيارة']),
  GameCard.taboo('المدرسة', ['معلمة', 'دفتر', 'قسم']),
  GameCard.taboo('العطلة الصيفية', ['بحر', 'مسبح', 'راحة']),
  GameCard.taboo('صورة العايلة', ['ألبوم', 'كاميرا', 'ذكرى']),
  GameCard.taboo('قهوة الصباح', ['فنجان', 'لبن', 'صينية']),
  GameCard.taboo('الغسيل', ['صابون', 'حبل', 'ملابس']),
  GameCard.taboo('الطهي', ['طنجرة', 'نار', 'ماكلة']),
  GameCard.taboo('العطلة', ['سفر', 'راحة', 'عايلة']),
  GameCard.taboo('الحمام', ['ماء', 'صابون', 'سخون']),
  GameCard.taboo('التلفزة', ['مفتاح', 'قناة', 'برنامج']),
  GameCard.taboo('الفطور', ['صباح', 'خبز', 'حليب']),
  GameCard.taboo('الغداء', ['كسكسي', 'مائدة', 'جوع']),
];

const List<GameCard> familyCharadesCards = [
  GameCard.charades('تستنى ميمّتك تطيّب الكسكسي'),
  GameCard.charades('تتخانق مع خوك على الريموت'),
  GameCard.charades('تزيد صحن كسكسي ومعاك ماكسوش'),
  GameCard.charades('تساعد أمّك في غسل الصحون'),
  GameCard.charades('تفتح الدار وتلقى الضياف واصلين'),
  GameCard.charades('تقلّد جدّك يحكي على الزمان القديم'),
  GameCard.charades('تتصوّر مع العايلة في العيد'),
  GameCard.charades('تخبّي كعكة العيد في حجرة خوك'),
  GameCard.charades('تعيّط على خوك باش يجي ياكل'),
  GameCard.charades('تنسى مفتاح الدار وتبقى برّا'),
  GameCard.charades('تغسل الثياب باليد في الحوش'),
  GameCard.charades('تخبز الخبز في الفرن التقليدي'),
  GameCard.charades('تفرش السرير قبل ما تجي أمّك'),
  GameCard.charades('تلعب كارت مع جدّك وتغلبه'),
  GameCard.charades('تسمع صوت أمّك يعيّطلك من الدور'),
  GameCard.charades('تحضّر الشاي بالنعناع للضياف'),
  GameCard.charades('تتفرّج على التلفزة مع العايلة'),
  GameCard.charades('تجيب نتيجة مليحة وتقولها لأمّك'),
  GameCard.charades('تطيّب البيض الصباح على السريع'),
  GameCard.charades('تكنس الدار وأنت تغنّي'),
  GameCard.charades('تستنى أبوك يرجع من الخدمة'),
  GameCard.charades('تنسى غسل إيديك قبل الماكلة'),
  GameCard.charades('تحكي مع جدّتك وهي ما تسمعش مليح'),
  GameCard.charades('تقسّم الحلوى بالتساوي بين الصغار'),
];

const List<GameCard> sportsTabooCards = [
  GameCard.taboo('الكورة', ['ملعب', 'هدف', 'لاعب']),
  GameCard.taboo('كأس العالم', ['بطولة', 'منتخب', 'فرحة']),
  GameCard.taboo('المنتخب', ['تونس', 'قميص', 'جمهور']),
  GameCard.taboo('الحكم', ['صافرة', 'ورقة', 'ملعب']),
  GameCard.taboo('الهدف', ['شبكة', 'فرحة', 'حارس']),
  GameCard.taboo('حارس المرمى', ['قفازات', 'شبكة', 'دفاع']),
  GameCard.taboo('الركلة الجزاء', ['نقطة', 'حكم', 'شبكة']),
  GameCard.taboo('الملعب', ['عشب', 'جمهور', 'كورة']),
  GameCard.taboo('الجمهور', ['مدرجات', 'تشجيع', 'ملعب']),
  GameCard.taboo('الكارت الأحمر', ['طرد', 'حكم', 'عقوبة']),
  GameCard.taboo('صافرة البداية', ['حكم', 'مباراة', 'صوت']),
  GameCard.taboo('ركلات الترجيح', ['حارس', 'نقطة', 'صوّر']),
  GameCard.taboo('السباحة', ['مسبح', 'ماء', 'غرق']),
  GameCard.taboo('الجري', ['سرعة', 'ماراطون', 'خط']),
  GameCard.taboo('كرة السلة', ['شبكة', 'رمية', 'ملعب']),
  GameCard.taboo('كرة الطائرة', ['شباك', 'فريق', 'رمي']),
  GameCard.taboo('التنس', ['مضرب', 'كرة', 'ملعب']),
  GameCard.taboo('الملاكم', ['قفازات', 'حلبة', 'ضربة']),
  GameCard.taboo('الدراجة الهوائية', ['عجلات', 'سباق', 'بدال']),
  GameCard.taboo('الماراطون', ['جري', 'كيلومتر', 'تعب']),
  GameCard.taboo('الحمّام الأولمبي', ['سباحة', 'ماء', 'مسابح']),
  GameCard.taboo('الكرة الحديدية', ['معدن', 'رمي', 'قوة']),
  GameCard.taboo('المصارعة', ['حلبة', 'قوة', 'لعب']),
  GameCard.taboo('المدرب', ['خطة', 'فريق', 'تدريب']),
];

const List<GameCard> sportsCharadesCards = [
  GameCard.charades('تسجّل هدف وتفرح قدّام الجمهور'),
  GameCard.charades('تحكم في مباراة وتعطي كارت أصفر'),
  GameCard.charades('تسبح في المسبح وتتعصّب'),
  GameCard.charades('تسمع صافرة الحكم وتوقف فوراً'),
  GameCard.charades('تضرب ركلة جزاء وتخاف'),
  GameCard.charades('تفرح لما المنتخب يسجّل'),
  GameCard.charades('تجري ماراطون وتعب وبعدها تواصل'),
  GameCard.charades('تقلّد ملاعب كورة يسقط ويتوجّع'),
  GameCard.charades('تسجّل ثلاثية في كرة السلة'),
  GameCard.charades('تتشجّع مع صحابك في المدرجات'),
  GameCard.charades('تحرس المرمى وتمسك الكورة'),
  GameCard.charades('تتمرّن في الجيم وتتباهى بعضلاتك'),
  GameCard.charades('تلعب تنس وتغلط في الكرة'),
  GameCard.charades('تسقط على العشب وتقوم من جديد'),
  GameCard.charades('تشرب ماء بعد الجري وأنت تعبان'),
  GameCard.charades('تصفّق للاعبين في نهاية المباراة'),
  GameCard.charades('تلبس قميص المنتخب وتغنّي'),
  GameCard.charades('تقلد مدرب يعيّط على اللاعبين'),
  GameCard.charades('تسبح وتوقف باش تاخذ نفس'),
  GameCard.charades('تقيس سرعتك في الجري مع خوك'),
  GameCard.charades('تحمل الكأس وتقبّلها'),
  GameCard.charades('تحكم على خطأ وتمشي تعطي تحذير'),
  GameCard.charades('تلعب كرة الطائرة وتفوت الكرة'),
  GameCard.charades('تفرح بعد ما تربح الفريق الثاني'),
];

const List<GameCard> oldTunisTabooCards = [
  GameCard.taboo('المدينة العتيقة', ['سوق', 'زقاق', 'باب']),
  GameCard.taboo('سوق العطارين', ['ريحة', 'توابل', 'بهارات']),
  GameCard.taboo('باب البحر', ['بوابة', 'مدينة', 'قديم']),
  GameCard.taboo('جامع الزيتونة', ['مئذنة', 'محراب', 'مدينة']),
  GameCard.taboo('نهج سيدي بن عروس', ['شارع', 'سوق', 'مدينة']),
  GameCard.taboo('دار بنك الديار', ['توت', 'قصر', 'كانون']),
  GameCard.taboo('السراج', ['ضوء', 'زيت', 'ليل']),
  GameCard.taboo('البئر', ['ماء', 'حبل', 'دلو']),
  GameCard.taboo('اللقان', ['غسيل', 'نهر', 'خشب']),
  GameCard.taboo('الحمّام القديم', ['بخار', 'دلو', 'سخان']),
  GameCard.taboo('الفنادق', ['نوم', 'غرف', 'سوق']),
  GameCard.taboo('القهوة العربية', ['فنجان', 'شاذلية', 'حكايات']),
  GameCard.taboo('المالح', ['بيض', 'أملح', 'سوق']),
  GameCard.taboo('الملوك', ['ملك', 'عرش', 'حكم']),
  GameCard.taboo('القصبة', ['قلعة', 'مدينة', 'حكم']),
  GameCard.taboo('باب سيدي عبد السلام', ['بوابة', 'مدينة', 'سوق']),
  GameCard.taboo('الخلوة', ['قراية', 'كتاب', 'ولد']),
  GameCard.taboo('الكتّاب', ['قراية', 'معلم', 'حروف']),
  GameCard.taboo('الطاحونة', ['قمح', 'حجر', 'دقيق']),
  GameCard.taboo('الكوسكسي بالبخاري', ['قصدير', 'طنجرة', 'كسكسي']),
  GameCard.taboo('الجملة', ['قفطان', 'حرير', 'لباس']),
  GameCard.taboo('البلغة', ['جلد', 'صيف', 'لباس']),
  GameCard.taboo('الشاشية', ['راس', 'أحمر', 'لباس']),
  GameCard.taboo('البرنس', ['لباس', 'صوف', 'شتاء']),
  GameCard.taboo('الحصير', ['قش', 'أرض', 'فراش']),
];

const List<GameCard> oldTunisCharadesCards = [
  GameCard.charades('تتمشّى في سوق العطارين وتشمّ الريحة'),
  GameCard.charades('تسقّي الزرع بدلو من البئر'),
  GameCard.charades('تغسل اللباس في اللقان'),
  GameCard.charades('تدخل الحمّام القديم وتاخذ دلو'),
  GameCard.charades('تقرا في الكتاب وتكتب على اللوحة'),
  GameCard.charades('تستنى دورك عند الطاحونة'),
  GameCard.charades('تلبس البرنس وتخرج في الشتاء'),
  GameCard.charades('تشعل السراج في الليل'),
  GameCard.charades('تتفرّج على بائع في سوق العطارين'),
  GameCard.charades('تشتري خبز من الفرن التقليدي'),
  GameCard.charades('تستنى في الصف قدّام باب البحر'),
  GameCard.charades('تزور جامع الزيتونة وتصلّي'),
  GameCard.charades('تسقّي القطوس من صحن الفخار'),
  GameCard.charades('تحكي مع جدّك على بارد تونس'),
  GameCard.charades('تضيع في زقاق مدينة عتيقة'),
  GameCard.charades('تصلّح بلغة قديمة في السوق'),
  GameCard.charades('تسمع حكاية من جدّتك على الآغالبة'),
  GameCard.charades('تطبّق تكوين من التونة في السوق'),
  GameCard.charades('تستنى الكتبي يعطي في الكراس'),
  GameCard.charades('تضرب في باب مدينة وتستنى يتحلّ'),
  GameCard.charades('تغني أغنية تونسية قديمة'),
  GameCard.charades('تلبس الجبة وتخرج للعيد'),
  GameCard.charades('تقلد نحّاس يصنع أواني من النحاس'),
  GameCard.charades('تشتري توابل وتخلطهم في الليف'),
];

const List<(String, String)> oldTunisDialectWords = [
  ('داخل', 'شارع ضيّق في المدينة العتيقة.'),
  ('سوق', 'بلاصة يبيعو فيها الناس.'),
  ('لقان', 'حوض قديم فيه الماء.'),
  ('سراج', 'مصباح قديم بالزيت.'),
  ('بواب', 'باب كبير في المدينة.'),
  ('ربع', 'حيّ في المدينة العتيقة.'),
  ('زقاق', 'طريق صغير بين الديار.'),
];

final List<GameCard> _oldTunisDialectCards = [
  for (final (word, meaning) in oldTunisDialectWords)
    GameCard.taboo(
      word,
      const [],
      instruction: 'شنوة معناها بالدارجة القديمة؟',
      answer: meaning,
    ),
];

const CardPack familyPack = CardPack(
  id: 'family',
  name: 'العايلة',
  taboo: familyTabooCards,
  charades: familyCharadesCards,
  instruction: 'ألعاب الدار واللمّة: أسئلة ومواقف تعرفهم العايلة الكل.',
);

const CardPack sportsPack = CardPack(
  id: 'sports',
  name: 'الرياضة',
  taboo: sportsTabooCards,
  charades: sportsCharadesCards,
  instruction: 'كورة وتشجيع ومواقف من الملاعب.',
);

const CardPack oldTunisPack = CardPack(
  id: 'old_tunis',
  name: 'تونس القديمة',
  taboo: oldTunisTabooCards,
  charades: oldTunisCharadesCards,
  instruction: 'كلمات ومواقف من تونس القديمة: المدينة العتيقة والأسواق.',
);

/// الحزم الثلاث الجديدة اللي تزيد في التجهيز.
final List<CardPack> extraThemedPacks = [
  familyPack,
  sportsPack,
  oldTunisPack,
];

/// كلمات تونس القديمة (للعبة «شنوة معناها؟» بالدارجة القديمة).
final List<GameCard> oldTunisDialectCards = _oldTunisDialectCards;

/// توحيد المحتوى (بلا تكرار) للحزم الثلاث.
List<GameCard> uniqueThemedTaboo(List<GameCard> cards) {
  final seen = <String>{};
  final out = <GameCard>[];
  for (final card in cards) {
    if (seen.add('${card.kind.name}|${card.text}')) out.add(card);
  }
  return out;
}
