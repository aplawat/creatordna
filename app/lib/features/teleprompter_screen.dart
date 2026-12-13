import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../widgets/common.dart';
import 'editor_screen.dart';

/// Camera + scrolling script so creators can film without memorising lines.
class TeleprompterScreen extends StatefulWidget {
  const TeleprompterScreen({super.key, required this.script, required this.projectId});
  final Script script;
  final String projectId;
  @override
  State<TeleprompterScreen> createState() => _TeleprompterScreenState();
}

class _TeleprompterScreenState extends State<TeleprompterScreen> {
  CameraController? _cam;
  List<CameraDescription> _cams = [];
  bool _front = true;
  bool _recording = false;
  double _speed = 30; // pixels per second
  double _fontSize = 26;
  final _scroll = ScrollController();
  Timer? _timer;
  String? _error;
  int _takes = 0;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _init();
  }

  Future<void> _init() async {
    try {
      _cams = await availableCameras();
      await _open();
    } catch (e) {
      setState(() => _error = 'Camera unavailable: $e');
    }
  }

  Future<void> _open() async {
    if (_cams.isEmpty) throw Exception('No camera found');
    final dir = _front ? CameraLensDirection.front : CameraLensDirection.back;
    final cam = _cams.firstWhere((c) => c.lensDirection == dir, orElse: () => _cams.first);
    final old = _cam;
    final c = CameraController(cam, ResolutionPreset.high, enableAudio: true);
    await c.initialize();
    await old?.dispose();
    if (mounted) setState(() => _cam = c);
  }

  void _startScroll() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!_scroll.hasClients) return;
      final next = _scroll.offset + _speed / 20;
      if (next >= _scroll.position.maxScrollExtent) return;
      _scroll.jumpTo(next);
    });
  }

  Future<void> _toggleRecord() async {
    final c = _cam;
    if (c == null) return;
    if (!_recording) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      await c.startVideoRecording();
      _startScroll();
      setState(() => _recording = true);
      return;
    }
    _timer?.cancel();
    final file = await c.stopVideoRecording();
    setState(() {
      _recording = false;
      _takes++;
    });
    if (!mounted) return;
    final s = context.read<AppState>();
    final p = s.projects.firstWhere((p) => p.id == widget.projectId);
    await s.upsertProject(p.copyWith(clips: [...p.clips, file.path]));
    if (mounted) showSnack(context, 'Take $_takes saved');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cam?.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _cam;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('Takes: $_takes'),
        actions: [
          IconButton(icon: const Icon(Icons.cameraswitch), onPressed: _recording ? null : () {
            _front = !_front;
            _open();
          }),
          TextButton(
            onPressed: _recording || _takes == 0 ? null : () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => EditorScreen(projectId: widget.projectId))),
            child: const Text('Edit →'),
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.white)))
          : c == null || !c.value.isInitialized
              ? const Center(child: CircularProgressIndicator())
              : Stack(fit: StackFit.expand, children: [
                  Center(child: CameraPreview(c)),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: MediaQuery.of(context).size.height * 0.32,
                    child: Container(
                      color: Colors.black54,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: SingleChildScrollView(
                        controller: _scroll,
                        child: Text('${widget.script.fullText}\n\n\n\n',
                            style: TextStyle(color: Colors.white, fontSize: _fontSize, height: 1.4, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  Positioned(left: 16, right: 16, bottom: 24, child: _controls()),
                ]),
    );
  }

  Widget _controls() => Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Icon(Icons.speed, color: Colors.white),
          Expanded(child: Slider(value: _speed, min: 10, max: 90, onChanged: (v) => setState(() => _speed = v))),
          const Icon(Icons.format_size, color: Colors.white),
          Expanded(child: Slider(value: _fontSize, min: 18, max: 40, onChanged: (v) => setState(() => _fontSize = v))),
        ]),
        GestureDetector(
          onTap: _toggleRecord,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: _recording ? 30 : 58,
                height: _recording ? 30 : 58,
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(_recording ? 6 : 30)),
              ),
            ),
          ),
        ),
      ]);
}
