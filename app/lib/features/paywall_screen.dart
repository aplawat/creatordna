import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../services/insights.dart';
import '../services/subscription_service.dart';
import '../widgets/common.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key, this.reason});
  final String? reason;

  static const _perks = [
    (Icons.lightbulb, 'Unlimited ideas in your voice'),
    (Icons.radar, 'Unlimited Sameness Radar checks + angle shifts'),
    (Icons.movie_edit, 'Unlimited AI rough cuts & caption exports'),
    (Icons.fingerprint, 'Creator DNA that keeps learning'),
  ];

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(Insights.track(widget.reason == null ? 'paywall_view' : 'paywall_limit_hit'));
  }

  @override
  Widget build(BuildContext context) {
    final subs = context.watch<SubscriptionService>();
    final state = context.watch<AppState>();
    final waitlist = subs.products.isEmpty && Insights.formsEnabled;
    return Scaffold(
      appBar: AppBar(title: const Text('CreatorDNA Pro')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (widget.reason != null)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(widget.reason!, style: Theme.of(context).textTheme.titleMedium)),
        Text(waitlist ? 'Pro is coming soon' : 'Try Pro free for 7 days',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(waitlist
            ? 'Join the early-access list and get Pro free for your first month at launch.'
            : 'Cancel anytime in your store account before the trial ends and you won\'t be charged.'),
        const SizedBox(height: 16),
        ...PaywallScreen._perks.map((p) => ListTile(leading: Icon(p.$1), title: Text(p.$2), contentPadding: EdgeInsets.zero)),
        const SizedBox(height: 12),
        if (state.isPro)
          const Card(child: ListTile(leading: Icon(Icons.check_circle, color: Colors.green), title: Text('You are Pro. Thank you!')))
        else if (subs.products.isNotEmpty)
          ...subs.products.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FilledButton(
                  onPressed: subs.loading ? null : () => subs.buy(p),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  child: Text('Start free trial • then ${p.price} / ${p.id == AppConfig.yearlyProductId ? 'year' : 'month'}'),
                ),
              ))
        else if (waitlist)
          const WaitlistCard()
        else
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Subscriptions unavailable'),
              subtitle: Text(subs.error ?? 'Install from Google Play / App Store to subscribe.'),
            ),
          ),
        if (!kIsWeb) TextButton(onPressed: subs.loading ? null : subs.restore, child: const Text('Restore purchases')),
        if (kDebugMode && !state.isPro)
          OutlinedButton(
            key: const Key('debug_pro'),
            onPressed: () => state.setPro(true),
            child: const Text('Developer: unlock Pro (debug builds only)'),
          ),
        const SizedBox(height: 8),
        Text('Free plan: ${AppConfig.freeIdeasPerDay} ideas/day, ${AppConfig.freeRadarChecksPerDay} Radar checks/day, '
            '${AppConfig.freeExportsPerMonth} exports/month.', style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
      ]),
    );
  }
}

/// Collects email + willingness to pay before real subscriptions exist.
class WaitlistCard extends StatefulWidget {
  const WaitlistCard({super.key});
  @override
  State<WaitlistCard> createState() => _WaitlistCardState();
}

class _WaitlistCardState extends State<WaitlistCard> {
  final _email = TextEditingController();
  String? _price;

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<void> _join() async {
    final email = _email.text.trim();
    if (!_emailRe.hasMatch(email)) throw Exception('Enter a valid email.');
    if (_price == null) throw Exception('Pick what you would pay.');
    final ok = await Insights.submit('pro_waitlist', {'email': email, 'price': _price!});
    if (!ok) throw Exception('Could not join. Check your connection and try again.');
    unawaited(Insights.track('waitlist_joined'));
    if (mounted) await context.read<AppState>().setWaitlisted();
  }

  @override
  Widget build(BuildContext context) {
    if (context.watch<AppState>().waitlisted) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.mark_email_read, color: Colors.green),
          title: Text("You're on the early-access list"),
          subtitle: Text("We'll email you when Pro launches."),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            key: const Key('waitlist_email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Your email'),
          ),
          const SizedBox(height: 12),
          Text('What would you pay for Pro?', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: AppConfig.proPriceOptions
                .map((p) => ChoiceChip(label: Text(p), selected: _price == p, onSelected: (_) => setState(() => _price = p)))
                .toList(),
          ),
          const SizedBox(height: 12),
          BusyButton(key: const Key('join_waitlist'), label: 'Get early access', icon: Icons.workspace_premium, onPressed: _join),
        ]),
      ),
    );
  }
}
