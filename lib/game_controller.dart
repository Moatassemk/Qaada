import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'data/card_history.dart';
import 'data/cards.dart';
import 'models.dart';

enum GamePhase { ready, countdown, playing, turnEnd, gameOver }

enum _TurnAction { correct, skipped, foul }

String _cardId(GameCard card) => '${card.kind.name}|${card.text}';

/// يخزّن الكروت مخلوطة ويرجّع واحد واحد، ويعاود يخلطهم كي يخلصو.
/// الكروت اللي شافوها اللاعبين ما ترجعش كان كي تخلص الكل.
class _Deck {
  _Deck(this._cards, this._random);

  final List<GameCard> _cards;
  final Random _random;
  final List<GameCard> _queue = [];

  bool get hasCards => _cards.isNotEmpty;

  GameCard draw() {
    if (_cards.isEmpty) {
      return const GameCard.charades('ما فماش كروت في الباك هذا');
    }
    if (_queue.isEmpty) _refill();
    final card = _queue.removeLast();
    CardHistory.mark(_cardId(card));
    return card;
  }

  void _refill() {
    final unseen = [
      for (final card in _cards)
        if (!CardHistory.seen.contains(_cardId(card))) card,
    ];
    if (unseen.isEmpty) {
      // كل الكروت تعاودو: نمسحو تاريخ هذا الباك برك ونعاودو.
      CardHistory.forget([for (final card in _cards) _cardId(card)]);
      _queue
        ..clear()
        ..addAll(_cards);
    } else {
      _queue
        ..clear()
        ..addAll(unseen);
    }
    _queue.shuffle(_random);
  }
}

/// منطق اللعبة كامل: الأدوار، المؤقّت، النقاط، والفوز.
class GameController extends ChangeNotifier {
  GameController(
    this.settings, {
    Random? random,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
  })  : _random = random ?? Random(),
        scores = List<int>.filled(settings.teamNames.length, 0),
        secondsLeft = settings.turnSeconds {
    _taboo = _Deck([for (final p in settings.packs) ...p.taboo], _random);
    _charades = _Deck([for (final p in settings.packs) ...p.charades], _random);
    _prepareTurn();
  }

  final GameSettings settings;
  final Random _random;
  final bool soundEnabled;
  final bool hapticsEnabled;
  late final _Deck _taboo;
  late final _Deck _charades;

  /// نقاط كل فريق (ما تنزلش تحت 0).
  final List<int> scores;

  GamePhase phase = GamePhase.ready;
  int currentTeam = 0;
  CardKind turnKind = CardKind.taboo;
  GameCard? currentCard;
  int secondsLeft;
  int turnCorrect = 0;
  int turnSkipped = 0;

  /// كي يقولو اللاعبين كلمة ممنوعة، الفريق الخصم يضغط «قالها!»: −1 لفريق الشارح و+1 للخصم.
  int turnFouls = 0;

  /// سلسلة الإجابات الصحيحة للتشويق، بلا تبديل النقاط.
  int streak = 0;

  /// «على جبينك»: فوّت محدود وتخمين أخير مضاعف.
  int passesLeft = 3;
  bool doubleGuessArmed = false;
  bool get isForehead => settings.packs.any((pack) => pack.id == 'forehead');

  /// عدّ تنازلي 3-2-1 قبل كل دور.
  int countdown = 3;

  /// كم دور تكمّل (باش كل الفرق تلعب نفس العدد).
  int turnsPlayed = 0;

  /// ضغطات الدور الحالي، باش اللاعب ينجم يتراجع على غلطة.
  final List<({_TurnAction action, GameCard card, int points})> _actionHistory = [];

  /// فما ضغطة تنجم تتراجع؟
  bool get canUndo => phase == GamePhase.playing && _actionHistory.isNotEmpty;

  /// رقم الكارت، باش الأنيميشن يعرف يتبدّل.
  int cardSerial = 0;

  /// الفريق اللي ربح (null كان ما ربحش حتّى واحد توّا).
  int? winner;

  /// التحدّي اللي يتعرض للخاسرين في الآخر.
  String dare = '';

  Timer? _timer;
  Timer? _countdownTimer;

  int get teamCount => settings.teamNames.length;
  String get currentTeamName => settings.teamNames[currentTeam];
  int get turnNet => turnCorrect - turnSkipped - turnFouls;

  /// الفريق الحالي وصل للهدف؟
  bool get reachedTarget => scores[currentTeam] >= settings.targetScore;

  /// هذا آخر دور في اللفة (بعدو كل الفرق لعبت نفس العدد)؟
  bool get lastTurnOfCycle => (turnsPlayed + 1) % teamCount == 0;

  void _prepareTurn() {
    phase = GamePhase.ready;
    turnCorrect = 0;
    turnSkipped = 0;
    turnFouls = 0;
    streak = 0;
    passesLeft = 3;
    doubleGuessArmed = false;
    secondsLeft = settings.turnSeconds;
    currentCard = null;
    _actionHistory.clear();
    switch (settings.mode) {
      case ChallengeMode.taboo:
        turnKind = _taboo.hasCards ? CardKind.taboo : CardKind.charades;
      case ChallengeMode.charades:
        turnKind = _charades.hasCards ? CardKind.charades : CardKind.taboo;
      case ChallengeMode.mixed:
        if (!_taboo.hasCards) {
          turnKind = CardKind.charades;
        } else if (!_charades.hasCards) {
          turnKind = CardKind.taboo;
        } else {
          turnKind = _random.nextBool() ? CardKind.taboo : CardKind.charades;
        }
    }
  }

  void _drawCard() {
    var deck = turnKind == CardKind.taboo ? _taboo : _charades;
    if (!deck.hasCards) {
      turnKind = deck == _taboo ? CardKind.charades : CardKind.taboo;
      deck = turnKind == CardKind.taboo ? _taboo : _charades;
    }
    currentCard = deck.draw();
    cardSerial++;
  }

  /// عدّ تنازلي 3-2-1، بعدو يبدا الدور.
  void startCountdown() {
    if (phase != GamePhase.ready) return;
    phase = GamePhase.countdown;
    countdown = 3;
    notifyListeners();
    _countdownTimer?.cancel();
    _countdownTimer =
        Timer.periodic(const Duration(milliseconds: 700), (timer) {
      if (countdown <= 1) {
        timer.cancel();
        startTurn();
        return;
      }
      countdown--;
      _haptic(HapticFeedback.selectionClick);
      _click();
      notifyListeners();
    });
  }

  /// يبدا الدور: يعرض أوّل كارت ويشغّل المؤقّت.
  void startTurn() {
    if (phase != GamePhase.ready && phase != GamePhase.countdown) return;
    _countdownTimer?.cancel();
    phase = GamePhase.playing;
    secondsLeft = settings.turnSeconds;
    _actionHistory.clear();
    _drawCard();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _haptic(HapticFeedback.mediumImpact);
    notifyListeners();
  }

  void _tick() {
    secondsLeft--;
    if (secondsLeft <= 0) {
      secondsLeft = 0;
      endTurn();
      return;
    }
    if (secondsLeft <= 5) {
      _haptic(HapticFeedback.selectionClick);
      _click();
    }
    notifyListeners();
  }

  bool _timerPaused = false;

  /// يوقّف مؤقّت الدور مؤقتاً (مثال: ورقة بلاغ على كارت محلولة).
  void pauseTimer() {
    if (phase != GamePhase.playing || _timerPaused) return;
    _timerPaused = true;
    _timer?.cancel();
  }

  /// يكمّل المؤقّت من وين وقف، كان الدور مازال يتلعب.
  void resumeTimer() {
    if (!_timerPaused) return;
    _timerPaused = false;
    if (phase != GamePhase.playing) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void markCorrect() {
    if (phase != GamePhase.playing) return;
    final points = doubleGuessArmed ? 2 : 1;
    _remember(_TurnAction.correct, points: points);
    turnCorrect += points;
    doubleGuessArmed = false;
    streak++;
    _haptic(HapticFeedback.lightImpact);
    _drawCard();
    notifyListeners();
  }

  void markSkipped() {
    if (phase != GamePhase.playing) return;
    if (isForehead && passesLeft <= 0) return;
    _remember(_TurnAction.skipped);
    if (isForehead) passesLeft--;
    doubleGuessArmed = false;
    streak = 0;
    turnSkipped++;
    _haptic(HapticFeedback.lightImpact);
    _drawCard();
    notifyListeners();
  }

  /// الفريق الخصم سمع كلمة ممنوعة: −1 لفريق الشارح و+1 للخصم، وكارت جديد.
  void markFoul() {
    if (phase != GamePhase.playing) return;
    final card = currentCard;
    if (card == null || card.forbidden.isEmpty) return;
    _remember(_TurnAction.foul);
    turnFouls++;
    final opponent = (currentTeam + 1) % teamCount;
    scores[opponent]++;
    streak = 0;
    doubleGuessArmed = false;
    _haptic(HapticFeedback.heavyImpact);
    _click();
    _drawCard();
    notifyListeners();
  }

  void _remember(_TurnAction action, {int points = 1}) {
    final card = currentCard;
    if (card == null) return;
    _actionHistory.add((action: action, card: card, points: points));
  }

  /// يرجّع آخر ضغطة: الكارت والعدّاد يرجعو كيما كانو.
  void undoLast() {
    if (phase != GamePhase.playing || _actionHistory.isEmpty) return;
    final last = _actionHistory.removeLast();
    switch (last.action) {
      case _TurnAction.correct:
        turnCorrect = max(0, turnCorrect - last.points);
      case _TurnAction.skipped:
        turnSkipped = max(0, turnSkipped - 1);
      case _TurnAction.foul:
        if (turnFouls > 0) {
          turnFouls--;
          final opponent = (currentTeam + 1) % teamCount;
          scores[opponent] = max(0, scores[opponent] - 1);
        }
    }
    streak = 0;
    currentCard = last.card;
    cardSerial++;
    _haptic(HapticFeedback.selectionClick);
    notifyListeners();
  }

  void armDoubleGuess() {
    if (phase != GamePhase.playing || !isForehead) return;
    doubleGuessArmed = !doubleGuessArmed;
    notifyListeners();
  }

  /// يخلّص الدور، يحسب النقاط. الفوز يتقرّر كي كل الفرق تلعب نفس العدد.
  void endTurn() {
    if (phase != GamePhase.playing) return;
    _timer?.cancel();
    _timer = null;
    phase = GamePhase.turnEnd;
    scores[currentTeam] = max(0, scores[currentTeam] + turnNet);
    _haptic(HapticFeedback.heavyImpact);
    _buzz();
    notifyListeners();
  }

  /// بعد شاشة نهاية الدور: يعدّي للفريق الجاي، ولا يوصل للنتيجة النهائية.
  /// الفريق اللي عندو أعلى نقاط في آخر اللفة يربح. التعادل = لفة إضافية.
  void continueAfterTurn() {
    if (phase != GamePhase.turnEnd) return;
    turnsPlayed++;
    if (turnsPlayed % teamCount == 0) {
      final top = scores.reduce(max);
      final leaders = [
        for (var i = 0; i < teamCount; i++)
          if (scores[i] == top) i,
      ];
      if (top >= settings.targetScore && leaders.length == 1) {
        winner = leaders.single;
        dare = _randomDare();
        phase = GamePhase.gameOver;
        _buzz();
        notifyListeners();
        return;
      }
    }
    currentTeam = (currentTeam + 1) % teamCount;
    _prepareTurn();
    notifyListeners();
  }

  void rerollDare() {
    dare = _randomDare();
    notifyListeners();
  }

  String _randomDare() => dares[_random.nextInt(dares.length)];

  /// الاهتزاز ما لازمش يوقّف اللعبة كان الجهاز ما يدعمهوش.
  void _haptic(Future<void> Function() feedback) {
    if (!hapticsEnabled) return;
    feedback().catchError((Object _) {});
  }

  /// صوت النظام الجاهز. يتبع إعدادات الصوت في التطبيق.
  void _click() {
    if (!soundEnabled) return;
    SystemSound.play(SystemSoundType.click).catchError((Object _) {});
  }

  /// 3 نقرات متتالية كي يخلص الوقت.
  void _buzz() {
    for (var i = 0; i < 3; i++) {
      Future<void>.delayed(Duration(milliseconds: 180 * i), _click);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }
}
