import '../core/models.dart';

String _ts(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final ms = (d.inMilliseconds % 1000).toString().padLeft(3, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)},$ms';
}

String toSrt(List<CaptionSegment> segments) {
  final b = StringBuffer();
  for (var i = 0; i < segments.length; i++) {
    final s = segments[i];
    b
      ..writeln(i + 1)
      ..writeln('${_ts(s.start)} --> ${_ts(s.end)}')
      ..writeln(s.text.trim())
      ..writeln();
  }
  return b.toString();
}

/// Parses AI transcript JSON: [{"start": 0.0, "end": 1.2, "text": "..."}] (seconds).
List<CaptionSegment> segmentsFromJson(List<dynamic> raw) {
  Duration sec(dynamic v) => Duration(milliseconds: ((v as num).toDouble() * 1000).round());
  final out = <CaptionSegment>[];
  for (final r in raw) {
    final m = Map<String, dynamic>.from(r as Map);
    final text = (m['text'] ?? '').toString().trim();
    if (text.isEmpty || m['start'] == null || m['end'] == null) continue;
    final start = sec(m['start']);
    var end = sec(m['end']);
    if (end <= start) end = start + const Duration(milliseconds: 800);
    out.add(CaptionSegment(start, end, text));
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

/// Splits long segments into short-form-friendly chunks (max [maxWords] words), timing split proportionally.
List<CaptionSegment> chunkForShorts(List<CaptionSegment> segments, {int maxWords = 4}) {
  final out = <CaptionSegment>[];
  for (final s in segments) {
    final words = s.text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length <= maxWords) {
      out.add(s);
      continue;
    }
    final total = (s.end - s.start).inMilliseconds;
    var cursor = 0;
    for (var i = 0; i < words.length; i += maxWords) {
      final chunk = words.sublist(i, (i + maxWords).clamp(0, words.length));
      final share = (total * chunk.length / words.length).round();
      out.add(CaptionSegment(s.start + Duration(milliseconds: cursor),
          s.start + Duration(milliseconds: cursor + share), chunk.join(' ')));
      cursor += share;
    }
  }
  return out;
}

/// Shifts caption times after silence cuts: [kept] are the (start,end) seconds of kept source ranges.
List<CaptionSegment> remapAfterCuts(List<CaptionSegment> segments, List<(double, double)> kept) {
  final out = <CaptionSegment>[];
  for (final s in segments) {
    final st = s.start.inMilliseconds / 1000, en = s.end.inMilliseconds / 1000;
    var offset = 0.0;
    for (final (a, b) in kept) {
      final os = st < a ? a : st, oe = en > b ? b : en;
      if (oe > os) {
        out.add(CaptionSegment(Duration(milliseconds: ((offset + os - a) * 1000).round()),
            Duration(milliseconds: ((offset + oe - a) * 1000).round()), s.text));
        break;
      }
      offset += b - a;
    }
  }
  return out;
}
