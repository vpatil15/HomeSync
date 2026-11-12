import 'package:flutter/material.dart';

class BulletinHeader extends StatelessWidget {
  final VoidCallback onCreateActivity;

  const BulletinHeader({
    super.key,
    required this.onCreateActivity,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 20,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Bulletin Board',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: onCreateActivity,
            icon: Icon(
              Icons.add_rounded,
              color: theme.colorScheme.primary,
              size: 30,
            ),
            style: IconButton.styleFrom(
              backgroundColor:
                  theme.colorScheme.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}