import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../shared/widgets/snack.dart';
import '../premium.dart';

/// The plan details and, until payments are set up, a switch to turn
/// Premium on or off.
class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  Future<void> _setPremium(BuildContext context, bool on) async {
    final profile = AppScope.session(context).profile!;
    try {
      await AppScope.services(context)
          .users
          .updateProfile(profile.copyWith(isPremium: on));
      if (context.mounted) {
        showSnack(context, on ? 'Premium is on' : 'Premium is off');
      }
    } on Exception {
      if (context.mounted) showSnack(context, 'Could not save. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isPremium = AppScope.session(context).profile?.isPremium ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Subscription')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // ---------- The plan ----------
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [scheme.primary, scheme.tertiary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.workspace_premium, color: scheme.onPrimary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'HomeSync Premium',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: premiumMonthlyPrice,
                      style: theme.textTheme.displaySmall?.copyWith(
                          color: scheme.onPrimary,
                          fontWeight: FontWeight.w800),
                    ),
                    TextSpan(
                      text: ' USD / month',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: scheme.onPrimary),
                    ),
                  ]),
                ),
                Text(
                  'or $premiumYearlyLabel · $premiumYearlySavings',
                  style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onPrimary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  isPremium ? 'Your current plan' : 'You are on the Free plan',
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimary.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---------- The switch (until payments are set up) ----------
          Card(
            margin: EdgeInsets.zero,
            child: SwitchListTile(
              secondary: Icon(
                isPremium ? Icons.lock_open : Icons.lock_outline,
                color: isPremium ? scheme.primary : scheme.onSurfaceVariant,
              ),
              title: const Text('Premium'),
              subtitle: Text(isPremium
                  ? 'All screens are unlocked'
                  : 'Turn on to unlock the Premium screens'),
              value: isPremium,
              onChanged: (on) => _setPremium(context, on),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Payments are coming soon. For now, this switch turns Premium '
              'on or off for free.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),

          // ---------- What's included ----------
          _Heading('Included with Premium'),
          for (final feature in PremiumFeature.values)
            _FeatureRow(
              icon: feature.icon,
              title: feature.label,
              description: feature.description,
              trailing: Icon(
                isPremium ? Icons.check_circle : Icons.lock_outline,
                size: 20,
                color: isPremium ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          _Heading('Always free'),
          for (final (icon, title, description) in freeFeatures)
            _FeatureRow(
              icon: icon,
              title: title,
              description: description,
              trailing:
                  Icon(Icons.check_circle, size: 20, color: scheme.primary),
            ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        child: Icon(icon,
            size: 20,
            color: Theme.of(context).colorScheme.onSecondaryContainer),
      ),
      title: Text(title),
      subtitle: Text(description),
      trailing: trailing,
    );
  }
}
