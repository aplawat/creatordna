import '../core/models.dart';

const systemPrompt =
    'You are CreatorDNA, a short-form content strategist. You help one specific creator make content '
    'that sounds like THEM and stands out from everyone else in their niche. Never produce generic advice. '
    'Always answer with valid JSON only, no markdown.';

String dnaPrompt(CreatorDna d) => '''
Analyse this creator and build their "Creator DNA".
${d.toPromptContext()}
Measured caption stats: avg ${d.stats.avgWords.toStringAsFixed(0)} words, ${d.stats.emojiRate.toStringAsFixed(1)} emoji/post, questions in ${(d.stats.questionRate * 100).round()}% of posts, frequent words: ${d.stats.topWords.join(', ')}.
Return JSON: {"voiceTraits": [5 short traits], "hookPatterns": [4 hook templates that fit their voice],
"pillars": [4 content pillars], "differentiator": "one sentence on what makes them unlike other ${d.niche} creators",
"signatureIdeas": [3 recurring signature elements e.g. catchphrase, segment name, visual motif]}
''';

String ideasPrompt(CreatorDna d, int count, {String brainDump = '', List<String> avoidTitles = const []}) => '''
${d.toPromptContext()}
${brainDump.isNotEmpty ? 'Use this brain-dump from the creator\'s real life as raw material: "$brainDump"' : ''}
Generate $count short-form video ideas for Instagram Reels / YouTube Shorts. Trends may inspire FORMAT only; substance must come from this creator's life, expertise and voice.
Avoid repeating: ${avoidTitles.take(20).join(' | ')}
Return JSON: {"ideas": [{"title": "...", "hook": "first line spoken in their voice", "format": "e.g. Storytime, POV, Tutorial, Myth-bust, Day-in-life",
"pillar": "one of their pillars", "whyYou": "why only this creator can make this", "effort": "Low|Medium|High"}]}
''';

String anglesPrompt(CreatorDna d, String idea, List<String> saturated) => '''
${d.toPromptContext()}
Idea: "$idea"
Existing videos already covering this: ${saturated.take(15).join(' | ')}
Give 3 angle shifts that make this idea clearly different from those videos and only possible for this creator
(use personal story, contrarian take, their expertise, format twist, or signature element).
Return JSON: {"angles": [{"title": "new idea title", "how": "one sentence"}]}
''';

String scriptPrompt(CreatorDna d, String idea, String platform, int seconds) => '''
${d.toPromptContext()}
Write a $seconds-second $platform script for: "$idea". Write exactly how this creator talks.
Return JSON: {"hooks": ["3 alternative opening lines, under 12 words"], "body": "spoken script, short lines",
"cta": "closing line", "shotList": ["5-8 shots/B-roll with framing"], "caption": "post caption in their voice", "hashtags": ["5-8 niche hashtags without #"]}
''';

String rewritePrompt(CreatorDna d, String text, String instruction) => '''
${d.toPromptContext()}
Rewrite the text below. Instruction: $instruction. Keep the creator's voice.
Text: """$text"""
Return JSON: {"text": "..."}
''';

const transcribePrompt =
    'Transcribe this audio for video captions. Return JSON only: '
    '{"segments": [{"start": seconds, "end": seconds, "text": "..."}]} with segments of at most 6 words.';
