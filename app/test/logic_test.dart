import 'package:creatordna/core/models.dart';
import 'package:creatordna/logic/captions.dart';
import 'package:creatordna/logic/ffmpeg_commands.dart';
import 'package:creatordna/logic/hook_scorer.dart';
import 'package:creatordna/logic/json_extract.dart';
import 'package:creatordna/logic/originality.dart';
import 'package:creatordna/logic/text_stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Creator DNA caption analysis', () {
    test('measures voice stats and repeated hook starters', () {
      final stats = analyzeCaptions([
        'Here is why your skincare routine fails? #skincare #glow',
        'Here is the serum I swear by! 😍😍',
        'Here is my 3 step night routine #skincare',
        'Stop buying toner until you read this!',
      ]);
      expect(stats.samples, 4);
      expect(stats.questionRate, 0.25);
      expect(stats.exclaimRate, 0.5);
      expect(stats.avgHashtags, 0.75);
      expect(stats.hookStarters, contains('here is'));
      expect(stats.topWords, contains('routine'));
      expect(describeVoice(stats), contains('Punchy & short'));
    });

    test('empty input yields empty stats', () {
      expect(analyzeCaptions(['  ', '']).samples, 0);
      expect(describeVoice(const TextStats()), isEmpty);
    });
  });

  group('Sameness Radar', () {
    test('identical idea is saturated, unrelated idea is fresh', () {
      final corpus = ['5 skincare tips nobody tells you', 'skincare tips for beginners', 'Top skincare tips 2026'];
      final copy = evaluateOriginality('5 skincare tips nobody tells you', corpus);
      final fresh = evaluateOriginality('I tested pharmacy sunscreen on a 14 hour shift as a nurse', corpus);
      expect(copy.score, lessThan(50));
      expect(fresh.score, greaterThan(75));
      expect(copy.verdict, startsWith('Saturated'));
    });

    test('score stays within 1..99 and handles empty corpus', () {
      expect(originalityScore([]), 85);
      expect(originalityScore([1, 1, 1]), 1);
      expect(originalityScore([0, 0], embeddings: true), 99);
    });

    test('clusters titles by shared keyword', () {
      final c = clusterTitles(['budget travel hacks', 'budget meals', 'travel vlog paris', 'travel packing list']);
      expect(c.first.theme, 'travel');
      expect(c.first.examples.length, 3);
    });

    test('jaccard and cosine', () {
      expect(jaccard('budget travel', 'travel budget'), 1);
      expect(jaccard('', 'x'), 0);
      expect(cosine([1, 0], [1, 0]), closeTo(1, 1e-9));
      expect(cosine([1, 0], [0, 1]), 0);
    });
  });

  group('Hook scorer', () {
    test('specific curious hooks beat vague ones', () {
      final strong = scoreHook('The 3 mistakes nobody tells you about your first marathon');
      final weak = scoreHook('Some really amazing things and stuff about running that are very good to know today');
      expect(strong.score, greaterThan(weak.score));
      expect(weak.notes.any((n) => n.contains('vague')), isTrue);
    });

    test('vague words must match whole words only', () {
      final h = scoreHook('Something about my 5 sometimes routine you never tried');
      expect(h.notes.any((n) => n.contains('vague')), isFalse);
    });

    test('empty hook scores 0', () => expect(scoreHook('   ').score, 0));
  });

  group('Captions', () {
    test('SRT formatting', () {
      final srt = toSrt([const CaptionSegment(Duration(milliseconds: 1500), Duration(seconds: 62, milliseconds: 5), 'Hello')]);
      expect(srt, '1\n00:00:01,500 --> 00:01:02,005\nHello\n\n');
    });

    test('parses AI JSON and fixes bad timings', () {
      final segs = segmentsFromJson([
        {'start': 2.0, 'end': 1.0, 'text': 'second'},
        {'start': 0.5, 'end': 1.5, 'text': 'first'},
        {'start': 3, 'end': 4, 'text': ''},
      ]);
      expect(segs.map((s) => s.text), ['first', 'second']);
      expect(segs[1].end, const Duration(milliseconds: 2800));
    });

    test('chunks long lines for shorts', () {
      final out = chunkForShorts([const CaptionSegment(Duration.zero, Duration(seconds: 4), 'one two three four five six seven eight')]);
      expect(out.map((s) => s.text), ['one two three four', 'five six seven eight']);
      expect(out[1].start, const Duration(seconds: 2));
    });

    test('remaps captions after silence cuts', () {
      final out = remapAfterCuts([
        const CaptionSegment(Duration(seconds: 0), Duration(seconds: 1), 'a'),
        const CaptionSegment(Duration(seconds: 3), Duration(seconds: 4), 'b'),
      ], [(0.0, 1.0), (3.0, 4.0)]);
      expect(out[1].start, const Duration(seconds: 1));
      expect(out[1].end, const Duration(seconds: 2));
    });
  });

  group('FFmpeg command builders', () {
    const log = '''
  Duration: 00:00:10.50, start: 0.000000, bitrate: 1000 kb/s
[silencedetect @ 0x1] silence_start: 2.0
[silencedetect @ 0x1] silence_end: 4.0 | silence_duration: 2.0
[silencedetect @ 0x1] silence_start: 9.0
''';
    test('parses duration and silences, including trailing silence', () {
      expect(parseDuration(log), 10.5);
      final s = parseSilences(log, totalDuration: 10.5);
      expect(s.length, 2);
      expect(s.last.end, 10.5);
    });

    test('keep ranges add padding around speech', () {
      final ranges = keepRanges(parseSilences(log, totalDuration: 10.5), 10.5);
      expect(ranges.length, 2);
      expect(ranges[0].$1, 0);
      expect(ranges[0].$2, closeTo(2.12, 1e-9));
      expect(ranges[1].$1, closeTo(3.88, 1e-9));
      expect(ranges[1].$2, closeTo(9.12, 1e-9));
    });

    test('export command reframes to 9:16, burns captions and trims', () {
      final cmd = finalExportCommand('/a/in.mp4', '/a/out.mp4', ExportPreset.reels, srtPath: '/a/c.srt', trimTo: 90);
      expect(cmd, contains('scale=1080:1920'));
      expect(cmd, contains("subtitles='/a/c.srt'"));
      expect(cmd, contains('-t 90.000'));
      expect(cmd, startsWith('-y -i "/a/in.mp4"'));
    });

    test('concat normalises every clip', () {
      final cmd = concatCommand(['a.mp4', 'b.mp4'], 'o.mp4', ExportPreset.shorts);
      expect(cmd, contains('concat=n=2:v=1:a=1'));
      expect('fps=30'.allMatches(cmd).length, 2);
    });

    test('cut filters select kept ranges', () {
      final (v, a) = cutFilters([(0, 1), (2, 3)]);
      expect(v, contains('between(t,0.000,1.000)+between(t,2.000,3.000)'));
      expect(a, startsWith("aselect="));
    });

    test('windows paths are escaped for subtitles filter', () {
      expect(subtitlesFilter(r'C:\x\c.srt'), contains(r"subtitles='C\:/x/c.srt'"));
    });
  });

  group('AI JSON extraction', () {
    test('handles fences and prose', () {
      expect(extractJson('```json\n{"a":1}\n```')['a'], 1);
      expect(extractJson('Sure! Here: [1,2] hope it helps'), [1, 2]);
      expect(() => extractJson('nothing'), throwsFormatException);
      expect(stringList(['a', ' ', 2]), ['a', '2']);
      expect(stringList(null), isEmpty);
    });
  });
}
