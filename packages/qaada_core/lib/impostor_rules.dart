/// توقيت التصويت في «شكون ما يعرفش؟».
enum VoteTiming {
  afterEachRound('afterEachRound', 'بعد كل جولة'),
  manual('manual', 'وقت ما نحبّو'),
  none('none', 'من غير تصويت');

  const VoteTiming(this.wireName, this.label);

  final String wireName;
  final String label;

  static VoteTiming fromWire(Object? value) => values.firstWhere(
        (timing) => timing.wireName == value,
        orElse: () => VoteTiming.afterEachRound,
      );
}

/// يوحّد كتابة التخمين العربي للمقارنة: همزات، ة/ه، ى/ي،
/// التشكيل، التطويل والمسافات الزايدة.
String normalizeImpostorGuess(String text) => text
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ئ', 'ي')
    .replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp(r'[^\w\u0600-\u06FF]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim()
    .split(' ')
    .map((word) =>
        word.length > 3 && word.startsWith('ال') ? word.substring(2) : word)
    .join(' ');

bool impostorGuessMatches(String guess, String secret) {
  final normalizedGuess = normalizeImpostorGuess(guess);
  return normalizedGuess.isNotEmpty &&
      normalizedGuess == normalizeImpostorGuess(secret);
}

/// نتيجة فرز تصويت واحد.
class VoteResolution<T> {
  const VoteResolution({
    required this.tally,
    required this.top,
    required this.tied,
  });

  final Map<T, int> tally;

  /// صاحب أعلى عدد أصوات كان ما فماش تعادل، وإلا null.
  final T? top;
  final bool tied;
}

VoteResolution<T> resolveVotes<T>(Iterable<T> targets) {
  final tally = <T, int>{};
  for (final target in targets) {
    tally[target] = (tally[target] ?? 0) + 1;
  }
  var best = 0;
  T? top;
  var tied = false;
  tally.forEach((target, count) {
    if (count > best) {
      best = count;
      top = target;
      tied = false;
    } else if (count == best) {
      tied = true;
    }
  });
  return VoteResolution(
    tally: tally,
    top: tied ? null : top,
    tied: tied || tally.isEmpty,
  );
}
