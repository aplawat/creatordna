import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../logic/originality.dart';
import '../services/ai_service.dart';
import '../services/youtube_service.dart';
import '../widgets/common.dart';
import 'script_editor_screen.dart';

class RadarScreen extends StatelessWidget {
  const RadarScreen({super.key});
  @override
  Widget build(BuildContext context) => const RadarPage();
}

class RadarPage extends StatefulWidget {
  const RadarPage({super.key, this.initialIdea});
  final Idea? initialIdea;
  @override
  State<RadarPage> createState() => _RadarPageState();
}

class _RadarPageState extends State<RadarPage> {
  late final _idea = TextEditingController(text: widget.initialIdea?.title);
  OriginalityResult? _result;
  List<Angle> _angles = [];
  bool _liveData = false;

  Future<void> _check() async {
    final text = _idea.text.trim();
    if (text.isEmpty) return;
    if (!await checkQuota(context, 'radar')) return;
    if (!mounted) return;
    final s = context.read<AppState>();
    final ai = aiOf(context);
    final yt = YouTubeService(s.proxyUrl, s.appKey);

    var titles = <String>[];
    if (yt.available) {
      try {
        titles = (await yt.searchShorts(text)).map((v) => v.title).toList();
      } catch (_) {}
    }
    final live = titles.isNotEmpty;
    if (titles.isEmpty) titles = demoCorpus(s.dna!.niche);

    List<double>? sims;
    final vectors = await ai.embed([text, ...titles]);
    if (vectors != null && vectors.length == titles.length + 1) {
      sims = vectors.skip(1).map((v) => cosine(vectors.first, v)).toList();
    }
    final result = evaluateOriginality(text, titles, embeddingSims: sims);
    final angles = await ai.angleShifts(s.dna!, text, titles);
    await s.recordUse('radar');
    if (widget.initialIdea != null) await s.updateIdea(widget.initialIdea!.copyWith(originality: result.score));
    if (!mounted) return;
    setState(() {
      _result = result;
      _angles = angles;
      _liveData = live;
    });
  }

  Widget _scoreCard(OriginalityResult r) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            ScoreRing(score: r.score, size: 88, label: 'original'),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.verdict, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(_liveData ? 'Compared with top YouTube Shorts right now' : 'Compared with sample niche data (demo)',
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Sameness Radar')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Check how crowded an idea is before you film it - and get angles only you can take.'),
        const SizedBox(height: 12),
        TextField(
          key: const Key('radar_input'),
          controller: _idea,
          minLines: 1,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Your idea or hook'),
        ),
        const SizedBox(height: 10),
        BusyButton(key: const Key('radar_check'), label: 'Check originality', icon: Icons.radar, onPressed: _check),
        if (r != null) ...[
          const SizedBox(height: 16),
          _scoreCard(r),
          if (r.clusters.isNotEmpty)
            SectionCard(
              title: 'What everyone is already saying',
              icon: Icons.groups,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: r.clusters
                    .map((c) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text('"${c.theme}" - ${c.count} videos, e.g. ${c.examples.first}'),
                        ))
                    .toList(),
              ),
            ),
          SectionCard(
            title: 'Angle shifts only you can make',
            icon: Icons.alt_route,
            child: Column(
              children: _angles
                  .map((a) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(a.title),
                        subtitle: Text(a.how),
                        trailing: IconButton(
                          tooltip: 'Write script',
                          icon: const Icon(Icons.edit_note),
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => ScriptEditorScreen.fromIdea(idea: a.title, ideaId: widget.initialIdea?.id ?? ''),
                          )),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ]),
    );
  }
}
