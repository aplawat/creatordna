import 'dart:convert';

class TextStats {
  final int samples;
  final double avgWords;
  final double emojiRate;
  final double questionRate;
  final double exclaimRate;
  final double avgHashtags;
  final List<String> topWords;
  final List<String> hookStarters;

  const TextStats({
    this.samples = 0,
    this.avgWords = 0,
    this.emojiRate = 0,
    this.questionRate = 0,
    this.exclaimRate = 0,
    this.avgHashtags = 0,
    this.topWords = const [],
    this.hookStarters = const [],
  });

  Map<String, dynamic> toJson() => {
        'samples': samples,
        'avgWords': avgWords,
        'emojiRate': emojiRate,
        'questionRate': questionRate,
        'exclaimRate': exclaimRate,
        'avgHashtags': avgHashtags,
        'topWords': topWords,
        'hookStarters': hookStarters,
      };

  factory TextStats.fromJson(Map<String, dynamic> j) => TextStats(
        samples: j['samples'] ?? 0,
        avgWords: (j['avgWords'] ?? 0).toDouble(),
        emojiRate: (j['emojiRate'] ?? 0).toDouble(),
        questionRate: (j['questionRate'] ?? 0).toDouble(),
        exclaimRate: (j['exclaimRate'] ?? 0).toDouble(),
        avgHashtags: (j['avgHashtags'] ?? 0).toDouble(),
        topWords: List<String>.from(j['topWords'] ?? const []),
        hookStarters: List<String>.from(j['hookStarters'] ?? const []),
      );
}

class CreatorDna {
  final String name;
  final String niche;
  final String audience;
  final String goal;
  final List<String> voiceTraits;
  final List<String> hookPatterns;
  final List<String> pillars;
  final List<String> avoid;
  final String differentiator;
  final List<String> signatureIdeas;
  final TextStats stats;
  final List<String> sampleCaptions;
  final String youtubeHandle;
  final DateTime updatedAt;

  CreatorDna({
    required this.name,
    required this.niche,
    this.audience = '',
    this.goal = 'Grow audience',
    this.voiceTraits = const [],
    this.hookPatterns = const [],
    this.pillars = const [],
    this.avoid = const [],
    this.differentiator = '',
    this.signatureIdeas = const [],
    this.stats = const TextStats(),
    this.sampleCaptions = const [],
    this.youtubeHandle = '',
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  CreatorDna copyWith({
    String? name,
    String? niche,
    String? audience,
    String? goal,
    List<String>? voiceTraits,
    List<String>? hookPatterns,
    List<String>? pillars,
    List<String>? avoid,
    String? differentiator,
    List<String>? signatureIdeas,
    TextStats? stats,
    List<String>? sampleCaptions,
    String? youtubeHandle,
  }) =>
      CreatorDna(
        name: name ?? this.name,
        niche: niche ?? this.niche,
        audience: audience ?? this.audience,
        goal: goal ?? this.goal,
        voiceTraits: voiceTraits ?? this.voiceTraits,
        hookPatterns: hookPatterns ?? this.hookPatterns,
        pillars: pillars ?? this.pillars,
        avoid: avoid ?? this.avoid,
        differentiator: differentiator ?? this.differentiator,
        signatureIdeas: signatureIdeas ?? this.signatureIdeas,
        stats: stats ?? this.stats,
        sampleCaptions: sampleCaptions ?? this.sampleCaptions,
        youtubeHandle: youtubeHandle ?? this.youtubeHandle,
      );

  String toPromptContext() => '''
Creator: $name
Niche: $niche
Audience: $audience
Goal: $goal
Voice traits: ${voiceTraits.join(', ')}
Hook patterns that work for them: ${hookPatterns.join(' | ')}
Content pillars: ${pillars.join(', ')}
Never do: ${avoid.join(', ')}
What makes them different: $differentiator
Example captions: ${sampleCaptions.take(5).join(' /// ')}
''';

  Map<String, dynamic> toJson() => {
        'name': name,
        'niche': niche,
        'audience': audience,
        'goal': goal,
        'voiceTraits': voiceTraits,
        'hookPatterns': hookPatterns,
        'pillars': pillars,
        'avoid': avoid,
        'differentiator': differentiator,
        'signatureIdeas': signatureIdeas,
        'stats': stats.toJson(),
        'sampleCaptions': sampleCaptions,
        'youtubeHandle': youtubeHandle,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory CreatorDna.fromJson(Map<String, dynamic> j) => CreatorDna(
        name: j['name'] ?? '',
        niche: j['niche'] ?? '',
        audience: j['audience'] ?? '',
        goal: j['goal'] ?? 'Grow audience',
        voiceTraits: List<String>.from(j['voiceTraits'] ?? const []),
        hookPatterns: List<String>.from(j['hookPatterns'] ?? const []),
        pillars: List<String>.from(j['pillars'] ?? const []),
        avoid: List<String>.from(j['avoid'] ?? const []),
        differentiator: j['differentiator'] ?? '',
        signatureIdeas: List<String>.from(j['signatureIdeas'] ?? const []),
        stats: TextStats.fromJson(Map<String, dynamic>.from(j['stats'] ?? {})),
        sampleCaptions: List<String>.from(j['sampleCaptions'] ?? const []),
        youtubeHandle: j['youtubeHandle'] ?? '',
        updatedAt: DateTime.tryParse(j['updatedAt'] ?? ''),
      );
}

class Idea {
  final String id;
  final String title;
  final String hook;
  final String format;
  final String whyYou;
  final String pillar;
  final String effort;
  final int? originality;
  final bool saved;
  final DateTime createdAt;

  Idea({
    required this.id,
    required this.title,
    this.hook = '',
    this.format = 'Talking head',
    this.whyYou = '',
    this.pillar = '',
    this.effort = 'Medium',
    this.originality,
    this.saved = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Idea copyWith({int? originality, bool? saved, String? title, String? hook}) => Idea(
        id: id,
        title: title ?? this.title,
        hook: hook ?? this.hook,
        format: format,
        whyYou: whyYou,
        pillar: pillar,
        effort: effort,
        originality: originality ?? this.originality,
        saved: saved ?? this.saved,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hook': hook,
        'format': format,
        'whyYou': whyYou,
        'pillar': pillar,
        'effort': effort,
        'originality': originality,
        'saved': saved,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Idea.fromJson(Map<String, dynamic> j) => Idea(
        id: j['id'],
        title: j['title'] ?? '',
        hook: j['hook'] ?? '',
        format: j['format'] ?? 'Talking head',
        whyYou: j['whyYou'] ?? '',
        pillar: j['pillar'] ?? '',
        effort: j['effort'] ?? 'Medium',
        originality: j['originality'],
        saved: j['saved'] ?? false,
        createdAt: DateTime.tryParse(j['createdAt'] ?? ''),
      );
}

class HookOption {
  final String text;
  final int score;
  final List<String> notes;
  const HookOption(this.text, this.score, [this.notes = const []]);

  Map<String, dynamic> toJson() => {'text': text, 'score': score, 'notes': notes};
  factory HookOption.fromJson(Map<String, dynamic> j) =>
      HookOption(j['text'] ?? '', (j['score'] ?? 0) as int, List<String>.from(j['notes'] ?? const []));
}

class Script {
  final String id;
  final String ideaId;
  final String title;
  final String platform;
  final List<HookOption> hooks;
  final int selectedHook;
  final String body;
  final String cta;
  final List<String> shotList;
  final String caption;
  final List<String> hashtags;
  final DateTime createdAt;

  Script({
    required this.id,
    required this.title,
    this.ideaId = '',
    this.platform = 'Instagram Reels',
    this.hooks = const [],
    this.selectedHook = 0,
    this.body = '',
    this.cta = '',
    this.shotList = const [],
    this.caption = '',
    this.hashtags = const [],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get hook => hooks.isEmpty ? '' : hooks[selectedHook.clamp(0, hooks.length - 1)].text;

  String get fullText => [hook, body, cta].where((s) => s.trim().isNotEmpty).join('\n\n');

  Script copyWith({
    String? title,
    String? platform,
    List<HookOption>? hooks,
    int? selectedHook,
    String? body,
    String? cta,
    List<String>? shotList,
    String? caption,
    List<String>? hashtags,
  }) =>
      Script(
        id: id,
        ideaId: ideaId,
        title: title ?? this.title,
        platform: platform ?? this.platform,
        hooks: hooks ?? this.hooks,
        selectedHook: selectedHook ?? this.selectedHook,
        body: body ?? this.body,
        cta: cta ?? this.cta,
        shotList: shotList ?? this.shotList,
        caption: caption ?? this.caption,
        hashtags: hashtags ?? this.hashtags,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ideaId': ideaId,
        'title': title,
        'platform': platform,
        'hooks': hooks.map((h) => h.toJson()).toList(),
        'selectedHook': selectedHook,
        'body': body,
        'cta': cta,
        'shotList': shotList,
        'caption': caption,
        'hashtags': hashtags,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Script.fromJson(Map<String, dynamic> j) => Script(
        id: j['id'],
        ideaId: j['ideaId'] ?? '',
        title: j['title'] ?? '',
        platform: j['platform'] ?? 'Instagram Reels',
        hooks: (j['hooks'] as List? ?? const [])
            .map((h) => HookOption.fromJson(Map<String, dynamic>.from(h)))
            .toList(),
        selectedHook: j['selectedHook'] ?? 0,
        body: j['body'] ?? '',
        cta: j['cta'] ?? '',
        shotList: List<String>.from(j['shotList'] ?? const []),
        caption: j['caption'] ?? '',
        hashtags: List<String>.from(j['hashtags'] ?? const []),
        createdAt: DateTime.tryParse(j['createdAt'] ?? ''),
      );
}

class CaptionSegment {
  final Duration start;
  final Duration end;
  final String text;
  const CaptionSegment(this.start, this.end, this.text);

  Map<String, dynamic> toJson() =>
      {'start': start.inMilliseconds, 'end': end.inMilliseconds, 'text': text};
  factory CaptionSegment.fromJson(Map<String, dynamic> j) => CaptionSegment(
      Duration(milliseconds: j['start'] ?? 0), Duration(milliseconds: j['end'] ?? 0), j['text'] ?? '');
}

class VideoProject {
  final String id;
  final String title;
  final String scriptId;
  final List<String> clips;
  final String? exportPath;
  final List<CaptionSegment> captions;
  final DateTime createdAt;

  VideoProject({
    required this.id,
    required this.title,
    this.scriptId = '',
    this.clips = const [],
    this.exportPath,
    this.captions = const [],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  VideoProject copyWith({
    String? title,
    List<String>? clips,
    String? exportPath,
    List<CaptionSegment>? captions,
  }) =>
      VideoProject(
        id: id,
        title: title ?? this.title,
        scriptId: scriptId,
        clips: clips ?? this.clips,
        exportPath: exportPath ?? this.exportPath,
        captions: captions ?? this.captions,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'scriptId': scriptId,
        'clips': clips,
        'exportPath': exportPath,
        'captions': captions.map((c) => c.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory VideoProject.fromJson(Map<String, dynamic> j) => VideoProject(
        id: j['id'],
        title: j['title'] ?? '',
        scriptId: j['scriptId'] ?? '',
        clips: List<String>.from(j['clips'] ?? const []),
        exportPath: j['exportPath'],
        captions: (j['captions'] as List? ?? const [])
            .map((c) => CaptionSegment.fromJson(Map<String, dynamic>.from(c)))
            .toList(),
        createdAt: DateTime.tryParse(j['createdAt'] ?? ''),
      );
}

String encodeList<T>(List<T> items, Map<String, dynamic> Function(T) toJson) =>
    jsonEncode(items.map(toJson).toList());

List<T> decodeList<T>(String? raw, T Function(Map<String, dynamic>) fromJson) {
  if (raw == null || raw.isEmpty) return [];
  return (jsonDecode(raw) as List).map((e) => fromJson(Map<String, dynamic>.from(e))).toList();
}
