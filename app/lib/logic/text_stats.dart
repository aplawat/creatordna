import '../core/models.dart';

const _stopwords = {
  'the', 'a', 'an', 'and', 'or', 'but', 'is', 'are', 'was', 'were', 'to', 'of', 'in', 'on', 'for',
  'with', 'at', 'by', 'it', 'this', 'that', 'i', 'you', 'my', 'your', 'me', 'we', 'our', 'be', 'so',
  'just', 'not', 'do', 'if', 'as', 'from', 'have', 'has', 'can', 'will', 'all', 'what', 'how', 'when',
  'its', "it's", 'im', "i'm", 'they', 'he', 'she', 'them', 'more', 'no', 'yes', 'about', 'up', 'out',
};

final _emoji = RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{1F000}-\u{1F2FF}\u{1F900}-\u{1F9FF}]',
    unicode: true);
final _hashtag = RegExp(r'#\w+');
final _word = RegExp(r"[a-zA-Z][a-zA-Z']+");

TextStats analyzeCaptions(List<String> captions) {
  final samples = captions.map((c) => c.trim()).where((c) => c.isNotEmpty).toList();
  if (samples.isEmpty) return const TextStats();

  var words = 0, emojis = 0, questions = 0, exclaims = 0, hashtags = 0;
  final freq = <String, int>{};
  final starters = <String, int>{};

  for (final s in samples) {
    final tokens = _word.allMatches(s.replaceAll(_hashtag, '')).map((m) => m.group(0)!.toLowerCase()).toList();
    words += tokens.length;
    emojis += _emoji.allMatches(s).length;
    hashtags += _hashtag.allMatches(s).length;
    if (s.contains('?')) questions++;
    if (s.contains('!')) exclaims++;
    for (final t in tokens) {
      if (t.length > 2 && !_stopwords.contains(t)) freq[t] = (freq[t] ?? 0) + 1;
    }
    if (tokens.length >= 2) {
      final starter = tokens.take(2).join(' ');
      starters[starter] = (starters[starter] ?? 0) + 1;
    }
  }

  List<String> top(Map<String, int> m, int n, {int minCount = 1}) {
    final entries = m.entries.where((e) => e.value >= minCount).toList()
      ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
    return entries.take(n).map((e) => e.key).toList();
  }

  final n = samples.length;
  return TextStats(
    samples: n,
    avgWords: words / n,
    emojiRate: emojis / n,
    questionRate: questions / n,
    exclaimRate: exclaims / n,
    avgHashtags: hashtags / n,
    topWords: top(freq, 10),
    hookStarters: top(starters, 5, minCount: n >= 4 ? 2 : 1),
  );
}

/// Turns raw stats into human-readable voice traits (works offline, no AI needed).
List<String> describeVoice(TextStats s) {
  if (s.samples == 0) return [];
  final traits = <String>[];
  if (s.avgWords < 15) {
    traits.add('Punchy & short');
  } else if (s.avgWords > 45) {
    traits.add('Storyteller (long-form captions)');
  } else {
    traits.add('Conversational');
  }
  if (s.emojiRate >= 2) traits.add('Emoji-expressive');
  if (s.emojiRate < 0.3) traits.add('Clean, minimal emoji');
  if (s.questionRate >= 0.4) traits.add('Engages with questions');
  if (s.exclaimRate >= 0.5) traits.add('High energy');
  if (s.avgHashtags >= 5) traits.add('Hashtag-heavy');
  if (s.topWords.isNotEmpty) traits.add('Talks about: ${s.topWords.take(3).join(', ')}');
  return traits;
}
