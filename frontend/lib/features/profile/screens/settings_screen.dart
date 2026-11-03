

import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    this.onLogout,
  });

  final VoidCallback? onLogout;

  static const Color backgroundColor = Color(0xFFF2FAF6);
  static const Color primaryColor = Color(0xFF2D7067);
  static const Color cardColor = Color(0xFFF7F1FA);
  static const Color textColor = Color(0xFF222D2A);

  static const List<String> settingsOptions = [
    'Name',
    'Type',
    'Members',
    'House Photo',
    'City',
    'Postcode',
    'Country',
    'Currency',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              _buildProfileBanner(),
              _buildSettingsSection(context),
              _buildLogoutButton(context),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Page title
  Widget _buildHeader() {
    return Container(
      height: 110,
      color: Colors.white,
      alignment: Alignment.center,
      child: const Text(
        'Settings',
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  // Green banner and overlapping profile icon
  Widget _buildProfileBanner() {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              height: 220,
              width: double.infinity,
              color: primaryColor,
            ),
            Positioned(
              bottom: -35,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(38),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.account_circle_outlined,
                      size: 94,
                      color: Color(0xFF222124),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 4,
                      child: IconButton(
                        onPressed: () {
                          // TODO: Add profile photo editing.
                        },
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 29,
                          color: Color(0xFF222124),
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.all(3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 65),
      ],
    );
  }

  // Profile heading and household settings
  Widget _buildSettingsSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Profile',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 32),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: settingsOptions.map((option) {
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                  ),
                  minVerticalPadding: 16,
                  title: Text(
                    option,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF242126),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_right,
                    size: 28,
                    color: Color(0xFF4A4650),
                  ),
                  onTap: () {
                    _onSettingTap(context, option);
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // Placeholder for future settings functionality
  void _onSettingTap(BuildContext context, String option) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$option settings coming soon'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // Log out button
  Widget _buildLogoutButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 0),
      child: SizedBox(
        height: 64,
        child: ElevatedButton(
          onPressed: onLogout,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
            ),
          ),
          child: const Row(
            children: [
              Text(
                'Log Out',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Spacer(),
              Icon(Icons.arrow_right, size: 30),
            ],
          ),
        ),
      ),
    );
  }
}
