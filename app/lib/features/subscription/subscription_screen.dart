import 'package:flutter/material.dart';

import 'package:swipewardrobe/core/config/app_config.dart';
import 'package:swipewardrobe/state/app_state.dart';
import 'package:swipewardrobe/widgets/common.dart';

/// Subscription plans.
///
/// Honest by design: this build never activates Pro from the UI and
/// never simulates a payment. Until store billing is configured,
/// the buttons explain exactly what setup is missing.
class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key, required this.state});

  final AppState state;

  void _showBillingDialog(BuildContext context, String title) {
    final message = AppConfig.isBillingConfigured
        ? 'Store billing is configured; purchases complete through '
            'the store sheet in the production build. No payment was '
            'taken here.'
        : 'Billing is not configured in this build. Add the store '
            'product (PRO_PRODUCT_ID) and billing setup — see '
            'PRODUCTION_SETUP.md. No payment was taken.';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _planCard(
    BuildContext context, {
    required String name,
    required String price,
    required List<String> features,
    required bool isCurrent,
  }) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(name, style: theme.textTheme.titleLarge),
                ),
                if (isCurrent)
                  const Chip(
                    avatar: Icon(Icons.check, size: 18),
                    label: Text('Current plan'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(price, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            for (final feature in features)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_outline, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(feature)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final isPro = state.preferences.isPro;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const SectionHeader(
                title: 'Plans',
                subtitle: 'Pro is verified through the App Store / '
                    'Play Store — never switched on from this screen',
              ),
              const SizedBox(height: 12),
              _planCard(
                context,
                name: 'Free',
                price: 'Free forever',
                features: const [
                  'Wardrobe up to 50 pieces',
                  'Local outfit builder (Discover & Create)',
                  'On-device stylist',
                  'Planner, history and Style DNA',
                ],
                isCurrent: !isPro,
              ),
              const SizedBox(height: 12),
              _planCard(
                context,
                name: 'Pro',
                price: 'Subscription via the store',
                features: const [
                  'Unlimited wardrobe',
                  'Cloud sync when Supabase is configured',
                  'AI stylist & AI clothing recognition when '
                      'configured',
                  'Priority support',
                ],
                isCurrent: isPro,
              ),
              const SizedBox(height: 20),
              if (!isPro)
                FilledButton.icon(
                  onPressed: () =>
                      _showBillingDialog(context, 'Upgrade to Pro'),
                  icon: const Icon(Icons.workspace_premium_outlined),
                  label: const Text('Upgrade to Pro'),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    _showBillingDialog(context, 'Restore purchases'),
                icon: const Icon(Icons.restore),
                label: const Text('Restore purchases'),
              ),
            ],
          );
        },
      ),
    );
  }
}
