import 'dart:math';

final _tok = RegExp(r"[a-z0-9']+");
const _filler = {
  'the', 'a', 'an', 'and', 'or', 'to', 'of', 'in', 'on', 'for', 'with', 'is', 'are', 'you', 'your',
  'my', 'i', 'this', 'that', 'how', 'what', 'why', 'shorts', 'short', 'video', 'reel', 'reels', 'it',
};

Set<String> keywords(String text) => _tok
    .allMatches(text.toLowerCase())
    .map((m) => m.group(0)!)
    .where((w) => w.length > 2 && !_filler.contains(w))
    .toSet();

double jaccard(String a, String b) {
  final x = keywords(a), y = keywords(b);
  if (x.isEmpty || y.isEmpty) return 0;
  return x.intersection(y).length / x.union(y).length;
}

double cosine(List<double> a, List<double> b) {
  if (a.isEmpty || a.length != b.length) return 0;
  var dot = 0.0, na = 0.0, nb = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  if (na == 0 || nb == 0) return 0;
  return dot / (sqrt(na) * sqrt(nb));
}

class OriginalityResult {
  final int score;
  final String verdict;
  final List<SaturationCluster> clusters;
  final List<double> similarities;
  const OriginalityResult(this.score, this.verdict, this.clusters, this.similarities);
}

class SaturationCluster {
  final String theme;
  final List<String> examples;
  const SaturationCluster(this.theme, this.examples);
  int get count => examples.length;
}

/// Originality 0-100. [similarities] are 0..1 similarity of the idea to each existing piece of content.
/// Embedding cosine for related text typically sits in 0.5..0.95, so it's rescaled before scoring.
int originalityScore(List<double> similarities, {bool embeddings = false}) {
  if (similarities.isEmpty) return 85;
  final norm = similarities.map((s) {
    final v = embeddings ? (s - 0.5) / 0.45 : s * 1.6;
    return v.clamp(0.0, 1.0);
  }).toList()
    ..sort((a, b) => b.compareTo(a));
  final maxSim = norm.first;
  final top = norm.take(min(5, norm.length)).toList();
  final avgTop = top.reduce((a, b) => a + b) / top.length;
  final saturated = norm.where((s) => s > 0.6).length / norm.length;
  final penalty = 0.45 * maxSim + 0.35 * avgTop + 0.20 * saturated;
  return (100 * (1 - penalty)).round().clamp(1, 99);
}

String verdictFor(int score) {
  if (score >= 75) return 'Fresh angle - few creators cover this the way you would.';
  if (score >= 50) return 'Somewhat crowded - add a personal twist to stand out.';
  return 'Saturated - many creators post nearly the same thing. Shift the angle.';
}

/// Groups existing titles by their most common shared keyword to show "what everyone is saying".
List<SaturationCluster> clusterTitles(List<String> titles, {int maxClusters = 4}) {
  final byWord = <String, List<String>>{};
  for (final t in titles) {
    for (final w in keywords(t)) {
      byWord.putIfAbsent(w, () => []).add(t);
    }
  }
  final ranked = byWord.entries.where((e) => e.value.length >= 2).toList()
    ..sort((a, b) => b.value.length.compareTo(a.value.length));
  final used = <String>{};
  final clusters = <SaturationCluster>[];
  for (final e in ranked) {
    final fresh = e.value.where((t) => !used.contains(t)).toList();
    if (fresh.length < 2) continue;
    used.addAll(fresh);
    clusters.add(SaturationCluster(e.key, fresh));
    if (clusters.length >= maxClusters) break;
  }
  return clusters;
}

OriginalityResult evaluateOriginality(String idea, List<String> existing, {List<double>? embeddingSims}) {
  final sims = embeddingSims ?? existing.map((t) => jaccard(idea, t)).toList();
  final score = originalityScore(sims, embeddings: embeddingSims != null);
  return OriginalityResult(score, verdictFor(score), clusterTitles(existing), sims);
}
