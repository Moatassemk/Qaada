import 'dart:math';

/// محرّك «ذيب في الحومة» — منطق نقي قابل للاختبار، من غير واجهة.
/// القواعد من وثيقة وصف اللعبة والتصميم (12 دور، 3 فرق).

enum LoupRole {
  neighbor,
  seer,
  witch,
  hunter,
  cupid,
  guard,
  curious,
  sheep,
  wolf,
  bigWolf,
  thief,
  loneWolf,
  mayor,
  idiot,
}

enum LoupTeam { village, wolves, independent }

extension LoupRoleInfo on LoupRole {
  String get title => switch (this) {
        LoupRole.neighbor => 'الجار',
        LoupRole.seer => 'الشوّافة',
        LoupRole.witch => 'الحكيمة',
        LoupRole.hunter => 'الصيّاد',
        LoupRole.cupid => 'الخطّابة',
        LoupRole.guard => 'الغفير',
        LoupRole.curious => 'الفضولية',
        LoupRole.sheep => 'الكبش',
        LoupRole.wolf => 'الذيب',
        LoupRole.bigWolf => 'كبير الذياب',
        LoupRole.thief => 'الحرامي',
        LoupRole.loneWolf => 'الذيب الوحداني',
        LoupRole.mayor => 'المختار',
        LoupRole.idiot => 'الغشيم',
      };

  LoupTeam get team => switch (this) {
        LoupRole.wolf || LoupRole.bigWolf => LoupTeam.wolves,
        LoupRole.loneWolf => LoupTeam.independent,
        _ => LoupTeam.village,
      };

  String get teamTitle => switch (team) {
        LoupTeam.village => 'أهل الحومة',
        LoupTeam.wolves => 'الذياب',
        LoupTeam.independent => 'مستقل',
      };

  String get tagline => switch (this) {
        LoupRole.neighbor => 'هدفك: تخرّج كل الذياب مع أهل الحومة.',
        LoupRole.seer => 'هدفك: تعرف الأدوار وتخرّج كل الذياب مع أهل الحومة.',
        LoupRole.witch =>
          'هدفك: تستعمل دواويك باش تخرّج كل الذياب مع أهل الحومة.',
        LoupRole.hunter =>
          'هدفك: تخرّج كل الذياب مع أهل الحومة، وحتى كي تموت تاخذ معاك.',
        LoupRole.cupid => 'هدفك: تخرّج كل الذياب مع أهل الحومة.',
        LoupRole.guard => 'هدفك: تحمي أهل الحومة وتخرّج كل الذياب.',
        LoupRole.curious => 'هدفك: تعرف الذياب وتخرّجهم مع أهل الحومة.',
        LoupRole.sheep => 'هدفك: تخرّج كل الذياب مع أهل الحومة.',
        LoupRole.wolf =>
          'هدفك: تسيطرو على الحومة كي يصير عددكم قدّ الباقيين ولا أكثر.',
        LoupRole.bigWolf => 'هدفك: تسيطرو على الحومة مع الذياب.',
        LoupRole.thief => 'هدفك: تربح مع الفريق اللي تكون معاه بعد أول ليلة.',
        LoupRole.loneWolf => 'هدفك: تبقى آخر لاعب حيّ وحدك.',
        LoupRole.mayor => 'هدفك: تخرّج كل الذياب مع أهل الحومة.',
        LoupRole.idiot => 'هدفك: تخرّج كل الذياب مع أهل الحومة.',
      };

  String get ability => switch (this) {
        LoupRole.neighbor =>
          'ما عندكش قدرة خاصة. سلاحك عينك ووذنك وصوتك في النقاش والتصويت.',
        LoupRole.seer =>
          'كل ليلة تختار لاعب حيّ وتعرف دورو الحقيقي بالضبط. خبّي المعلومة وقولها بذكاء.',
        LoupRole.witch =>
          'عندك دواءين طول اللعبة، وتنجّم تستعمل دواء واحد برك في الليلة: شفاء ينقذ ضحية الذياب (حتى روحك)، وموت يقتل لاعب. تشوف ضحايا الذياب قبل ما تقرّر.',
        LoupRole.hunter =>
          'كي تموت، أي كان سبب الموت، تنجّم تختار لاعب حيّ يموت معاك ولا تمرّر. آخر طلقة تتنفّذ قبل ما نعلنو الرابح.',
        LoupRole.cupid =>
          'في الليلة الأولى تختار عاشقين (وتنجّم تختار روحك). كي يموت واحد منهم، الثاني يموت فوراً من الحزن. كان من فريقين مختلفين وولّاو آخر زوز أحياء، يربحو مع بعضهم.',
        LoupRole.guard =>
          'كل ليلة تحمي لاعب حيّ من هجوم الذياب، وتنجّم تحمي روحك. ما تحميش نفس اللاعب ليلتين ورا بعضهم. الحماية ما توقفش سمّ الحكيمة.',
        LoupRole.curious =>
          'كل ليلة بعد الذياب تشوف شكون الذياب الحيّين، أما ما تشوفش الضحية اللي اختاروها. عند الذياب محاولة وحدة في اللعبة يخمّنوك بيها: كان صحّ، تموت في آخر الليل إلا كان الغفير حماك؛ كان غلطو، المحاولة تضيع.',
        LoupRole.sheep =>
          'كي تتعادل الأصوات في التصويت، تخرج إنت بلاصة المتعادلين. كان ما كنتش حيّ ولا موش موجود، يعاودو التصويت بين المتعادلين مرة وحدة برك.',
        LoupRole.wolf =>
          'كل ليلة تتفيّق مع الذياب وتختارو ضحية واحدة بصمت. بالنهار تخلّط روحك مع الجيران.',
        LoupRole.bigWolf =>
          'كيما الذيب، وزيادة مرّة وحدة في اللعبة تنجّم تختار ضحية ثانية، بشرط ما يكونش مات حتى ذيب من فريقك قبل ما تستعملها. الضحية الثانية تتحسب مع الأولى، والغفير والدواء ينجّموا يوقفوا وحدة منهم.',
        LoupRole.thief =>
          'في الليلة الأولى برك، تشوف كارتين زايدين وتنجّم تبدّل دورك بواحد منهم. كان الكارتين الزوز ذياب، لازم تاخذ وحدة منهم. كان بدّلت، تاخذ دور الكارت الجديد وفريقو وقدراتو من نفس الليلة. كان ما بدّلتش، تبقى جار عادي مع أهل الحومة.',
        LoupRole.loneWolf =>
          'تعرف شكون الذياب، أما موش منهم وما تفيقش معاهم. من الليلة الثانية عندك محاولة وحدة في اللعبة تقتل بيها ذيب (ولا كبير الذياب). كان الغفير حما الهدف، المحاولة تتحرق. تربح كان بقيت آخر لاعب حيّ وحدك.',
        LoupRole.mayor => 'صوتك في تصويت النهار يتحسب بزوز أصوات.',
        LoupRole.idiot =>
          'أول مرّة يتصوّت عليك النهار وتخرج، ما تموتش: يتكشف دورك وتبقى حيّ، أما ما عادش عندك صوت.',
      };

  String get wakeInfo => switch (this) {
        LoupRole.neighbor => 'تفيّق: ما تتفيّقش بالليل',
        LoupRole.seer => 'تفيّق: كل ليلة',
        LoupRole.witch => 'تفيّق: كل ليلة، آخر وحدة',
        LoupRole.hunter => 'تفيّق: وقت تموت برك',
        LoupRole.cupid => 'تفيّق: الليلة الأولى برك',
        LoupRole.guard => 'تفيّق: كل ليلة، أول واحد بعد الخطّابة',
        LoupRole.curious => 'تفيّق: كل ليلة، بعد الذياب',
        LoupRole.sheep => 'تفيّق: ما تتفيّقش بالليل',
        LoupRole.wolf => 'تفيّق: كل ليلة مع الذياب',
        LoupRole.bigWolf => 'تفيّق: كل ليلة مع الذياب',
        LoupRole.thief => 'تفيّق: الليلة الأولى برك، أول واحد',
        LoupRole.loneWolf => 'تفيّق: من الليلة الثانية، لين تستعمل المحاولة',
        LoupRole.mayor => 'تفيّق: ما تتفيّقش بالليل',
        LoupRole.idiot => 'تفيّق: ما تتفيّقش بالليل',
      };

  bool get isWolfTeam => team == LoupTeam.wolves;
}

/// تركيبة الأدوار: عدد الذياب + الأدوار الخاصة المفعّلة (من غير الجار والذيب).
class LoupComposition {
  const LoupComposition({this.wolves = 1, this.specials = const {}});

  final int wolves;
  final Set<LoupRole> specials;

  int get selectedCount => wolves + specials.length;
  int neighborsFor(int playerCount) => playerCount - selectedCount;

  LoupComposition copyWith({int? wolves, Set<LoupRole>? specials}) =>
      LoupComposition(
        wolves: wolves ?? this.wolves,
        specials: specials ?? this.specials,
      );

  Map<String, dynamic> toJson() => {
        'wolves': wolves,
        'specials': specials.map((r) => r.name).toList(),
      };

  /// Tolerant of corrupt/legacy payloads: unknown role names, wrong types
  /// and out-of-range wolf counts are dropped/clamped instead of throwing.
  factory LoupComposition.fromJson(Map<String, dynamic> json) {
    final rawWolves = json['wolves'];
    final wolves = rawWolves is num ? rawWolves.toInt().clamp(1, 6) : 1;
    final rawSpecials = json['specials'];
    final specials = <LoupRole>{};
    if (rawSpecials is List) {
      for (final entry in rawSpecials) {
        if (entry is! String) continue;
        for (final role in LoupRole.values) {
          // الجار والذيب الأساسي ما يتخزّنوش كأدوار خاصة.
          if (role.name == entry &&
              role != LoupRole.neighbor &&
              role != LoupRole.wolf) {
            specials.add(role);
          }
        }
      }
    }
    return LoupComposition(wolves: wolves, specials: specials);
  }

  @override
  bool operator ==(Object other) =>
      other is LoupComposition &&
      other.wolves == wolves &&
      other.specials.length == specials.length &&
      other.specials.containsAll(specials);

  @override
  int get hashCode => Object.hash(wolves, Object.hashAllUnordered(specials));
}

/// الاقتراح التلقائي الرسمي حسب عدد اللاعبين.
/// الأدوار القوية تدخل بالتدريج، باش أول لعبة تبقى عادلة وقابلة للتعلّم.
LoupComposition suggestedComposition(int playerCount) {
  const core = {
    LoupRole.seer,
    LoupRole.witch,
    LoupRole.hunter,
    LoupRole.cupid,
    LoupRole.guard,
  };
  return switch (playerCount) {
    <= 6 => const LoupComposition(wolves: 2, specials: {LoupRole.seer}),
    7 => const LoupComposition(
        wolves: 2, specials: {LoupRole.seer, LoupRole.guard}),
    8 => const LoupComposition(wolves: 2, specials: {
        LoupRole.seer,
        LoupRole.witch,
        LoupRole.hunter,
      }),
    9 => const LoupComposition(wolves: 3, specials: {
        LoupRole.seer,
        LoupRole.witch,
        LoupRole.guard,
        LoupRole.hunter,
      }),
    10 || 11 => const LoupComposition(wolves: 3, specials: core),
    12 =>
      const LoupComposition(wolves: 3, specials: {...core, LoupRole.curious}),
    13 => const LoupComposition(
        wolves: 3, specials: {...core, LoupRole.curious, LoupRole.sheep}),
    14 || 15 => const LoupComposition(
        wolves: 4, specials: {...core, LoupRole.curious, LoupRole.sheep}),
    16 || 17 => const LoupComposition(wolves: 3, specials: {
        ...core,
        LoupRole.curious,
        LoupRole.sheep,
        LoupRole.thief,
        LoupRole.bigWolf,
      }),
    18 => const LoupComposition(wolves: 3, specials: {
        ...core,
        LoupRole.curious,
        LoupRole.sheep,
        LoupRole.thief,
        LoupRole.bigWolf,
        LoupRole.loneWolf,
      }),
    19 || 20 || 21 || 22 => const LoupComposition(wolves: 4, specials: {
        ...core,
        LoupRole.curious,
        LoupRole.sheep,
        LoupRole.thief,
        LoupRole.bigWolf,
        LoupRole.loneWolf,
      }),
    _ => const LoupComposition(wolves: 5, specials: {
        ...core,
        LoupRole.curious,
        LoupRole.sheep,
        LoupRole.thief,
        LoupRole.bigWolf,
        LoupRole.loneWolf,
      }),
  };
}

/// تركيبة غرف أونلاين: نفس اقتراح الوضع المحلي، ونزيدو عليها المختار
/// والغشيم قد ما يسمح العدد (نخلّيو ديما جيران عاديين على الأقل).
LoupComposition onlineComposition(int playerCount) {
  final base = suggestedComposition(playerCount);
  final specials = {...base.specials};
  for (final role in const [LoupRole.mayor, LoupRole.idiot]) {
    if (specials.contains(role)) continue;
    final trial = LoupComposition(
      wolves: base.wolves,
      specials: {...specials, role},
    );
    if (trial.neighborsFor(playerCount) >= 1) specials.add(role);
  }
  return LoupComposition(wolves: base.wolves, specials: specials);
}

/// التثبّت من التركيبة (القسم 12): أخطاء تمنع البداية، وتنبيهات ما تمنعش.
({List<String> errors, List<String> warnings}) validateComposition(
    int playerCount, LoupComposition c) {
  final errors = <String>[];
  final warnings = <String>[];
  if (playerCount < 6 || playerCount > 24) {
    errors.add('اللعبة الرسمية تخدم من 6 حتى 24 لاعب.');
  }
  final hasWolf = c.wolves > 0 || c.specials.contains(LoupRole.bigWolf);
  if (!hasWolf) {
    errors.add('لازم ذيب واحد على الأقل، وإلا ما فماش لعبة.');
  }
  if (c.selectedCount > playerCount) {
    errors.add(
        'الأدوار المختارة (${c.selectedCount}) أكثر من اللاعبين ($playerCount). نقص أدوار ولا زيد لاعبين.');
  }
  if (c.specials.contains(LoupRole.bigWolf) && c.wolves == 0) {
    errors.add('كبير الذياب يلزمو ذيب عادي واحد على الأقل في فريقو.');
  }
  if (c.specials.contains(LoupRole.loneWolf) && c.wolves < 2) {
    warnings.add('الذيب الوحداني أحسن مع ذيبين عاديين على الأقل.');
  }
  if (c.specials.contains(LoupRole.bigWolf) && playerCount < 16) {
    warnings.add('كبير الذياب دور متقدّم: ننصح بيه من 16 لاعب وفوق.');
  }
  if (c.specials.contains(LoupRole.loneWolf) && playerCount < 18) {
    warnings.add('الذيب الوحداني دور متقدّم: ننصح بيه من 18 لاعب وفوق.');
  }
  final suggested = suggestedComposition(playerCount);
  final wolfTotal = c.wolves + (c.specials.contains(LoupRole.bigWolf) ? 1 : 0);
  final suggestedWolves = suggested.wolves +
      (suggested.specials.contains(LoupRole.bigWolf) ? 1 : 0);
  if ((wolfTotal - suggestedWolves).abs() >= 2) {
    warnings.add(wolfTotal > suggestedWolves
        ? 'الذياب برشا على عدد اللاعبين، اللعبة تنجّم تخلص فيسع.'
        : 'الذياب شوية على عدد اللاعبين، اللعبة تنجّم تطوّل.');
  }
  return (errors: errors, warnings: warnings);
}

class LoupSettings {
  const LoupSettings({
    this.humanNarrator = false,
    this.discussionSeconds = 180,
    this.revealOnDeath = true,
    this.sound = true,
    this.firstNightNoKill = false,
    this.hiddenComposition = false,
  });

  final bool humanNarrator;
  final int discussionSeconds;
  final bool revealOnDeath;
  final bool sound;
  final bool firstNightNoKill;
  final bool hiddenComposition;

  LoupSettings copyWith({
    bool? humanNarrator,
    int? discussionSeconds,
    bool? revealOnDeath,
    bool? sound,
    bool? firstNightNoKill,
    bool? hiddenComposition,
  }) =>
      LoupSettings(
        humanNarrator: humanNarrator ?? this.humanNarrator,
        discussionSeconds: discussionSeconds ?? this.discussionSeconds,
        revealOnDeath: revealOnDeath ?? this.revealOnDeath,
        sound: sound ?? this.sound,
        firstNightNoKill: firstNightNoKill ?? this.firstNightNoKill,
        hiddenComposition: hiddenComposition ?? this.hiddenComposition,
      );

  Map<String, dynamic> toJson() => {
        'humanNarrator': humanNarrator,
        'discussionSeconds': discussionSeconds,
        'revealOnDeath': revealOnDeath,
        'sound': sound,
        'firstNightNoKill': firstNightNoKill,
        'hiddenComposition': hiddenComposition,
      };

  factory LoupSettings.fromJson(Map<String, dynamic> json) => LoupSettings(
        humanNarrator: json['humanNarrator'] == true,
        discussionSeconds: (json['discussionSeconds'] as num?)?.toInt() ?? 180,
        revealOnDeath: json['revealOnDeath'] != false,
        sound: json['sound'] != false,
        firstNightNoKill: json['firstNightNoKill'] == true,
        hiddenComposition: json['hiddenComposition'] == true,
      );
}

class LoupPlayer {
  LoupPlayer({required this.id, required this.name, required this.role});

  final int id;
  final String name;
  LoupRole role;
  bool alive = true;
  int? loverId;
}

enum NightStepKind {
  thief,
  cupid,
  loversMeet,
  guard,
  wolves,
  curious,
  loneWolf,
  seer,
  witch
}

class NightStep {
  const NightStep({
    required this.kind,
    required this.isFake,
    required this.narratorText,
    required this.fakeWaitSeconds,
  });

  final NightStepKind kind;

  /// خطوة صامتة: الدور ميت ولا غايب في تركيبة مخفية.
  final bool isFake;
  final String narratorText;
  final int fakeWaitSeconds;
}

enum WinKind { village, wolves, lovers, loneWolf }

class DeathRecord {
  const DeathRecord(this.playerId, this.cause);
  final int playerId;
  final String cause;
}

class VoteOutcome {
  const VoteOutcome({
    this.eliminatedId,
    this.tieIds = const [],
    this.sheepExit = false,
    this.noExit = false,
    this.exposedIdiotId,
  });

  final int? eliminatedId;
  final List<int> tieIds;
  final bool sheepExit;
  final bool noExit;

  /// الغشيم اللي انكشف أول مرّة في التصويت: ما ماتش، أما ما عادش عندو صوت.
  final int? exposedIdiotId;
}

class LoupGame {
  LoupGame._(
      this.players, this.extraCards, this.composition, this.settings, this.seed,
      this._random);

  final int? seed;
  final Random _random;

  factory LoupGame.start({
    required List<String> names,
    required LoupComposition composition,
    required LoupSettings settings,
    Random? random,
    int? seed,
  }) {
    final rng = random ?? (seed == null ? Random() : Random(seed));
    final check = validateComposition(names.length, composition);
    if (check.errors.isNotEmpty) {
      throw ArgumentError(check.errors.join(' '));
    }
    final deck = <LoupRole>[
      for (var i = 0; i < composition.wolves; i++) LoupRole.wolf,
      ...composition.specials,
      for (var i = 0; i < composition.neighborsFor(names.length); i++)
        LoupRole.neighbor,
    ]..shuffle(rng);

    // الحرامي: كارتين زايدين من الأدوار الغير مختارة والجيران.
    var extra = <LoupRole>[];
    if (composition.specials.contains(LoupRole.thief)) {
      final pool = <LoupRole>[
        for (final r in LoupRole.values)
          if (r != LoupRole.neighbor &&
              r != LoupRole.wolf &&
              r != LoupRole.thief &&
              !composition.specials.contains(r))
            r,
        LoupRole.neighbor,
        LoupRole.neighbor,
        if (composition.wolves > 0) LoupRole.wolf,
      ]..shuffle(rng);
      extra = pool.take(2).toList();
    }

    final players = [
      for (var i = 0; i < names.length; i++)
        LoupPlayer(id: i, name: names[i], role: deck[i]),
    ];
    return LoupGame._(players, extra, composition, settings, seed, rng);
  }

  final List<LoupPlayer> players;
  final List<LoupRole> extraCards;
  final LoupComposition composition;
  final LoupSettings settings;

  int night = 1;
  bool healPotionLeft = true;
  bool killPotionLeft = true;
  bool curiousSuspectUsed = false;
  bool _wolfTeamDeathOccurred = false;
  bool bigWolfBonusUsed = false;
  bool loneWolfAttackUsed = false;
  bool _thiefResolved = false;
  bool _cupidResolved = false;

  /// الغشيم انكشف مرّة في تصويت النهار: ما عادش عندو صوت، والمرة الجاية يموت.
  bool idiotRevealed = false;

  int? _guardTarget;
  int? _guardLastTarget;
  int? _wolfVictim;
  int? _wolfSecondVictim;
  int? _curiousSuspect;
  int? _loneVictim;
  int? _witchHealId;
  int? _witchKillId;

  final List<DeathRecord> _phaseDeaths = [];
  final List<int> _pendingHunters = [];
  final Set<int> _hunterShot = {};

  List<LoupPlayer> get alivePlayers => players.where((p) => p.alive).toList();
  LoupPlayer playerById(int id) => players.firstWhere((p) => p.id == id);
  bool roleAlive(LoupRole r) => players.any((p) => p.alive && p.role == r);
  bool _roleInGame(LoupRole r) => players.any((p) => p.role == r);

  List<LoupPlayer> wolfTeamAlive() =>
      alivePlayers.where((p) => p.role.isWolfTeam).toList();

  /// ضحية ثانية لكبير الذياب: مرّة في اللعبة، وقبل أول موت في فريقو.
  /// في الليلة الأولى بلا قتل الهجوم ما يتنفّذش، فالقدرة تبقى لليلة جاية.
  bool get bigWolfSecondVictimActive =>
      roleAlive(LoupRole.bigWolf) &&
      !_wolfTeamDeathOccurred &&
      !bigWolfBonusUsed &&
      !(night == 1 && settings.firstNightNoKill);

  /// الذيب الوحداني يختار متى ياخذ محاولتو الوحيدة، من الليلة الثانية.
  bool get loneWolfCanAttack =>
      roleAlive(LoupRole.loneWolf) && night >= 2 && !loneWolfAttackUsed;

  List<DeathRecord> get phaseDeaths => List.unmodifiable(_phaseDeaths);
  List<int> get pendingHunters => List.unmodifiable(_pendingHunters);
  bool get deathChainComplete => _pendingHunters.isEmpty;

  int _fakeWait() => 4 + _random.nextInt(7); // 4..10 ثواني

  /// خطوات الليلة بالترتيب. الدور الميت يتنادى كيف الحي (خطوة صامتة)،
  /// والدور الغايب يتنادى كان في التركيبة المخفية برك.
  List<NightStep> nightSteps() {
    final steps = <NightStep>[];
    void add(NightStepKind kind, LoupRole? role, String text,
        {bool present = true, bool alive = true}) {
      if (!present && !settings.hiddenComposition) return;
      steps.add(NightStep(
        kind: kind,
        isFake: !present || !alive,
        narratorText: text,
        fakeWaitSeconds: _fakeWait(),
      ));
    }

    if (night == 1) {
      add(NightStepKind.thief, LoupRole.thief,
          'اللي دورو الحرامي يفتح عينيه. هاذم الكارتين الزايدين، بدّل ولا كمّل بدورك.',
          // نستعمل التركيبة، موش الدور الحالي: الحرامي ينجم يبدّل
          // وتعاود قائمة الليل تتبنى بعد اختياره.
          present: composition.specials.contains(LoupRole.thief),
          alive: roleAlive(LoupRole.thief) || _thiefResolved);
      add(NightStepKind.cupid, LoupRole.cupid,
          'اللي دورو الخطّابة يفتح عينيه ويختار عاشقين.',
          present: _roleInGame(LoupRole.cupid),
          alive: roleAlive(LoupRole.cupid));
      add(NightStepKind.loversMeet, null,
          'العشّاق يفتحو عيونهم ويتعرفو على بعضهم.',
          present: _roleInGame(LoupRole.cupid),
          alive: roleAlive(LoupRole.cupid));
    }
    add(NightStepKind.guard, LoupRole.guard,
        'اللي دورو الغفير يفتح عينيه ويختار لاعب يحميه.',
        present: _roleInGame(LoupRole.guard), alive: roleAlive(LoupRole.guard));
    add(NightStepKind.wolves, LoupRole.wolf,
        'الذياب يفتحو عيونهم ويختارو ضحية.',
        present: true, alive: wolfTeamAlive().isNotEmpty);
    add(NightStepKind.curious, LoupRole.curious,
        'اللي دورها الفضولية تفتح عينيها: تشوف الذياب وتعرفهم، من غير ما تشوف اختيارهم.',
        present: _roleInGame(LoupRole.curious),
        alive: roleAlive(LoupRole.curious));
    if (loneWolfCanAttack) {
      add(NightStepKind.loneWolf, LoupRole.loneWolf,
          'اللي دورو الذيب الوحداني يفتح عينيه: ياخذ محاولتو ولا يمرّر.',
          present: _roleInGame(LoupRole.loneWolf),
          alive: roleAlive(LoupRole.loneWolf));
    }
    add(NightStepKind.seer, LoupRole.seer,
        'اللي دورو الشوّافة يفتح عينيه ويختار لاعب.',
        present: _roleInGame(LoupRole.seer), alive: roleAlive(LoupRole.seer));
    add(NightStepKind.witch, LoupRole.witch,
        'اللي دورها الحكيمة يفتح عينيه ويشوف الشاشة: ينقذ ولا يقتل ولا يمرّر.',
        present: _roleInGame(LoupRole.witch), alive: roleAlive(LoupRole.witch));
    return steps;
  }

  // --- أفعال الليل ---

  void applyThief(int? extraIndex) {
    if (_thiefResolved) return;
    final thief = players.where((p) => p.role == LoupRole.thief).firstOrNull;
    if (thief == null || extraCards.length < 2) return;
    final bothWolves = extraCards.every((r) => r.isWolfTeam);
    if (extraIndex == null && bothWolves) {
      throw StateError('الكارتين ذياب: لازم الحرامي ياخذ ذيب.');
    }
    _thiefResolved = true;
    if (extraIndex == null) return;
    if (extraIndex < 0 || extraIndex >= extraCards.length) {
      throw StateError('الكارت المختار ما موجودش.');
    }
    final nextRole = extraCards[extraIndex];
    // الكارت القديمة ترجع للاحتياط: ما ننسخوش دورين لنفس الكارت.
    extraCards[extraIndex] = LoupRole.thief;
    thief.role = nextRole;
  }

  void applyCupid(int a, int b) {
    if (_cupidResolved) return;
    if (a == b) throw StateError('العاشقين لازم يكونو زوز لاعبين مختلفين.');
    if (!playerById(a).alive || !playerById(b).alive) {
      throw StateError('العاشقين لازم يكونو حيّين.');
    }
    _cupidResolved = true;
    playerById(a).loverId = b;
    playerById(b).loverId = a;
  }

  void applyGuard(int id) {
    if (id == _guardLastTarget) {
      throw StateError('الغفير ما ينجّمش يحمي نفس الواحد ليلتين ورا بعضهم.');
    }
    if (!playerById(id).alive) {
      throw StateError('الغفير ما ينجّمش يحمي لاعب ميت.');
    }
    _guardTarget = id;
  }

  void applyWolves(
      {int? victimId, int? secondVictimId, int? curiousSuspectId}) {
    final noPackAttack = night == 1 && settings.firstNightNoKill;
    // في الليلة الأولى بلا قتل: لا ضحية أولى ولا ثانية، أما التخمين يبقى مسموح.
    final victim = noPackAttack ? null : victimId;
    if (victim != null) {
      final target = playerById(victim);
      if (!target.alive) throw StateError('الضحية لازم تكون حيّة.');
      if (target.role.isWolfTeam) {
        throw StateError('الذياب ما ياكلوش واحد من فريقهم.');
      }
    }
    var second =
        noPackAttack || !bigWolfSecondVictimActive ? null : secondVictimId;
    if (second != null) {
      if (victim == null) {
        throw StateError('كبير الذياب لازم يختار الضحية الأولى قبل الثانية.');
      }
      if (second == victim) {
        throw StateError('الضحية الثانية لازم تكون لاعب آخر.');
      }
      final target = playerById(second);
      if (!target.alive) throw StateError('الضحية الثانية لازم تكون حيّة.');
      if (target.role.isWolfTeam) {
        throw StateError('كبير الذياب ما ياكلش واحد من فريقو.');
      }
    }
    int? suspect;
    if (curiousSuspectId != null && !curiousSuspectUsed) {
      final target = playerById(curiousSuspectId);
      if (!target.alive) {
        throw StateError('التخمين لازم يكون على لاعب حيّ.');
      }
      if (target.role.isWolfTeam) {
        throw StateError('الذياب ما يخمّنوش على واحد من فريقهم.');
      }
      suspect = curiousSuspectId;
    }
    _wolfVictim = victim;
    _wolfSecondVictim = second;
    if (_wolfSecondVictim != null) bigWolfBonusUsed = true;
    if (suspect != null) {
      curiousSuspectUsed = true;
      _curiousSuspect = suspect;
    }
  }

  void applyLoneWolf(int? targetId) {
    if (!loneWolfCanAttack) {
      throw StateError('الذيب الوحداني ما عادش عندو محاولة الليلة.');
    }
    if (targetId != null && !playerById(targetId).role.isWolfTeam) {
      throw StateError('الذيب الوحداني يقتل ذيب برك.');
    }
    if (targetId != null && !playerById(targetId).alive) {
      throw StateError('الهدف لازم يكون حي.');
    }
    _loneVictim = targetId;
    if (targetId != null) loneWolfAttackUsed = true;
  }

  LoupRole applySeer(int id) => playerById(id).role;

  /// ضحايا الذياب اللي تشوفهم الحكيمة (قبل حساب الحماية).
  /// هدف الغفير أمس (باش الغرفة ترفض التكرار قبل ما تضيع الخطوة).
  int? get guardLastTarget => _guardLastTarget;

  List<int> get witchVictimIds => [
        if (_wolfVictim != null) _wolfVictim!,
        if (_wolfSecondVictim != null) _wolfSecondVictim!,
      ];

  void applyWitch({int? healId, int? killId}) {
    if (healId != null && killId != null) {
      throw StateError('الحكيمة تستعمل دواء واحد برك في الليلة.');
    }
    if (healId != null) {
      if (!healPotionLeft) throw StateError('دواء الشفاء تستعمل قبل.');
      if (!witchVictimIds.contains(healId)) {
        throw StateError('دواء الشفاء ينقذ ضحية الذياب برك.');
      }
      healPotionLeft = false;
      _witchHealId = healId;
    }
    if (killId != null) {
      if (!killPotionLeft) throw StateError('دواء الموت تستعمل قبل.');
      final target = playerById(killId);
      final witch = players.where((p) => p.role == LoupRole.witch).firstOrNull;
      if (!target.alive || target.id == witch?.id) {
        throw StateError('الحكيمة ما تسمّمش روحها ولا لاعب ميت.');
      }
      if (witchVictimIds.contains(killId)) {
        throw StateError('ما تنجّمش تسمّم ضحية الذياب في نفس الليلة.');
      }
      killPotionLeft = false;
      _witchKillId = killId;
    }
  }

  // --- حساب الليلة وسلسلة الموت ---

  /// يحسب نتيجة الليلة ويرجّع الموتى. الصيّاد الميت يبقى في
  /// [pendingHunters] لين يختار طلقتة بـ[hunterShoot].
  List<DeathRecord> resolveNight() {
    _phaseDeaths.clear();
    // الإعداد يوقف هجمة الفريق في أول ليلة فقط؛ ما يبطّلش السمّ،
    // حماية الغفير، ولا محاولة الذئب الوحداني في الليالي اللاحقة.
    final noPackAttack = night == 1 && settings.firstNightNoKill;
    if (!noPackAttack) {
      for (final victim in witchVictimIds) {
        if (victim == _guardTarget || victim == _witchHealId) continue;
        killPlayer(victim, 'الذياب أكلوه');
      }
    }
    if (_curiousSuspect != null &&
        playerById(_curiousSuspect!).role == LoupRole.curious &&
        _curiousSuspect != _guardTarget) {
      killPlayer(_curiousSuspect!, 'الذياب شدّو الفضولية تتجسّس');
    }
    if (_loneVictim != null && _loneVictim != _guardTarget) {
      killPlayer(_loneVictim!, 'الذيب الوحداني قتلو');
    }
    if (_witchKillId != null) {
      killPlayer(_witchKillId!, 'الحكيمة قتلتو بدواء الموت');
    }
    _guardLastTarget = _guardTarget;
    _guardTarget = null;
    _wolfVictim = null;
    _wolfSecondVictim = null;
    _curiousSuspect = null;
    _loneVictim = null;
    _witchHealId = null;
    _witchKillId = null;
    night++;
    return phaseDeaths;
  }

  /// يقتل لاعب ويطبّق سلسلة العشّاق، ويحط الصيّاد في الانتظار.
  void killPlayer(int id, String cause) {
    final player = playerById(id);
    if (!player.alive) return;
    player.alive = false;
    if (player.role.isWolfTeam) _wolfTeamDeathOccurred = true;
    _phaseDeaths.add(DeathRecord(id, cause));
    if (player.role == LoupRole.hunter && !_hunterShot.contains(id)) {
      _pendingHunters.add(id);
    }
    final loverId = player.loverId;
    if (loverId != null && playerById(loverId).alive) {
      killPlayer(loverId, 'مات من الحزن على حبيبو');
    }
  }

  void hunterShoot(int targetId) {
    if (_pendingHunters.isEmpty) return;
    final hunterId = _pendingHunters.first;
    final target = playerById(targetId);
    if (targetId == hunterId || !target.alive) {
      throw StateError('الصيّاد ما ينجّمش يضرب روحو ولا لاعب ميت.');
    }
    _pendingHunters.removeAt(0);
    _hunterShot.add(hunterId);
    killPlayer(targetId, 'آخر طلقة متاع الصيّاد');
  }

  /// الصيّاد يمرّر الطلقة (وقت ما يخلص): يتسجّل "ضرب" بلا ضحية.
  void hunterPass() {
    if (_pendingHunters.isEmpty) return;
    final hunterId = _pendingHunters.removeAt(0);
    _hunterShot.add(hunterId);
  }

  /// يبدا مرحلة موت جديدة (تصويت النهار مثلاً).
  void beginDeathPhase() => _phaseDeaths.clear();

  // --- التصويت والربح ---

  VoteOutcome tallyVote(Map<int, int> counts, {bool isRevote = false}) {
    if (counts.isEmpty || counts.values.every((v) => v == 0)) {
      return const VoteOutcome(noExit: true);
    }
    final maxVotes = counts.values.reduce(max);
    final leaders = counts.entries
        .where((e) => e.value == maxVotes)
        .map((e) => e.key)
        .toList();
    if (leaders.length == 1) {
      final leader = playerById(leaders.single);
      if (leader.alive && leader.role == LoupRole.idiot && !idiotRevealed) {
        idiotRevealed = true;
        return VoteOutcome(exposedIdiotId: leader.id);
      }
      return VoteOutcome(eliminatedId: leaders.single);
    }
    // تعادل: الكبش يخرج كان موجود وحي.
    final sheep =
        alivePlayers.where((p) => p.role == LoupRole.sheep).firstOrNull;
    if (sheep != null) {
      return VoteOutcome(
          eliminatedId: sheep.id, tieIds: leaders, sheepExit: true);
    }
    if (isRevote) {
      // حالة مسدودة: الوحداني مع لاعب آخر وحدهم، وما عادش عندو محاولة
      // قتل، وإعادة التصويت تعاودت تعادل. يخرج الوحداني باش اللعبة ما تدورش.
      final alive = alivePlayers;
      final lone = alive.where((p) => p.role == LoupRole.loneWolf).firstOrNull;
      if (alive.length == 2 && lone != null && !loneWolfCanAttack) {
        return VoteOutcome(eliminatedId: lone.id, tieIds: leaders);
      }
      return VoteOutcome(tieIds: leaders, noExit: true);
    }
    return VoteOutcome(tieIds: leaders);
  }

  /// وزن صوت اللاعب في تصويت النهار: المختار بزوز، الغشيم المنكشف بلا صوت.
  int voteWeight(int id) {
    final p = playerById(id);
    if (!p.alive) return 0;
    if (p.role == LoupRole.mayor) return 2;
    if (p.role == LoupRole.idiot && idiotRevealed) return 0;
    return 1;
  }

  bool canVote(int id) => voteWeight(id) > 0;

  WinKind? checkWin() {
    final alive = alivePlayers;
    if (alive.length == 1 && alive.single.role == LoupRole.loneWolf) {
      return WinKind.loneWolf;
    }
    if (alive.length == 2 &&
        alive[0].loverId == alive[1].id &&
        alive[0].role.team != alive[1].role.team) {
      return WinKind.lovers;
    }
    final wolves = alive.where((p) => p.role.isWolfTeam).length;
    final loneAlive = alive.any((p) => p.role == LoupRole.loneWolf);
    if (wolves == 0 && !loneAlive) return WinKind.village;
    // الوحداني يتحسب مع الباقيين في شرط ربح الذياب.
    if (wolves > 0 && wolves >= alive.length - wolves) return WinKind.wolves;
    return null;
  }

  /// تسلسل كامل للحالة، باش السيرفر يرجّع اللعبة بعد restart.
  Map<String, dynamic> toJson() => {
        'players': [
          for (final p in players)
            {
              'id': p.id,
              'name': p.name,
              'role': p.role.name,
              'alive': p.alive,
              'loverId': p.loverId,
            },
        ],
        'extraCards': [for (final r in extraCards) r.name],
        'composition': composition.toJson(),
        'settings': settings.toJson(),
        'seed': seed,
        'idiotRevealed': idiotRevealed,
        'night': night,
        'healPotionLeft': healPotionLeft,
        'killPotionLeft': killPotionLeft,
        'curiousSuspectUsed': curiousSuspectUsed,
        'wolfTeamDeathOccurred': _wolfTeamDeathOccurred,
        'bigWolfBonusUsed': bigWolfBonusUsed,
        'loneWolfAttackUsed': loneWolfAttackUsed,
        'thiefResolved': _thiefResolved,
        'cupidResolved': _cupidResolved,
        'guardTarget': _guardTarget,
        'guardLastTarget': _guardLastTarget,
        'wolfVictim': _wolfVictim,
        'wolfSecondVictim': _wolfSecondVictim,
        'curiousSuspect': _curiousSuspect,
        'loneVictim': _loneVictim,
        'witchHealId': _witchHealId,
        'witchKillId': _witchKillId,
        'phaseDeaths': [
          for (final d in _phaseDeaths)
            {'playerId': d.playerId, 'cause': d.cause},
        ],
        'pendingHunters': List<int>.from(_pendingHunters),
        'hunterShot': List<int>.from(_hunterShot),
      };

  /// يرجّع لعبة من تسلسل [toJson]. كان شيء ناقص، يرجّع غالط.
  factory LoupGame.fromJson(Map<String, dynamic> json, {Random? random}) {
    LoupRole roleOf(Object? raw) =>
        LoupRole.values.byName(raw is String ? raw : '$raw');
    int? intOf(Object? raw) => raw is num ? raw.toInt() : null;
    final rawPlayers = json['players'];
    if (rawPlayers is! List) throw const FormatException('players ناقصين');
    final players = <LoupPlayer>[
      for (final raw in rawPlayers)
        if (raw is Map)
          LoupPlayer(
            id: intOf(raw['id']) ?? 0,
            name: '${raw['name'] ?? ''}',
            role: roleOf(raw['role']),
          )
            ..alive = raw['alive'] != false
            ..loverId = intOf(raw['loverId']),
    ];
    final seed = intOf(json['seed']);
    final game = LoupGame._(
      players,
      [
        for (final raw in (json['extraCards'] as List? ?? const []))
          roleOf(raw),
      ],
      LoupComposition.fromJson(
        Map<String, dynamic>.from(json['composition'] as Map? ?? const {}),
      ),
      LoupSettings.fromJson(
        Map<String, dynamic>.from(json['settings'] as Map? ?? const {}),
      ),
      seed,
      random ?? (seed == null ? Random() : Random(seed)),
    );
    game
      ..idiotRevealed = json['idiotRevealed'] == true
      ..night = intOf(json['night']) ?? 1
      ..healPotionLeft = json['healPotionLeft'] != false
      ..killPotionLeft = json['killPotionLeft'] != false
      ..curiousSuspectUsed = json['curiousSuspectUsed'] == true
      .._wolfTeamDeathOccurred = json['wolfTeamDeathOccurred'] == true
      ..bigWolfBonusUsed = json['bigWolfBonusUsed'] == true
      ..loneWolfAttackUsed = json['loneWolfAttackUsed'] == true
      .._thiefResolved = json['thiefResolved'] == true
      .._cupidResolved = json['cupidResolved'] == true
      .._guardTarget = intOf(json['guardTarget'])
      .._guardLastTarget = intOf(json['guardLastTarget'])
      .._wolfVictim = intOf(json['wolfVictim'])
      .._wolfSecondVictim = intOf(json['wolfSecondVictim'])
      .._curiousSuspect = intOf(json['curiousSuspect'])
      .._loneVictim = intOf(json['loneVictim'])
      .._witchHealId = intOf(json['witchHealId'])
      .._witchKillId = intOf(json['witchKillId']);
    for (final raw in (json['phaseDeaths'] as List? ?? const [])) {
      if (raw is Map) {
        game._phaseDeaths.add(
          DeathRecord(
            intOf(raw['playerId']) ?? 0,
            '${raw['cause'] ?? ''}',
          ),
        );
      }
    }
    for (final raw in (json['pendingHunters'] as List? ?? const [])) {
      final id = intOf(raw);
      if (id != null) game._pendingHunters.add(id);
    }
    for (final raw in (json['hunterShot'] as List? ?? const [])) {
      final id = intOf(raw);
      if (id != null) game._hunterShot.add(id);
    }
    return game;
  }
}
