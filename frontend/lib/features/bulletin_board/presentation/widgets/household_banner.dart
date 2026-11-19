import 'package:flutter/material.dart';

class HouseholdBanner extends StatelessWidget {
  const HouseholdBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildAvatar(context),
                Transform.translate(
                  offset: const Offset(-10, 0),
                  child: _buildAvatar(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.surface,
          width: 3,
        ),
      ),
      child: Icon(
        Icons.person_outline_rounded,
        size: 42,
        color: theme.colorScheme.primary,
      ),
    );
  }
}