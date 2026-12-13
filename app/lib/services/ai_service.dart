import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../core/models.dart';
import '../logic/captions.dart';
import '../logic/hook_scorer.dart';
import '../logic/json_extract.dart';
import '../logic/prompts.dart';
import 'demo_ai.dart';

const _uuid = Uuid();

class AiException implements Exception {
  final String message;
  AiException(this.message);
  @override
  String toString() => message;
}

class Angle {
  final String title;
  final String how;
  const Angle(this.title, this.how);
}

abstract class AiClient {
  Future<CreatorDna> buildDna(CreatorDna draft);
  Future<List<Idea>> generateIdeas(CreatorDna dna, {int count = 5, String brainDump = '', List<String> avoid = const []});
  Future<List<Angle>> angleShifts(CreatorDna dna, String idea, List<String> saturated);
  Future<Script> writeScript(CreatorDna dna, String idea, {String platform = 'Instagram Reels', int seconds = 30, String ideaId = ''});
  Future<String> rewrite(CreatorDna dna, String text, String instruction);
  Future<List<CaptionSegment>> transcribe(Uint8List audio, String mime);
  /// Returns null when embeddings are unavailable (falls back to keyword similarity).
  Future<List<List<double>>?> embed(List<String> texts);
}

/// Talks to the CreatorDNA Cloudflare Worker, which holds the Gemini API key server-side.
class ProxyAiClient implements AiClient {
  ProxyAiClient(this.baseUrl, this.appKey, {http.Client? client}) : _http = client ?? http.Client();

  final String baseUrl;
  final String appKey;
  final http.Client _http;

  Map<String, String> get _headers => {'Content-Type': 'application/json', 'X-App-Key': appKey};

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');
    final res = await _http.post(uri, headers: _headers, body: jsonEncode(body)).timeout(const Duration(seconds: 90));
    if (res.statusCode == 429) throw AiException('AI is busy (free quota reached). Try again in a minute.');
    if (res.statusCode >= 400) throw AiException('AI request failed (${res.statusCode}).');
    return Map<String, dynamic>.from(jsonDecode(res.body));
  }

  Future<dynamic> _generate(String prompt) async {
    final r = await _post('/v1/generate', {'system': systemPrompt, 'prompt': prompt, 'json': true});
    return extractJson(r['text'] as String);
  }

  @override
  Future<CreatorDna> buildDna(CreatorDna draft) async {
    final j = await _generate(dnaPrompt(draft)) as Map;
    return draft.copyWith(
      voiceTraits: stringList(j['voiceTraits']),
      hookPatterns: stringList(j['hookPatterns']),
      pillars: stringList(j['pillars']),
      differentiator: (j['differentiator'] ?? '').toString(),
      signatureIdeas: stringList(j['signatureIdeas']),
    );
  }

  @override
  Future<List<Idea>> generateIdeas(CreatorDna dna, {int count = 5, String brainDump = '', List<String> avoid = const []}) async {
    final j = await _generate(ideasPrompt(dna, count, brainDump: brainDump, avoidTitles: avoid)) as Map;
    return (j['ideas'] as List? ?? const []).map((e) {
      final m = Map<String, dynamic>.from(e);
      return Idea(
        id: _uuid.v4(),
        title: (m['title'] ?? '').toString(),
        hook: (m['hook'] ?? '').toString(),
        format: (m['format'] ?? 'Talking head').toString(),
        pillar: (m['pillar'] ?? '').toString(),
        whyYou: (m['whyYou'] ?? '').toString(),
        effort: (m['effort'] ?? 'Medium').toString(),
      );
    }).where((i) => i.title.isNotEmpty).toList();
  }

  @override
  Future<List<Angle>> angleShifts(CreatorDna dna, String idea, List<String> saturated) async {
    final j = await _generate(anglesPrompt(dna, idea, saturated)) as Map;
    return (j['angles'] as List? ?? const [])
        .map((e) => Angle((e['title'] ?? '').toString(), (e['how'] ?? '').toString()))
        .toList();
  }

  @override
  Future<Script> writeScript(CreatorDna dna, String idea, {String platform = 'Instagram Reels', int seconds = 30, String ideaId = ''}) async {
    final j = await _generate(scriptPrompt(dna, idea, platform, seconds)) as Map;
    final hooks = stringList(j['hooks'])
        .map((h) => scoreHook(h, creatorStarters: dna.stats.hookStarters))
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return Script(
      id: _uuid.v4(),
      ideaId: ideaId,
      title: idea,
      platform: platform,
      hooks: hooks,
      body: (j['body'] ?? '').toString(),
      cta: (j['cta'] ?? '').toString(),
      shotList: stringList(j['shotList']),
      caption: (j['caption'] ?? '').toString(),
      hashtags: stringList(j['hashtags']).map((h) => h.replaceAll('#', '')).toList(),
    );
  }

  @override
  Future<String> rewrite(CreatorDna dna, String text, String instruction) async {
    final j = await _generate(rewritePrompt(dna, text, instruction)) as Map;
    return (j['text'] ?? text).toString();
  }

  @override
  Future<List<CaptionSegment>> transcribe(Uint8List audio, String mime) async {
    final r = await _post('/v1/transcribe', {'audioBase64': base64Encode(audio), 'mime': mime, 'prompt': transcribePrompt});
    final j = extractJson(r['text'] as String);
    final list = j is Map ? (j['segments'] as List? ?? const []) : j as List;
    return segmentsFromJson(list);
  }

  @override
  Future<List<List<double>>?> embed(List<String> texts) async {
    try {
      final r = await _post('/v1/embed', {'texts': texts});
      return (r['embeddings'] as List).map((v) => (v as List).map((x) => (x as num).toDouble()).toList()).toList();
    } catch (_) {
      return null;
    }
  }
}

AiClient createAiClient({required String proxyUrl, required String appKey}) =>
    proxyUrl.isEmpty ? DemoAiClient() : ProxyAiClient(proxyUrl, appKey);
