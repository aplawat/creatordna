import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../logic/captions.dart';
import '../logic/ffmpeg_commands.dart';
import '../services/video_service.dart';
import '../widgets/common.dart';

/// On-device editor: join takes, AI rough cut (silence removal), captions, reframe, export.
class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.projectId});
  final String projectId;
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final _video = VideoService();
  ExportPreset _preset = ExportPreset.reels;
  String? _working;
  String? _busy;
  VideoPlayerController? _player;

  VideoProject get _p => context.read<AppState>().projects.firstWhere((p) => p.id == widget.projectId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = _p;
      final initial = p.exportPath ?? (p.clips.length == 1 ? p.clips.first : null);
      if (initial != null && File(initial).existsSync()) _preview(initial);
    });
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _preview(String path) async {
    final old = _player;
    final c = VideoPlayerController.file(File(path));
    await c.initialize();
    await c.setLooping(true);
    await old?.dispose();
    if (mounted) setState(() => _player = c);
  }

  Future<void> _step(String label, Future<void> Function() run) async {
    setState(() => _busy = label);
    try {
      await run();
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _save(VideoProject p) => context.read<AppState>().upsertProject(p);

  Future<void> _addClips() async {
    final files = await ImagePicker().pickMultiVideo();
    if (files.isEmpty) return;
    await _save(_p.copyWith(clips: [..._p.clips, ...files.map((f) => f.path)]));
    setState(() => _working = null);
  }

  Future<void> _roughCut() => _step('Joining takes and cutting pauses...', () async {
        final joined = await _video.joinClips(widget.projectId, _p.clips, _preset);
        final (tight, kept) = await _video.removeSilences(widget.projectId, joined);
        if (_p.captions.isNotEmpty) await _save(_p.copyWith(captions: remapAfterCuts(_p.captions, kept)));
        _working = tight;
        await _preview(tight);
        if (mounted) showSnack(context, 'Rough cut ready: ${kept.length} segment(s) kept');
      });

  Future<void> _autoCaptions() => _step('Transcribing...', () async {
        final source = _working ?? await _video.joinClips(widget.projectId, _p.clips, _preset);
        _working = source;
        final audioPath = await _video.extractAudio(widget.projectId, source);
        final bytes = await File(audioPath).readAsBytes();
        if (!mounted) return;
        final segs = await aiOf(context).transcribe(bytes, 'audio/mp4');
        await _save(_p.copyWith(captions: chunkForShorts(segs)));
      });

  Future<void> _export() async {
    if (!await checkQuota(context, 'export') || !mounted) return;
    await _step('Exporting ${_preset.name}...', () async {
      final source = _working ?? await _video.joinClips(widget.projectId, _p.clips, _preset);
      final out = await _video.export(widget.projectId, source, _preset, _p.captions);
      if (!mounted) return;
      await context.read<AppState>().recordUse('export');
      await _save(_p.copyWith(exportPath: out));
      await _preview(out);
      await SharePlus.instance.share(ShareParams(files: [XFile(out)], text: _p.title));
    });
  }

  Future<void> _editCaption(int i) async {
    final seg = _p.captions[i];
    final c = TextEditingController(text: seg.text);
    final text = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Edit caption'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, ''), child: const Text('Delete')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (text == null) return;
    final caps = [..._p.captions];
    text.isEmpty ? caps.removeAt(i) : caps[i] = CaptionSegment(seg.start, seg.end, text);
    await _save(_p.copyWith(captions: caps));
    setState(() {});
  }

  String _t(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}.${(d.inMilliseconds % 1000 ~/ 100)}';

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final p = _p;
    final player = _player;
    return Scaffold(
      appBar: AppBar(title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Stack(children: [
        ListView(padding: const EdgeInsets.all(16), children: [
          AspectRatio(
            aspectRatio: player?.value.isInitialized == true ? player!.value.aspectRatio : 9 / 16 * 1.6,
            child: Container(
              color: Colors.black,
              child: player?.value.isInitialized == true
                  ? GestureDetector(
                      onTap: () => setState(() => player.value.isPlaying ? player.pause() : player.play()),
                      child: VideoPlayer(player!),
                    )
                  : const Center(child: Text('Preview appears after a rough cut or export', style: TextStyle(color: Colors.white70))),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Clips (${p.clips.length})',
            icon: Icons.video_library_outlined,
            trailing: IconButton(icon: const Icon(Icons.add), onPressed: _busy == null ? _addClips : null),
            child: Column(children: [
              for (var i = 0; i < p.clips.length; i++)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Text('${i + 1}'),
                  title: Text(p.clips[i].split(RegExp(r'[\/]')).last, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => _preview(p.clips[i]),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => _save(p.copyWith(clips: [...p.clips]..removeAt(i))).then((_) => setState(() => _working = null)),
                  ),
                ),
            ]),
          ),
          SectionCard(
            title: 'Format',
            icon: Icons.crop,
            child: SegmentedButton<ExportPreset>(
              segments: ExportPreset.all.map((e) => ButtonSegment(value: e, label: Text(e.name.replaceAll('Instagram ', '').replaceAll('YouTube ', 'YT ')))).toList(),
              selected: {_preset},
              onSelectionChanged: (v) => setState(() => _preset = v.first),
            ),
          ),
          FilledButton.tonalIcon(
            key: const Key('rough_cut'),
            onPressed: _busy == null && p.clips.isNotEmpty ? _roughCut : null,
            icon: const Icon(Icons.content_cut),
            label: const Text('AI rough cut (remove pauses)'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: _busy == null && p.clips.isNotEmpty ? _autoCaptions : null,
            icon: const Icon(Icons.closed_caption),
            label: const Text('Auto captions'),
          ),
          if (p.captions.isNotEmpty)
            SectionCard(
              title: 'Captions (${p.captions.length})',
              icon: Icons.subtitles_outlined,
              child: Column(children: [
                for (var i = 0; i < p.captions.length; i++)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Text(_t(p.captions[i].start)),
                    title: Text(p.captions[i].text),
                    onTap: () => _editCaption(i),
                  ),
              ]),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('export'),
            onPressed: _busy == null && p.clips.isNotEmpty ? _export : null,
            icon: const Icon(Icons.ios_share),
            label: Text('Export for ${_preset.name}'),
          ),
          if (p.exportPath != null)
            TextButton.icon(
              onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(p.exportPath!)])),
              icon: const Icon(Icons.share),
              label: const Text('Share last export'),
            ),
          const SizedBox(height: 40),
        ]),
        if (_busy != null)
          Container(
            color: Colors.black45,
            child: Center(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(_busy!),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
