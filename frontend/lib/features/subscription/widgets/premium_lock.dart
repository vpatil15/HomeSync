import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../premium.dart';
import '../screens/subscription_screen.dart';

/// Whether the logged-in person has Premium.
bool hasPremium(BuildContext context) =>
    AppScope.session(context).profile?.isPremium ?? false;

void openSubscription(BuildContext context) {
  Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SubscriptionScreen()));
}

/// Shows [child] for Premium members. For everyone else, [child] is blurred
/// behind a lock with the plan details, and cannot be used.
class PremiumLock extends StatelessWidget {
  const PremiumLock({super.key, required this.feature, required this.child});

  final PremiumFeature feature;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (hasPremium(context)) return child;
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        // The screen underneath, so people can see what they would get.
        IgnorePointer(child: ExcludeSemantics(child: child)),
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: ColoredBox(color: scheme.surface.withValues(alpha: 0.55)),
            ),
          ),
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: PremiumOffer(feature: feature),
          ),
        ),
      ],
    );
  }
}

/// The "Get the Subscription" card: what is locked, the price, and a button
/// to the Subscription screen.
class PremiumOffer extends StatelessWidget {
  const PremiumOffer({super.key, required this.feature, this.onOpen});

  final PremiumFeature feature;

  /// Called before the Subscription screen opens (for example to close a
  /// dialog).
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Card(
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: scheme.primaryContainer,
                child: Icon(Icons.lock_outline,
                    size: 28, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(height: 12),
              Text(
                'Get the Subscription',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '${feature.label} is part of HomeSync Premium.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              for (final f in PremiumFeature.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, size: 18, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          f.label,
                          style: TextStyle(
                            fontWeight: f == feature
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                premiumPriceLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.primary, fontWeight: FontWeight.w700),
              ),
              Text(
                'or $premiumYearlyLabel · $premiumYearlySavings',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.workspace_premium),
                  label: const Text('See Premium'),
                  onPressed: () {
                    onOpen?.call();
                    openSubscription(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
