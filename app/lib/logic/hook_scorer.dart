import '../core/models.dart';

final _number = RegExp(r'\d');
const _curiosity = [
  'secret', 'nobody', 'stop', 'mistake', 'why', 'how', 'never', 'truth', 'actually', 'before',
  'wish', 'unpopular', 'hack', 'wrong', 'finally', 'tried', 'real', 'hidden', 'instead', 'worst', 'best',
];
const _vague = ['things', 'stuff', 'some', 'very', 'really', 'amazing', 'awesome', 'tips'];

/// Offline heuristic hook score (0-100) with coaching notes. AI can refine but this always works.
HookOption scoreHook(String hook, {List<String> creatorStarters = const []}) {
  final text = hook.trim();
  final lower = text.toLowerCase();
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  var score = 50;
  final notes = <String>[];

  if (words.isEmpty) return const HookOption('', 0, ['Empty hook']);

  if (words.length <= 12) {
    score += 12;
  } else if (words.length > 20) {
    score -= 15;
    notes.add('Too long - aim for under 12 words (first 2 seconds).');
  }
  if (_number.hasMatch(text)) {
    score += 8;
  } else {
    notes.add('Add a number or specific detail.');
  }
  if (_curiosity.any((w) => lower.contains(w))) {
    score += 10;
  } else {
    notes.add('Add tension/curiosity (mistake, secret, nobody tells you...).');
  }
  if (RegExp(r'\b(you|your)\b').hasMatch(lower)) {
    score += 6;
  } else {
    notes.add('Speak to the viewer ("you").');
  }
  if (RegExp(r'\b(i|my|me)\b').hasMatch(lower)) score += 5;
  if (text.endsWith('?')) score += 4;
  final lowerWords = lower.split(RegExp('[^a-z]+')).toSet();
  final vague = _vague.where(lowerWords.contains).toList();
  final vagueHits = vague.length;
  if (vagueHits > 0) {
    score -= 6 * vagueHits;
    notes.add('Replace vague words (${vague.join(', ')}).');
  }
  if (creatorStarters.any((s) => s.isNotEmpty && lower.startsWith(s))) {
    score += 5;
    notes.add('Matches a hook pattern that works for you.');
  }
  return HookOption(text, score.clamp(1, 99), notes);
}
