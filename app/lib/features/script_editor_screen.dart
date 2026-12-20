import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../logic/hook_scorer.dart';
import '../services/insights.dart';
import '../widgets/common.dart';
import 'editor_screen.dart';
import 'teleprompter_screen.dart';

class ScriptEditorScreen extends StatefulWidget {
  const ScriptEditorScreen({super.key, this.script}) : idea = null, ideaId = '';
  const ScriptEditorScreen.fromIdea({super.key, required String this.idea, this.ideaId = ''}) : script = null;

  final Script? script;
  final String? idea;
  final String ideaId;

  @override
  State<ScriptEditorScreen> createState() => _ScriptEditorScreenState();
}

class _ScriptEditorScreenState extends State<ScriptEditorScreen> {
  Script? _script;
  String? _error;
  String _platform = 'Instagram Reels';
  int _seconds = 30;
  final _body = TextEditingController();
  final _cta = TextEditingController();
  final _customHook = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.script != null) {
      _setScript(widget.script!);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _generate());
    }
  }

  void _setScript(Script s) {
    _script = s;
    _platform = s.platform;
    _body.text = s.body;
    _cta.text = s.cta;
  }

  Future<void> _generate() async {
    setState(() => _error = null);
    try {
      final s = context.read<AppState>();
      final script = await aiOf(context).writeScript(s.dna!, widget.idea ?? _script!.title,
          platform: _platform, seconds: _seconds, ideaId: widget.ideaId);
      await s.upsertScript(_script == null ? script : _withId(script, _script!.id));
      if (mounted) setState(() => _setScript(_script == null ? script : _withId(script, _script!.id)));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Script _withId(Script s, String id) => Script.fromJson({...s.toJson(), 'id': id});

  Script get _current => _script!.copyWith(body: _body.text, cta: _cta.text, platform: _platform);

  Future<void> _save() => context.read<AppState>().upsertScript(_current);

  Future<void> _rewrite(String instruction) async {
    final text = await aiOf(context).rewrite(context.read<AppState>().dna!, _body.text, instruction);
    setState(() => _body.text = text);
    await _save();
  }

  void _addCustomHook() {
    final text = _customHook.text.trim();
    if (text.isEmpty) return;
    final scored = scoreHook(text, creatorStarters: context.read<AppState>().dna!.stats.hookStarters);
    setState(() {
      final hooks = [..._script!.hooks, scored];
      _script = _script!.copyWith(hooks: hooks, selectedHook: hooks.length - 1);
      _customHook.clear();
    });
    _save();
  }

  Future<void> _toVideo({required bool teleprompter}) async {
    if (kIsWeb) {
      unawaited(Insights.track(teleprompter ? 'wants_teleprompter' : 'wants_editor'));
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Filming and editing need the iPhone or Android app.')));
      return;
    }
    await _save();
    if (!mounted) return;
    final s = context.read<AppState>();
    final project = VideoProject(id: const Uuid().v4(), title: _current.title, scriptId: _current.id);
    await s.upsertProject(project);
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => teleprompter
          ? TeleprompterScreen(script: _current, projectId: project.id)
          : EditorScreen(projectId: project.id),
    ));
  }

  Widget _setup() => SectionCard(
        title: 'Format',
        icon: Icons.tune,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Instagram Reels', label: Text('Reels')),
              ButtonSegment(value: 'YouTube Shorts', label: Text('Shorts')),
            ],
            selected: {_platform},
            onSelectionChanged: (v) => setState(() => _platform = v.first),
          ),
          Slider(value: _seconds.toDouble(), min: 15, max: 90, divisions: 5, label: '${_seconds}s',
              onChanged: (v) => setState(() => _seconds = v.round())),
          BusyButton(label: 'Regenerate script', icon: Icons.refresh, filled: false, onPressed: _generate),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final sc = _script;
    return Scaffold(
      appBar: AppBar(
        title: Text(sc?.title ?? widget.idea ?? 'Script', maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [if (sc != null) IconButton(icon: const Icon(Icons.save_outlined), onPressed: () async {
          await _save();
          if (context.mounted) showSnack(context, 'Saved');
        })],
      ),
      body: sc == null
          ? Center(child: _error != null
              ? Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _generate, child: const Text('Retry')),
                ]))
              : const Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 12), Text('Writing in your voice...')]))
          : ListView(padding: const EdgeInsets.all(16), children: [
              SectionCard(title: 'Hook Lab', icon: Icons.bolt, child: _hookLab(sc)),
              SectionCard(
                title: 'Script',
                icon: Icons.notes,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(key: const Key('script_body'), controller: _body, minLines: 6, maxLines: 20, onChanged: (_) => _save()),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final r in ['Make it shorter', 'More personal', 'Funnier', 'Simpler words'])
                      ActionChip(label: Text(r), onPressed: () => _rewrite(r).catchError((e) {
                        if (context.mounted) showSnack(context, e.toString());
                      })),
                  ]),
                  const SizedBox(height: 12),
                  TextField(controller: _cta, decoration: const InputDecoration(labelText: 'Call to action'), onChanged: (_) => _save()),
                ]),
              ),
              SectionCard(title: 'Shot list', icon: Icons.videocam_outlined, child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (var i = 0; i < sc.shotList.length; i++) Text('${i + 1}. ${sc.shotList[i]}')],
              )),
              SectionCard(
                title: 'Caption & hashtags',
                icon: Icons.tag,
                trailing: IconButton(icon: const Icon(Icons.copy), onPressed: () =>
                    copyText(context, '${sc.caption}\n\n${sc.hashtags.map((h) => '#$h').join(' ')}', 'Caption copied')),
                child: Text('${sc.caption}\n\n${sc.hashtags.map((h) => '#$h').join(' ')}'),
              ),
              _setup(),
              const SizedBox(height: 8),
              FilledButton.icon(key: const Key('open_teleprompter'), icon: const Icon(Icons.videocam),
                  label: const Text('Film with teleprompter'), onPressed: () => _toVideo(teleprompter: true)),
              const SizedBox(height: 8),
              OutlinedButton.icon(icon: const Icon(Icons.video_library), label: const Text('Edit existing footage'),
                  onPressed: () => _toVideo(teleprompter: false)),
            ]),
    );
  }

  Widget _hookLab(Script sc) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        RadioGroup<int>(
          groupValue: sc.selectedHook,
          onChanged: (v) {
            setState(() => _script = sc.copyWith(selectedHook: v));
            _save();
          },
          child: Column(children: [
            for (var i = 0; i < sc.hooks.length; i++)
              RadioListTile<int>(
                value: i,
                contentPadding: EdgeInsets.zero,
                title: Text(sc.hooks[i].text),
                subtitle: sc.hooks[i].notes.isEmpty ? null : Text(sc.hooks[i].notes.join(' ')),
                secondary: ScoreRing(score: sc.hooks[i].score, size: 40),
              ),
          ]),
        ),
        Row(children: [
          Expanded(child: TextField(controller: _customHook, decoration: const InputDecoration(labelText: 'Write your own hook'))),
          IconButton(tooltip: 'Score it', icon: const Icon(Icons.analytics_outlined), onPressed: _addCustomHook),
        ]),
      ]);
}
