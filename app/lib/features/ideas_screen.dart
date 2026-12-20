import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/models.dart';
import '../services/insights.dart';
import '../widgets/common.dart';
import 'feedback_sheet.dart';
import 'radar_screen.dart';
import 'script_editor_screen.dart';

class IdeasScreen extends StatefulWidget {
  const IdeasScreen({super.key});
  @override
  State<IdeasScreen> createState() => _IdeasScreenState();
}

class _IdeasScreenState extends State<IdeasScreen> {
  final _dump = TextEditingController();
  bool _savedOnly = false;

  Future<void> _generate() async {
    if (!await checkQuota(context, 'ideas')) return;
    if (!mounted) return;
    final s = context.read<AppState>();
    final ideas = await aiOf(context).generateIdeas(
      s.dna!,
      count: 5,
      brainDump: _dump.text,
      avoid: s.ideas.map((i) => i.title).toList(),
    );
    await s.addIdeas(ideas);
    await s.recordUse('ideas', ideas.length);
    _dump.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ideas = _savedOnly ? s.ideas.where((i) => i.saved).toList() : s.ideas;
    final left = AppConfig.freeIdeasPerDay - s.usedToday('ideas');
    return Scaffold(
      appBar: AppBar(title: const Text('Idea Engine'), actions: [
        if (Insights.formsEnabled)
          IconButton(key: const Key('open_feedback'), tooltip: 'Send feedback', icon: const Icon(Icons.feedback_outlined), onPressed: () => showFeedbackSheet(context)),
        FilterChip(label: const Text('Saved'), selected: _savedOnly, onSelected: (v) => setState(() => _savedOnly = v)),
        const SizedBox(width: 8),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SectionCard(
          title: 'Brain-dump (optional)',
          icon: Icons.psychology_alt,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: _dump,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'What happened this week? A question a follower asked? A rant?'),
            ),
            const SizedBox(height: 10),
            BusyButton(key: const Key('generate_ideas'), label: 'Generate 5 ideas in my voice', onPressed: _generate),
            if (!s.isPro) Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Free: ${left.clamp(0, 99)} ideas left today', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
            ),
          ]),
        ),
        if (ideas.isEmpty)
          const EmptyState(icon: Icons.lightbulb_outline, title: 'No ideas yet', subtitle: 'Generate ideas built from your DNA and real life.')
        else
          ...ideas.map((i) => IdeaCard(idea: i)),
      ]),
    );
  }
}

class IdeaCard extends StatelessWidget {
  const IdeaCard({super.key, required this.idea});
  final Idea idea;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(idea.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
            if (idea.originality != null) ScoreRing(score: idea.originality!, size: 40),
            IconButton(
              icon: Icon(idea.saved ? Icons.bookmark : Icons.bookmark_border),
              onPressed: () => s.updateIdea(idea.copyWith(saved: !idea.saved)),
            ),
          ]),
          if (idea.hook.isNotEmpty) Text('"${idea.hook}"', style: const TextStyle(fontStyle: FontStyle.italic)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 4, children: [
            Chip(label: Text(idea.format), visualDensity: VisualDensity.compact),
            if (idea.pillar.isNotEmpty) Chip(label: Text(idea.pillar), visualDensity: VisualDensity.compact),
            Chip(label: Text('${idea.effort} effort'), visualDensity: VisualDensity.compact),
          ]),
          if (idea.whyYou.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Why you: ${idea.whyYou}', style: Theme.of(context).textTheme.bodySmall),
          ),
          Row(children: [
            TextButton.icon(
              icon: const Icon(Icons.radar),
              label: const Text('Check originality'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RadarPage(initialIdea: idea))),
            ),
            TextButton.icon(
              icon: const Icon(Icons.edit_note),
              label: const Text('Write script'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ScriptEditorScreen.fromIdea(idea: idea.title, ideaId: idea.id),
              )),
            ),
            const Spacer(),
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => s.deleteIdea(idea.id)),
          ]),
        ]),
      ),
    );
  }
}
