

import 'package:flutter/material.dart';

class BulletinBoardScreen extends StatefulWidget {
  const BulletinBoardScreen({super.key});

  @override
  State<BulletinBoardScreen> createState() =>
      _BulletinBoardScreenState();
}

class _BulletinBoardScreenState
    extends State<BulletinBoardScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  static const Color backgroundColor = Color(0xFFF2FAF6);
  static const Color primaryColor = Color(0xFF2D746A);
  static const Color bannerColor = Color(0xFFE8F5EC);
  static const Color textColor = Color(0xFF222D2A);

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildHouseholdBanner(),
              _buildTabs(),
              const Expanded(
                child: TabBarView(
                  children: [
                    _MessagesTab(),
                    _ActivitiesTab(),
                  ],
                ),
              ),
              _buildMessageComposer(),
            ],
          ),
        ),
      ),
    );
  }

  // Header
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 20,
      ),
      child: Row(
        children: [
          const Spacer(),
          const Text(
            'Bulletin Board',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () {
              // TODO: Open the post creation screen.
            },
            icon: const Icon(
              Icons.arrow_upward_rounded,
              color: Color(0xFF53A76D),
              size: 30,
            ),
            style: IconButton.styleFrom(
              backgroundColor: bannerColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Household banner and member avatars
  Widget _buildHouseholdBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: bannerColor,
              borderRadius: BorderRadius.circular(28),
            ),
            // Add household information or an image here later.
          ),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildAvatar(),
                Transform.translate(
                  offset: const Offset(-10, 0),
                  child: _buildAvatar(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        color: bannerColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white,
          width: 3,
        ),
      ),
      child: const Icon(
        Icons.person_outline_rounded,
        size: 42,
        color: Color(0xFF7B9F84),
      ),
    );
  }

  // Messages and Activities tabs
  Widget _buildTabs() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: textColor,
          unselectedLabelColor: textColor,
          labelStyle: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
          indicatorColor: primaryColor,
          indicatorWeight: 4,
          dividerColor: Colors.transparent,
          tabs: [
            Tab(text: 'Messages'),
            Tab(text: 'Activities'),
          ],
        ),
      ),
    );
  }

  // Message input
  Widget _buildMessageComposer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: 'Your message ...',
                hintStyle: const TextStyle(
                  color: Color(0xFFA5ACA8),
                  fontSize: 20,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: const BorderSide(
                    color: Color(0xFF9AA9A2),
                    width: 1.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: const BorderSide(
                    color: Color(0xFF9AA9A2),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: _sendMessage,
            child: const Text(
              'Send',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _sendMessage() {
    final message = _messageController.text.trim();

    if (message.isEmpty) return;

    // TODO: Send the message to your repository/backend.
    // Clear the field once sending has been implemented.
    debugPrint('Message to send: $message');
    _messageController.clear();
  }
}

class _MessagesTab extends StatelessWidget {
  const _MessagesTab();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No messages yet',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ),
    );
  }
}

class _ActivitiesTab extends StatelessWidget {
  const _ActivitiesTab();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No activities yet',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ),
    );
  }
}
