import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../core/models.dart';
import '../logic/hook_scorer.dart';
import '../logic/text_stats.dart';
import 'ai_service.dart';

const _uuid = Uuid();

/// Offline AI used when no backend is configured, so the whole app can be tested for free.
class DemoAiClient implements AiClient {
  DemoAiClient({this.latency = const Duration(milliseconds: 500)});
  final Duration latency;

  Future<void> _wait() => Future.delayed(latency);

  String _topic(CreatorDna d) => d.niche.isEmpty ? 'your niche' : d.niche.toLowerCase();

  @override
  Future<CreatorDna> buildDna(CreatorDna draft) async {
    await _wait();
    final t = _topic(draft);
    final traits = describeVoice(draft.stats);
    return draft.copyWith(
      voiceTraits: traits.isEmpty ? ['Conversational', 'Honest', 'Practical'] : traits,
      hookPatterns: [
        'The \$N \$TOPIC mistake I made so you don\'t have to',
        'Nobody tells you this about $t...',
        'I tried \$THING for 7 days - here\'s what happened',
        'Unpopular opinion: \$CLAIM',
      ],
      pillars: ['$t tips from real experience', 'Behind the scenes', 'Myth-busting', 'Personal stories'],
      differentiator:
          'You speak about $t from lived experience${draft.audience.isNotEmpty ? ' for ${draft.audience}' : ''}, not recycled trends.',
      signatureIdeas: ['A recurring segment name, e.g. "Real Talk Tuesday"', 'Same opening line every video', 'One signature colour in every frame'],
    );
  }

  @override
  Future<List<Idea>> generateIdeas(CreatorDna dna, {int count = 5, String brainDump = '', List<String> avoid = const []}) async {
    await _wait();
    final t = _topic(dna);
    final seed = brainDump.trim().isNotEmpty ? brainDump.trim() : 'something that happened this week';
    final templates = [
      ('The biggest $t mistake I made in my first year', 'Storytime', 'Low'),
      ('3 $t myths I believed until I tried them myself', 'Myth-bust', 'Medium'),
      ('What $seed taught me about $t', 'Personal story', 'Low'),
      ('POV: you finally stop copying other $t creators', 'POV skit', 'Medium'),
      ('Rating the most viral $t advice - honestly', 'Reaction / ranking', 'Medium'),
      ('A day in my life, but only the unglamorous $t parts', 'Day-in-life', 'High'),
      ('I tried the #1 $t trend for 7 days', 'Experiment', 'High'),
      ('The $t question my followers ask the most', 'Q&A', 'Low'),
    ];
    final fresh = templates.where((x) => !avoid.contains(x.$1)).toList();
    final pick = (fresh.isEmpty ? templates : fresh).take(count);
    var i = 0;
    return pick.map((x) {
      final pillar = dna.pillars.isEmpty ? '' : dna.pillars[i++ % dna.pillars.length];
      return Idea(
        id: _uuid.v4(),
        title: x.$1,
        hook: 'Nobody talks about this, but ${x.$1.toLowerCase()}.',
        format: x.$2,
        pillar: pillar,
        whyYou: 'Built from your own experience${dna.audience.isNotEmpty ? ' for ${dna.audience}' : ''} - not a recycled trend.',
        effort: x.$3,
      );
    }).toList();
  }

  @override
  Future<List<Angle>> angleShifts(CreatorDna dna, String idea, List<String> saturated) async {
    await _wait();
    return [
      Angle('My honest story: $idea', 'Tell it through one specific moment from your life, with real numbers.'),
      Angle('Why the popular advice on "$idea" is wrong', 'Take the contrarian side and back it with your experience.'),
      Angle('$idea - as a ${dna.signatureIdeas.isNotEmpty ? 'signature segment' : 'weekly series'}',
          'Package it in a recurring format your audience will recognise as yours.'),
    ];
  }

  @override
  Future<Script> writeScript(CreatorDna dna, String idea, {String platform = 'Instagram Reels', int seconds = 30, String ideaId = ''}) async {
    await _wait();
    final hooks = [
      'Nobody tells you this about ${_topic(dna)} - and it cost me 6 months.',
      'Stop doing this if you want results in ${_topic(dna)}.',
      'I wish I knew this before I started: $idea',
    ].map((h) => scoreHook(h, creatorStarters: dna.stats.hookStarters)).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return Script(
      id: _uuid.v4(),
      ideaId: ideaId,
      title: idea,
      platform: platform,
      hooks: hooks,
      body: 'Here\'s what happened.\nI did what everyone online said.\nIt didn\'t work - here\'s why.\n'
          'Step one: start with the thing nobody wants to do.\nStep two: measure it for one week.\n'
          'Step three: keep only what actually moved the needle.',
      cta: 'Follow for the honest version of ${_topic(dna)} - and tell me your biggest mistake below.',
      shotList: [
        'Close-up, direct to camera - hook line',
        'B-roll: hands / workspace / product',
        'Medium shot - story beat',
        'Screen recording or text-on-screen for the steps',
        'Reaction cut-in for emphasis',
        'Wide shot - CTA with signature gesture',
      ],
      caption: '$idea - the version nobody posts. Save this for later.',
      hashtags: [_topic(dna).replaceAll(' ', ''), 'creatortips', 'realtalk', 'learnontiktok', 'reelsindia'],
    );
  }

  @override
  Future<String> rewrite(CreatorDna dna, String text, String instruction) async {
    await _wait();
    final lower = instruction.toLowerCase();
    if (lower.contains('short')) {
      final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
      return lines.take((lines.length / 2).ceil().clamp(1, lines.length)).join('\n');
    }
    if (lower.contains('personal')) return 'Real talk - this happened to me.\n$text';
    if (lower.contains('fun')) return '$text\n(And yes, I learned this the hard way.)';
    return text;
  }

  @override
  Future<List<CaptionSegment>> transcribe(Uint8List audio, String mime) async {
    await _wait();
    const words = ['Demo captions', 'connect the AI backend', 'for real transcripts'];
    return [
      for (var i = 0; i < words.length; i++)
        CaptionSegment(Duration(milliseconds: i * 1500), Duration(milliseconds: i * 1500 + 1400), words[i]),
    ];
  }

  @override
  Future<List<List<double>>?> embed(List<String> texts) async => null;
}
