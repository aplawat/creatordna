/// Pure builders for FFmpeg commands/filters so editing logic is unit-testable without a device.
class ExportPreset {
  final String name;
  final int width;
  final int height;
  final int maxSeconds;
  const ExportPreset(this.name, this.width, this.height, this.maxSeconds);

  static const reels = ExportPreset('Instagram Reels', 1080, 1920, 90);
  static const shorts = ExportPreset('YouTube Shorts', 1080, 1920, 180);
  static const youtube = ExportPreset('YouTube (16:9)', 1920, 1080, 3600);
  static const all = [reels, shorts, youtube];
}

class Silence {
  final double start;
  final double end;
  const Silence(this.start, this.end);
}

String q(String path) => '"${path.replaceAll('"', r'\"')}"';

final _silStart = RegExp(r'silence_start:\s*(-?[\d.]+)');
final _silEnd = RegExp(r'silence_end:\s*([\d.]+)');
final _duration = RegExp(r'Duration:\s*(\d+):(\d+):([\d.]+)');

String silenceDetectCommand(String input, {int noiseDb = -35, double minSilence = 0.6}) =>
    '-hide_banner -i ${q(input)} -af silencedetect=noise=${noiseDb}dB:d=$minSilence -f null -';

double? parseDuration(String log) {
  final m = _duration.firstMatch(log);
  if (m == null) return null;
  return int.parse(m.group(1)!) * 3600 + int.parse(m.group(2)!) * 60 + double.parse(m.group(3)!);
}

List<Silence> parseSilences(String log, {double? totalDuration}) {
  final out = <Silence>[];
  double? pending;
  for (final line in log.split('\n')) {
    final s = _silStart.firstMatch(line);
    if (s != null) pending = double.parse(s.group(1)!).clamp(0, double.infinity).toDouble();
    final e = _silEnd.firstMatch(line);
    if (e != null && pending != null) {
      out.add(Silence(pending, double.parse(e.group(1)!)));
      pending = null;
    }
  }
  if (pending != null && totalDuration != null) out.add(Silence(pending, totalDuration));
  return out;
}

/// Converts silences into ranges to keep, leaving [padding] seconds of breathing room.
List<(double, double)> keepRanges(List<Silence> silences, double total,
    {double padding = 0.12, double minKeep = 0.25}) {
  final keep = <(double, double)>[];
  var cursor = 0.0;
  for (final s in silences) {
    final end = (s.start + padding).clamp(0.0, total);
    if (end - cursor >= minKeep) keep.add((cursor, end));
    cursor = (s.end - padding).clamp(0.0, total);
  }
  if (total - cursor >= minKeep) keep.add((cursor, total));
  return keep;
}

String _f(double v) => v.toStringAsFixed(3);

/// select/aselect expression that keeps only [ranges] and closes gaps.
(String video, String audio) cutFilters(List<(double, double)> ranges) {
  final expr = ranges.map((r) => 'between(t,${_f(r.$1)},${_f(r.$2)})').join('+');
  return (
    "select='$expr',setpts=N/FRAME_RATE/TB",
    "aselect='$expr',asetpts=N/SR/TB",
  );
}

String reframeFilter(ExportPreset p) =>
    'scale=${p.width}:${p.height}:force_original_aspect_ratio=increase,crop=${p.width}:${p.height},setsar=1';

String _escapeFilterPath(String path) =>
    path.replaceAll(r'\', '/').replaceAll(':', r'\:').replaceAll("'", r"\'");

String subtitlesFilter(String srtPath, {String font = 'Roboto', int size = 16, String color = 'FFFFFF'}) {
  final bgr = color.length == 6 ? '${color.substring(4, 6)}${color.substring(2, 4)}${color.substring(0, 2)}' : 'FFFFFF';
  return "subtitles='${_escapeFilterPath(srtPath)}':force_style='FontName=$font,FontSize=$size,"
      "PrimaryColour=&H00$bgr,OutlineColour=&H00000000,BorderStyle=1,Outline=2,Shadow=0,Bold=1,Alignment=2,MarginV=70'";
}

const _encode = '-c:v libx264 -preset veryfast -crf 23 -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart';

/// Joins clips, normalising each to the preset size/30fps so phone clips of any shape concat cleanly.
String concatCommand(List<String> inputs, String output, ExportPreset p) {
  final ins = inputs.map((i) => '-i ${q(i)}').join(' ');
  final b = StringBuffer();
  for (var i = 0; i < inputs.length; i++) {
    b.write('[$i:v]${reframeFilter(p)},fps=30[v$i];[$i:a]aresample=44100[a$i];');
  }
  for (var i = 0; i < inputs.length; i++) {
    b.write('[v$i][a$i]');
  }
  b.write('concat=n=${inputs.length}:v=1:a=1[v][a]');
  return '-y $ins -filter_complex "$b" -map "[v]" -map "[a]" $_encode ${q(output)}';
}

String removeSilenceCommand(String input, String output, List<(double, double)> ranges) {
  final (v, a) = cutFilters(ranges);
  return '-y -i ${q(input)} -vf "$v" -af "$a" $_encode ${q(output)}';
}

String finalExportCommand(String input, String output, ExportPreset p, {String? srtPath, double? trimTo}) {
  final filters = [reframeFilter(p), if (srtPath != null) subtitlesFilter(srtPath)];
  final t = trimTo != null ? '-t ${_f(trimTo)} ' : '';
  return '-y -i ${q(input)} $t-vf "${filters.join(',')}" $_encode ${q(output)}';
}

String extractAudioCommand(String input, String output) =>
    '-y -i ${q(input)} -vn -ac 1 -ar 16000 -c:a aac -b:a 48k ${q(output)}';

String thumbnailCommand(String input, String output, {double at = 1.0}) =>
    '-y -ss ${_f(at)} -i ${q(input)} -frames:v 1 -q:v 2 ${q(output)}';
