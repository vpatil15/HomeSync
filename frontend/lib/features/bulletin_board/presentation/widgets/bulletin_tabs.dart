import 'package:flutter/material.dart';

class BulletinTabs extends StatelessWidget {
  final TabController controller;

  const BulletinTabs({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TabBar(
          controller: controller,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: theme.colorScheme.onSurface,
          unselectedLabelColor:
              theme.colorScheme.onSurfaceVariant,
          labelStyle: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
          indicatorColor: theme.colorScheme.primary,
          indicatorWeight: 4,
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(text: 'Messages'),
            Tab(text: 'Activities'),
          ],
        ),
      ),
    );
  }
}