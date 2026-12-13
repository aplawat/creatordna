import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../services/subscription_service.dart';

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, this.reason});
  final String? reason;

  static const _perks = [
    (Icons.lightbulb, 'Unlimited ideas in your voice'),
    (Icons.radar, 'Unlimited Sameness Radar checks + angle shifts'),
    (Icons.movie_edit, 'Unlimited AI rough cuts & caption exports'),
    (Icons.fingerprint, 'Creator DNA that keeps learning'),
  ];

  @override
  Widget build(BuildContext context) {
    final subs = context.watch<SubscriptionService>();
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('CreatorDNA Pro')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (reason != null)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(reason!, style: Theme.of(context).textTheme.titleMedium)),
        Text('Try Pro free for 7 days', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Cancel anytime in your store account before the trial ends and you won\'t be charged.'),
        const SizedBox(height: 16),
        ..._perks.map((p) => ListTile(leading: Icon(p.$1), title: Text(p.$2), contentPadding: EdgeInsets.zero)),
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
        else
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Subscriptions unavailable'),
              subtitle: Text(subs.error ?? 'Install from Google Play / App Store to subscribe.'),
            ),
          ),
        TextButton(onPressed: subs.loading ? null : subs.restore, child: const Text('Restore purchases')),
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
