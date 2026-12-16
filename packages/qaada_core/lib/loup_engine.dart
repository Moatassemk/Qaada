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
      };

  /// اسم وظيفي قصير: يتزاد كان يضيف معنى (الشوّافة والحكيمة)، وما يتكرّرش.
  String get jobTitle => switch (this) {
        LoupRole.seer => 'كاشفة الأدوار',
        LoupRole.witch => 'صاحبة الدوا',
        _ => '',
      };

  LoupTeam get team => switch (this) {
        LoupRole.wolf || LoupRole.bigWolf => LoupTeam.wolves,
        LoupRole.loneWolf => LoupTeam.independent,
        LoupRole.thief => LoupTeam.village,
        _ => LoupTeam.village,
      };

  String get teamTitle => switch (team) {
        LoupTeam.village => 'أهل الحومة',
        LoupTeam.wolves => 'الذياب',
        LoupTeam.independent => 'الذيب الوحداني',
      };

  String get tagline => switch (this) {
        LoupRole.neighbor => 'عقلك هو سلاحك',
        LoupRole.seer => 'تشوف الحقيقة',
        LoupRole.witch => 'تنقذ ولا تقتل',
        LoupRole.hunter => 'آخر طلقة ما تضيعش',
        LoupRole.cupid => 'تجمع القلوب',
        LoupRole.guard => 'يحمي الحومة بالليل',
        LoupRole.curious => 'عينها مفتوحة خفية',
        LoupRole.sheep => 'يخرج وقت التعادل',
        LoupRole.wolf => 'ياكل بالليل ويتخبّى بالنهار',
        LoupRole.bigWolf => 'ضحية زايدة كل ليلة',
        LoupRole.thief => 'يختار دورو في أول ليلة',
        LoupRole.loneWolf => 'يذبح ذياب ويبقى وحدو',
      };

  /// شرح للاعب بالدارجة: جملة واحدة لكل دور، بلا ملاحظات تطوير.
  String get ability => switch (this) {
        LoupRole.neighbor =>
          'ما عندكش قدرة خاصة. سلاحك عينك ووذنك وصوتك في النقاش والتصويت.',
        LoupRole.seer =>
          'كل ليلة تختار لاعب وتعرف دورو الحقيقي. خبّي المعلومة وقولها بذكاء.',
        LoupRole.witch =>
          'كل ليلة تعرف شكون ضحية الذياب وتنجّم تنقذو ولا تقتل لاعب بدواء الموت ولا تمرّر. كل دواء يتستعمل مرة وحدة في اللعبة، وتنجّم تستعمل الزوز في نفس الليلة.',
        LoupRole.hunter =>
          'كان متّ (بالليل ولا بالتصويت ولا بسمّ ولا من الحزن على عشيقك)، قبل ما تخرج تضرب آخر طلقة وتقتل لاعب معاك ولا تمرّر.',
        LoupRole.cupid =>
          'في الليلة الأولى تختار زوز لاعبين يوليو عشّاق. كان مات واحد فيهم يموت الثاني فوراً من الحزن. كان جاو من فريقين مختلفين وولاو آخر زوز أحياء يربحو مع بعضهم.',
        LoupRole.guard =>
          'كل ليلة تحمي لاعب من هجوم الذياب، وتنجّم تحمي روحك. ما تحميش نفس اللاعب ليلتين ورا بعضهم.',
        LoupRole.curious =>
          'في الليلة تفيق خفية بين الذياب وتشوف وجوههم وقت يختارو الضحية. الذياب عندهم محاولة وحدة طول اللعبة يخمّنو شكون الفضولية: كان نجحو تموت في آخر الليل، وكان غلطو تضيع المحاولة.',
        LoupRole.sheep =>
          'كان تعادل التصويت تخرج إنت في بلاصة المتعادلين، وما يصوّتش حد من الذين تعادلو.',
        LoupRole.wolf =>
          'كل ليلة تتفيّق مع الذياب وتختارو ضحية بصمت. بالنهار تخلّط روحك مع أهل الحومة.',
        LoupRole.bigWolf =>
          'كيما الذيب، وزيادة ينجّم يختار ضحية ثانية كل ليلة ما دام حتى ذيب من الذياب ما ماتش. الضحية الثانية تتوقف زادة بالغفير ولا بدواء الشفاء.',
        LoupRole.thief =>
          'تبدا جار عادي من أهل الحومة. في الليلة الأولى تشوف كارتين زايدين وتنجّم تبدّل دورك بواحد فيهم: تاخذ دوره وفريقو وقدرتو كاملة. كان الزوز كروت ذياب لازم تاخذ واحد فيهم.',
        LoupRole.loneWolf =>
          'يتفيّق مع الذياب ويعرفهم. مرة كل ليلتين ينجّم بدل ضحية أهل الحومة يذبح ذيب منهم. يربح كان بقى آخر لاعب حي وحدو، وما يربحش مع الذياب.',
      };

  String get wakeInfo => switch (this) {
        LoupRole.neighbor => 'ما تتفيّقش بالليل',
        LoupRole.seer => 'كل ليلة',
        LoupRole.witch => 'كل ليلة، آخر وحدة',
        LoupRole.hunter => 'وقت تموت برك',
        LoupRole.cupid => 'الليلة الأولى برك',
        LoupRole.guard => 'كل ليلة، أول واحد',
        LoupRole.curious => 'خفية وقت دور الذياب',
        LoupRole.sheep => 'ما تتفيّقش بالليل',
        LoupRole.wolf => 'كل ليلة مع الذياب',
        LoupRole.bigWolf => 'كل ليلة مع الذياب',
        LoupRole.thief => 'الليلة الأولى برك',
        LoupRole.loneWolf => 'مع الذياب، وبعد مرة كل ليلتين',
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

/// الاقتراح التلقائي حسب عدد اللاعبين (القسم 11 من الوثيقة).
/// الأعداد الفردية بين الصفوف تتكمّل بجار زايد.
LoupComposition suggestedComposition(int playerCount) {
  const base8 = {
    LoupRole.seer,
    LoupRole.witch,
    LoupRole.hunter,
    LoupRole.cupid,
  };
  const base10 = {...base8, LoupRole.guard};
  const base12 = {...base10, LoupRole.curious, LoupRole.sheep};
  return switch (playerCount) {
    <= 7 => const LoupComposition(
        wolves: 1, specials: {LoupRole.seer, LoupRole.witch}),
    8 || 9 => const LoupComposition(wolves: 2, specials: base8),
    10 ||
    11 =>
      const LoupComposition(wolves: 2, specials: {...base10, LoupRole.bigWolf}),
    12 ||
    13 =>
      const LoupComposition(wolves: 2, specials: {...base12, LoupRole.bigWolf}),
    14 || 15 || 16 || 17 => const LoupComposition(
        wolves: 3, specials: {...base12, LoupRole.bigWolf, LoupRole.thief}),
    _ => const LoupComposition(wolves: 3, specials: {
        ...base12,
        LoupRole.bigWolf,
        LoupRole.thief,
        LoupRole.loneWolf
      }),
  };
}

/// التثبّت من التركيبة (القسم 12): أخطاء تمنع البداية، وتنبيهات ما تمنعش.
({List<String> errors, List<String> warnings}) validateComposition(
    int playerCount, LoupComposition c) {
  final errors = <String>[];
  final warnings = <String>[];
  final hasWolf = c.wolves > 0 || c.specials.contains(LoupRole.bigWolf);
  if (!hasWolf) {
    errors.add('لازم ذيب واحد على الأقل، وإلا ما فماش لعبة.');
  }
  if (c.selectedCount > playerCount) {
    errors.add(
        'الأدوار المختارة (${c.selectedCount}) أكثر من اللاعبين ($playerCount). نقص أدوار ولا زيد لاعبين.');
  }
  if (c.specials.contains(LoupRole.loneWolf) &&
      c.wolves == 0 &&
      !c.specials.contains(LoupRole.bigWolf)) {
    warnings.add('الذيب الوحداني من غير ذياب آخرين: يلعب وحدو ضد الكل.');
  }
  if (c.specials.contains(LoupRole.bigWolf) && c.wolves == 0) {
    warnings.add('كبير الذياب من غير ذيب آخر: يقتل ضحيتين كل ليلة وحدو.');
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
  });

  final int? eliminatedId;
  final List<int> tieIds;
  final bool sheepExit;
  final bool noExit;
}

class LoupGame {
  LoupGame._(this.players, this.extraCards, this.composition, this.settings,
      this._random);

  factory LoupGame.start({
    required List<String> names,
    required LoupComposition composition,
    required LoupSettings settings,
    Random? random,
  }) {
    final rng = random ?? Random();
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
    return LoupGame._(players, extra, composition, settings, rng);
  }

  final List<LoupPlayer> players;
  final List<LoupRole> extraCards;
  final LoupComposition composition;
  final LoupSettings settings;
  final Random _random;

  int night = 1;
  bool healPotionLeft = true;
  bool killPotionLeft = true;
  bool curiousSuspectUsed = false;
  bool _wolfTeamDeathOccurred = false;
  bool _thiefResolved = false;
  bool _cupidResolved = false;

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

  /// ضحية ثانية لكبير الذياب: تتواصل لين يموت أول ذيب من فريقو.
  bool get bigWolfSecondVictimActive =>
      roleAlive(LoupRole.bigWolf) && !_wolfTeamDeathOccurred;

  /// الفريق اللي يكسبو الذياب غير الأحياء: الذياب (بلا الوحداني).
  int get _packAlive =>
      alivePlayers.where((p) => p.role.isWolfTeam).length;

  /// الذياب يربحو كي يولو بعدد الباقيين الأحياء أو أكثر (الوحداني
  /// يتحسب مع الباقيين، موش مع الذياب).
  bool get wolfMajorityReached {
    final pack = _packAlive;
    return pack > 0 && pack >= alivePlayers.length - pack;
  }

  /// كان آخر زوز أحياء عشّاق من فريقين مختلفين، ربحو حتى لو كانو
  /// الذياب كانو بش يربحو.
  bool get loversAloneWin {
    final alive = alivePlayers;
    return alive.length == 2 &&
        alive[0].loverId == alive[1].id &&
        alive[0].role.team != alive[1].role.team;
  }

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
          'اللي لعب كي جار يكشف كارتين زايدين: بدّل ولا كمّل جار.',
          present: _roleInGame(LoupRole.thief),
          alive: roleAlive(LoupRole.thief));
      add(NightStepKind.cupid, LoupRole.cupid,
          'اللي دورو الخطّابة يفتح عينيه ويختار عاشقين.',
          present: _roleInGame(LoupRole.cupid),
          alive: roleAlive(LoupRole.cupid));
      add(NightStepKind.loversMeet, null,
          'العشّاق يفتحو عيونهم ويتعرفو على بعضهم.',
          present: _roleInGame(LoupRole.cupid),
          alive: players.any((p) => p.alive && p.loverId != null));
    }
    add(NightStepKind.guard, LoupRole.guard,
        'اللي دورو الغفير يفتح عينيه ويختار لاعب يحميه.',
        present: _roleInGame(LoupRole.guard), alive: roleAlive(LoupRole.guard));
    add(NightStepKind.wolves, LoupRole.wolf,
        'الذياب يفتحو عيونهم ويختارو ضحية.',
        present: true,
        alive: wolfTeamAlive().isNotEmpty || roleAlive(LoupRole.loneWolf));
    if (night.isEven) {
      add(NightStepKind.loneWolf, LoupRole.loneWolf,
          'اللي دورو الذيب الوحداني: ياكل ذيب ولا يمرّر.',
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
    final picked = extraCards[extraIndex];
    // كان بدّل بالذيب: فريقو يولي الذياب، والضحية الليلية تولي مع الذياب.
    // كان بدّل توسط: القرعة تختار ضحية الذياب اللي كانت باش تكون هو.
    if (picked.isWolfTeam) {
      _wolfVictim = thief.id;
    } else if (_wolfVictim == thief.id) {
      final candidates = players
          .where((p) => p.alive && p.id != thief.id && !p.role.isWolfTeam)
          .toList();
      _wolfVictim = candidates.isEmpty
          ? null
          : candidates[_random.nextInt(candidates.length)].id;
    }
    thief.role = picked;
  }

  void applyCupid(int a, int b) {
    if (_cupidResolved) return;
    _cupidResolved = true;
    if (a == b) throw StateError('العاشقين لازم يكونو زوز لاعبين مختلفين.');
    playerById(a).loverId = b;
    playerById(b).loverId = a;
  }

  void applyGuard(int id) {
    if (id == _guardLastTarget) {
      throw StateError('الغفير ما ينجّمش يحمي نفس الواحد ليلتين ورا بعضهم.');
    }
    _guardTarget = id;
  }

  void applyWolves(
      {int? victimId, int? secondVictimId, int? curiousSuspectId}) {
    _wolfVictim = victimId;
    _wolfSecondVictim = bigWolfSecondVictimActive ? secondVictimId : null;
    if (curiousSuspectId != null && !curiousSuspectUsed) {
      curiousSuspectUsed = true;
      _curiousSuspect = curiousSuspectId;
    }
  }

  void applyLoneWolf(int? targetId) {
    if (targetId != null && !playerById(targetId).role.isWolfTeam) {
      throw StateError('الذيب الوحداني يقتل ذيب برك.');
    }
    _loneVictim = targetId;
  }

  LoupRole applySeer(int id) => playerById(id).role;

  /// ضحايا الذياب اللي تشوفهم الحكيمة (قبل حساب الحماية).
  /// هدف الغفير أمس (باش الغرفة ترفض التكرار قبل ما تضيع الخطوة).
  int? get guardLastTarget => _guardLastTarget;

  List<int> get witchVictimIds => [
        if (_wolfVictim != null) _wolfVictim!,
        if (_wolfSecondVictim != null) _wolfSecondVictim!,
      ];

  /// للواجهة: ضحية الذياب الأولى المحسوبة هالليلة (باش الحرامي اللي
  /// بدّل بذيب يتعوّض بضحية أخرى).
  int? get wolfVictimId => _wolfVictim;
  int? get wolfSecondVictimId => _wolfSecondVictim;
  int? get curiousSuspectId => _curiousSuspect;

  void applyWitch({int? healId, int? killId}) {
    if (healId != null) {
      if (!healPotionLeft) throw StateError('دواء الشفاء تستعمل قبل.');
      healPotionLeft = false;
      _witchHealId = healId;
    }
    if (killId != null) {
      if (!killPotionLeft) throw StateError('دواء الموت تستعمل قبل.');
      killPotionLeft = false;
      _witchKillId = killId;
    }
  }

  // --- حساب الليلة وسلسلة الموت ---

  /// يحسب نتيجة الليلة ويرجّع الموتى. الصيّاد الميت يبقى في
  /// [pendingHunters] لين يختار طلقتة بـ[hunterShoot].
  List<DeathRecord> resolveNight() {
    _phaseDeaths.clear();
    final noKill = night == 1 && settings.firstNightNoKill;
    if (!noKill) {
      for (final victim in witchVictimIds) {
        if (victim == _guardTarget || victim == _witchHealId) continue;
        killPlayer(victim, 'الذياب أكلوه');
      }
      if (_curiousSuspect != null &&
          playerById(_curiousSuspect!).role == LoupRole.curious) {
        killPlayer(_curiousSuspect!, 'الذياب شدّو الفضولية تتجسّس');
      }
      if (_loneVictim != null) {
        killPlayer(_loneVictim!, 'الذيب الوحداني قتلو');
      }
      if (_witchKillId != null) {
        killPlayer(_witchKillId!, 'الحكيمة قتلتو بدواء الموت');
      }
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
    final hunterId = _pendingHunters.removeAt(0);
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
    if (leaders.length == 1) return VoteOutcome(eliminatedId: leaders.single);
    // تعادل: الكبش يخرج كان موجود وحي.
    final sheep =
        alivePlayers.where((p) => p.role == LoupRole.sheep).firstOrNull;
    if (sheep != null) {
      return VoteOutcome(
          eliminatedId: sheep.id, tieIds: leaders, sheepExit: true);
    }
    if (isRevote) return VoteOutcome(tieIds: leaders, noExit: true);
    return VoteOutcome(tieIds: leaders);
  }

  WinKind? checkWin() {
    final alive = alivePlayers;
    if (alive.length == 1 && alive.single.role == LoupRole.loneWolf) {
      return WinKind.loneWolf;
    }
    // العشّاق آخر زوز: يربحو قبل حقّ الذياب في أغلبية.
    if (loversAloneWin) return WinKind.lovers;
    if (wolfMajorityReached) return WinKind.wolves;
    final loneAlive = alive.any((p) => p.role == LoupRole.loneWolf);
    if (_packAlive == 0 && !loneAlive) return WinKind.village;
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
        'night': night,
        'healPotionLeft': healPotionLeft,
        'killPotionLeft': killPotionLeft,
        'curiousSuspectUsed': curiousSuspectUsed,
        'wolfTeamDeathOccurred': _wolfTeamDeathOccurred,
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
      random ?? Random(),
    );
    game
      ..night = intOf(json['night']) ?? 1
      ..healPotionLeft = json['healPotionLeft'] != false
      ..killPotionLeft = json['killPotionLeft'] != false
      ..curiousSuspectUsed = json['curiousSuspectUsed'] == true
      .._wolfTeamDeathOccurred = json['wolfTeamDeathOccurred'] == true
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
