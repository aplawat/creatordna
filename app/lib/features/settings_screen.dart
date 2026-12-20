import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../services/insights.dart';
import '../services/subscription_service.dart';
import '../widgets/common.dart';
import 'feedback_sheet.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final AppState _s = context.read<AppState>();
  late final _url = TextEditingController(text: _s.proxyUrlOverride);
  late final _key = TextEditingController(text: _s.appKeyOverride);

  Future<void> _saveAndTest() async {
    await _s.setBackend(_url.text, _key.text);
    if (_s.proxyUrl.isEmpty) {
      if (mounted) showSnack(context, 'Demo mode on (no backend).');
      return;
    }
    final res = await http
        .get(Uri.parse('${_s.proxyUrl.replaceAll(RegExp(r'/+$'), '')}/health'), headers: {'X-App-Key': _s.appKey})
        .timeout(const Duration(seconds: 10));
    if (mounted) showSnack(context, res.statusCode == 200 ? 'Connected to AI backend' : 'Backend error ${res.statusCode}');
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text('This removes your DNA, ideas, scripts and projects from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await _s.resetAll();
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: Icon(s.isPro ? Icons.workspace_premium : Icons.lock_open),
          title: Text(s.isPro ? 'Pro plan' : 'Free plan'),
          subtitle: Text(s.isPro ? 'Unlimited everything' : 'Tap to start your 7-day free trial'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaywallScreen())),
        ),
        if (Insights.formsEnabled)
          ListTile(
            leading: const Icon(Icons.feedback_outlined),
            title: const Text('Send feedback'),
            subtitle: const Text('Tell us what to build next'),
            onTap: () => showFeedbackSheet(context),
          ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: const Text('Restore purchases'),
          onTap: () => context.read<SubscriptionService>().restore(),
        ),
        const Divider(),
        SectionCard(
          title: 'AI backend',
          icon: Icons.cloud_outlined,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(s.demoMode ? 'Status: demo mode (sample AI)' : 'Status: live AI at ${s.proxyUrl}'),
            if (AppConfig.proxyUrl.isNotEmpty) const Text('A backend is built into this app; fields below override it.'),
            const SizedBox(height: 8),
            TextField(controller: _url, decoration: const InputDecoration(labelText: 'Worker URL', hintText: 'https://creatordna.<you>.workers.dev')),
            const SizedBox(height: 8),
            TextField(controller: _key, obscureText: true, decoration: const InputDecoration(labelText: 'App key')),
            const SizedBox(height: 8),
            BusyButton(label: 'Save & test connection', icon: Icons.wifi_tethering, onPressed: _saveAndTest),
          ]),
        ),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.privacy_tip_outlined),
          title: Text('Privacy'),
          subtitle: Text('Your DNA, scripts and videos stay on this device. Text/audio is sent to the AI only when you tap an AI action. We count anonymous feature usage (no cookies, no content).'),
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: const Text('Delete all my data'),
          onTap: _reset,
        ),
        const AboutListTile(applicationName: 'CreatorDNA', applicationVersion: '1.0.0', icon: Icon(Icons.info_outline)),
      ]),
    );
  }
}
