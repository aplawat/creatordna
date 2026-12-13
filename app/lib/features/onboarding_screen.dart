import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../logic/text_stats.dart';
import '../services/youtube_service.dart';
import '../widgets/common.dart';

/// Collects creator inputs and builds the first Creator DNA. Also reused for "Rebuild DNA".
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.existing});
  final CreatorDna? existing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _niche = TextEditingController(text: widget.existing?.niche);
  late final _audience = TextEditingController(text: widget.existing?.audience);
  late final _avoid = TextEditingController(text: widget.existing?.avoid.join(', '));
  late final _captions = TextEditingController(text: widget.existing?.sampleCaptions.join('\n\n'));
  late final _yt = TextEditingController(text: widget.existing?.youtubeHandle);
  late String _goal = widget.existing?.goal ?? 'Grow audience';

  static const goals = ['Grow audience', 'Get brand deals', 'Sell my product/service', 'Build authority'];

  List<String> get _captionList =>
      _captions.text.split(RegExp(r'\n\s*\n')).map((c) => c.trim()).where((c) => c.isNotEmpty).toList();

  Future<void> _importYouTube() async {
    final s = context.read<AppState>();
    final yt = YouTubeService(s.proxyUrl, s.appKey);
    if (!yt.available) {
      showSnack(context, 'YouTube import needs the AI backend (Settings). Paste captions instead.');
      return;
    }
    final videos = await yt.channelUploads(_yt.text);
    if (videos.isEmpty) throw Exception('No public videos found for that handle.');
    final text = videos.map((v) => '${v.title}\n${v.description}'.trim()).join('\n\n');
    setState(() => _captions.text = [_captions.text.trim(), text].where((t) => t.isNotEmpty).join('\n\n'));
    if (mounted) showSnack(context, 'Imported ${videos.length} videos');
  }

  Future<void> _build() async {
    if (!_form.currentState!.validate()) return;
    final state = context.read<AppState>();
    final ai = aiOf(context);
    final captions = _captionList;
    final draft = CreatorDna(
      name: _name.text.trim(),
      niche: _niche.text.trim(),
      audience: _audience.text.trim(),
      goal: _goal,
      avoid: _avoid.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      sampleCaptions: captions,
      stats: analyzeCaptions(captions),
      youtubeHandle: _yt.text.trim(),
    );
    final dna = await ai.buildDna(draft);
    await state.saveDna(dna);
    if (mounted && widget.existing != null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final demo = context.watch<AppState>().demoMode;
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Welcome to CreatorDNA' : 'Rebuild my DNA')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (widget.existing == null)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text('Tell us about you. We learn your voice so every idea, script and edit sounds like you - '
                  'and not like every other creator.'),
            ),
          if (demo)
            const Card(
              child: ListTile(
                leading: Icon(Icons.science_outlined),
                title: Text('Demo mode'),
                subtitle: Text('No AI backend set. Everything works with sample AI. Add yours in My DNA > Settings.'),
              ),
            ),
          const SizedBox(height: 8),
          TextFormField(
            key: const Key('name'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Your creator name'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('niche'),
            controller: _niche,
            decoration: const InputDecoration(labelText: 'Niche', hintText: 'e.g. budget fitness, skincare, personal finance'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _audience,
            decoration: const InputDecoration(labelText: 'Who is your audience?', hintText: 'e.g. busy college students'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _goal,
            decoration: const InputDecoration(labelText: 'Main goal'),
            items: goals.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
            onChanged: (v) => setState(() => _goal = v ?? _goal),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _avoid,
            decoration: const InputDecoration(labelText: 'Never do (comma separated)', hintText: 'e.g. clickbait, swearing'),
          ),
          const SizedBox(height: 20),
          Text('Teach us your voice', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(controller: _yt, decoration: const InputDecoration(labelText: 'YouTube @handle (optional)')),
            ),
            const SizedBox(width: 8),
            BusyButton(label: 'Import', icon: Icons.download, filled: false, onPressed: _importYouTube),
          ]),
          const SizedBox(height: 12),
          TextField(
            key: const Key('captions'),
            controller: _captions,
            minLines: 5,
            maxLines: 12,
            decoration: const InputDecoration(
              labelText: 'Paste 5-20 of your past captions or scripts',
              hintText: 'Separate each post with a blank line',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 24),
          BusyButton(key: const Key('build_dna'), label: 'Build my Creator DNA', icon: Icons.fingerprint, onPressed: _build),
        ]),
      ),
    );
  }
}
