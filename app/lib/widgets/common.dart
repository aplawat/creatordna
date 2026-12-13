import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../features/paywall_screen.dart';
import '../services/ai_service.dart';

AiClient aiOf(BuildContext context) {
  final s = context.read<AppState>();
  return createAiClient(proxyUrl: s.proxyUrl, appKey: s.appKey);
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> copyText(BuildContext context, String text, [String label = 'Copied']) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showSnack(context, label);
}

/// Returns true if the user may use [feature]; otherwise opens the paywall.
Future<bool> checkQuota(BuildContext context, String feature) async {
  final s = context.read<AppState>();
  if (s.canUse(feature)) return true;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen(reason: 'You have used today\'s free limit.')));
  return s.canUse(feature);
}

Color scoreColor(int score) => score >= 75
    ? const Color(0xFF16A34A)
    : score >= 50
        ? const Color(0xFFF59E0B)
        : const Color(0xFFDC2626);

class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 64, this.label});
  final int score;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = scoreColor(score);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(value: score / 100, strokeWidth: size / 10, color: c, backgroundColor: c.withValues(alpha: 0.15)),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$score', style: TextStyle(fontSize: size / 3.2, fontWeight: FontWeight.bold, color: c)),
          if (label != null) Text(label!, style: TextStyle(fontSize: size / 8)),
        ]),
      ]),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.title, required this.child, this.trailing, this.icon});
  final String title;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) ...[Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 8)],
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
            ?trailing,
          ]),
          const SizedBox(height: 8),
          child,
        ]),
      ),
    );
  }
}

class ChipList extends StatelessWidget {
  const ChipList(this.items, {super.key});
  final List<String> items;
  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: items.map((t) => Chip(label: Text(t), visualDensity: VisualDensity.compact)).toList(),
      );
}

/// Runs [task] while showing a spinner on the button; surfaces errors as a snackbar.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed, this.icon, this.filled = true});
  final String label;
  final Future<void> Function() onPressed;
  final IconData? icon;
  final bool filled;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } catch (e) {
      if (mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _busy
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(widget.icon ?? Icons.auto_awesome);
    final label = Text(widget.label);
    return widget.filled
        ? FilledButton.icon(onPressed: _busy ? null : _run, icon: icon, label: label)
        : OutlinedButton.icon(onPressed: _busy ? null : _run, icon: icon, label: label);
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}
