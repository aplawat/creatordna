import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit_config.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:path_provider/path_provider.dart';

import '../core/models.dart';
import '../logic/captions.dart';
import '../logic/ffmpeg_commands.dart';

class VideoException implements Exception {
  final String message;
  VideoException(this.message);
  @override
  String toString() => message;
}

/// On-device editing with FFmpeg: zero server cost, works offline.
class VideoService {
  static bool _fontsReady = false;

  Future<Directory> _workDir(String projectId) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/projects/$projectId');
    await dir.create(recursive: true);
    return dir;
  }

  Future<String> _run(String command) async {
    final session = await FFmpegKit.execute(command);
    final code = await session.getReturnCode();
    final logs = await session.getAllLogsAsString() ?? '';
    if (!ReturnCode.isSuccess(code) && !command.contains('-f null')) {
      throw VideoException('Video processing failed. ${logs.split('\n').where((l) => l.trim().isNotEmpty).lastOrNull ?? ''}');
    }
    return logs;
  }

  Future<void> _ensureFonts() async {
    if (_fontsReady) return;
    if (Platform.isAndroid) {
      await FFmpegKitConfig.setFontDirectoryList(['/system/fonts'], {'Roboto': 'Roboto'});
    } else if (Platform.isIOS) {
      await FFmpegKitConfig.setFontDirectoryList(['/System/Library/Fonts'], {'Roboto': 'Helvetica'});
    }
    _fontsReady = true;
  }

  /// Step 1: join all takes into one normalised clip.
  Future<String> joinClips(String projectId, List<String> clips, ExportPreset preset) async {
    if (clips.isEmpty) throw VideoException('Add at least one clip.');
    final dir = await _workDir(projectId);
    final out = '${dir.path}/joined.mp4';
    await _run(concatCommand(clips, out, preset));
    return out;
  }

  /// Step 2 (AI rough cut): detect pauses and cut them out. Returns output path and kept ranges.
  Future<(String, List<(double, double)>)> removeSilences(String projectId, String input,
      {int noiseDb = -35, double minSilence = 0.6}) async {
    final logs = await _run(silenceDetectCommand(input, noiseDb: noiseDb, minSilence: minSilence));
    final total = parseDuration(logs);
    if (total == null) throw VideoException('Could not read video duration.');
    final ranges = keepRanges(parseSilences(logs, totalDuration: total), total);
    if (ranges.isEmpty || (ranges.length == 1 && ranges.first.$1 == 0 && ranges.first.$2 == total)) {
      return (input, [(0.0, total)]);
    }
    final dir = await _workDir(projectId);
    final out = '${dir.path}/tight.mp4';
    await _run(removeSilenceCommand(input, out, ranges));
    return (out, ranges);
  }

  Future<String> extractAudio(String projectId, String input) async {
    final dir = await _workDir(projectId);
    final out = '${dir.path}/audio.m4a';
    await _run(extractAudioCommand(input, out));
    return out;
  }

  /// Final: reframe, burn captions, encode for the platform.
  Future<String> export(String projectId, String input, ExportPreset preset, List<CaptionSegment> captions) async {
    final dir = await _workDir(projectId);
    String? srt;
    if (captions.isNotEmpty) {
      await _ensureFonts();
      srt = '${dir.path}/captions.srt';
      await File(srt).writeAsString(toSrt(captions));
    }
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final out = '${dir.path}/export_${preset.width}x${preset.height}_$stamp.mp4';
    await _run(finalExportCommand(input, out, preset, srtPath: srt, trimTo: preset.maxSeconds.toDouble()));
    return out;
  }

  Future<String> thumbnail(String projectId, String input) async {
    final dir = await _workDir(projectId);
    final out = '${dir.path}/thumb.jpg';
    await _run(thumbnailCommand(input, out));
    return out;
  }
}
