import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../widgets/common.dart';
import 'onboarding_screen.dart';
import 'paywall_screen.dart';
import 'settings_screen.dart';

class DnaScreen extends StatelessWidget {
  const DnaScreen({super.key});

  Widget _bullets(List<String> items) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((h) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('• $h'))).toList(),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = s.dna!;
    return Scaffold(
      appBar: AppBar(title: const Text('My Creator DNA'), actions: [
        IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              Text('${d.niche}${d.audience.isNotEmpty ? ' • for ${d.audience}' : ''}'),
              const SizedBox(height: 12),
              Text(d.differentiator.isEmpty ? 'Add captions and rebuild to discover your edge.' : d.differentiator,
                  style: const TextStyle(fontStyle: FontStyle.italic)),
            ]),
          ),
        ),
        if (!s.isPro)
          Card(
            child: ListTile(
              leading: const Icon(Icons.workspace_premium),
              title: const Text('Start your 7-day free trial'),
              subtitle: const Text('Unlimited ideas, Radar checks and exports'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen())),
            ),
          ),
        SectionCard(title: 'Voice', icon: Icons.record_voice_over, child: ChipList(d.voiceTraits)),
        SectionCard(title: 'Hooks that fit you', icon: Icons.bolt, child: _bullets(d.hookPatterns)),
        SectionCard(title: 'Content pillars', icon: Icons.view_column, child: ChipList(d.pillars)),
        SectionCard(title: 'Signature elements', icon: Icons.star_outline, child: _bullets(d.signatureIdeas)),
        if (d.stats.samples > 0)
          SectionCard(
            title: 'Measured from ${d.stats.samples} posts',
            icon: Icons.insights,
            child: Text('Avg ${d.stats.avgWords.toStringAsFixed(0)} words • ${d.stats.emojiRate.toStringAsFixed(1)} emoji/post • '
                'questions in ${(d.stats.questionRate * 100).round()}% • top words: ${d.stats.topWords.take(5).join(', ')}'),
          ),
        if (d.avoid.isNotEmpty) SectionCard(title: 'Never do', icon: Icons.block, child: ChipList(d.avoid)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.refresh),
          label: const Text('Edit inputs & rebuild DNA'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => OnboardingScreen(existing: d))),
        ),
      ]),
    );
  }
}
