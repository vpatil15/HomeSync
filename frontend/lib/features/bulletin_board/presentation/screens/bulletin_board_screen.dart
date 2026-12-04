import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/bulletin_board_repository.dart';
import '../../data/firebase_bulletin_board_repository.dart';

import '../../models/bulletin_message.dart';
import '../../models/bulletin_activity.dart';

import '../widgets/household_banner.dart';
import '../widgets/bulletin_tabs.dart';
import '../widgets/message_composer.dart';
import '../widgets/message_card.dart';
import '../widgets/activity_card.dart';
import '../widgets/create_activity_dialog.dart';

class BulletinBoardScreen extends StatefulWidget {
  final String householdId;
  final String userId;
  final String userName;

  final BulletinBoardRepository repository;

  BulletinBoardScreen({
    super.key,
    required this.householdId,
    required this.userId,
    required this.userName,
    BulletinBoardRepository? repository,
  }) : repository = repository ?? FirebaseBulletinBoardRepository();

  @override
  State<BulletinBoardScreen> createState() => _BulletinBoardScreenState();
}

class _BulletinBoardScreenState extends State<BulletinBoardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  late final Stream<List<BulletinMessage>> _messagesStream;
  late final Stream<List<BulletinActivity>> _activitiesStream;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 2,
      vsync: this,
    );

    _tabController.addListener(_onTabChanged);

    _messagesStream = widget.repository.watchMessages(
      widget.householdId,
    );

    _activitiesStream = widget.repository.watchActivities(
      widget.householdId,
    );
  }

  void _onTabChanged() {
    if (mounted && !_tabController.indexIsChanging) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String message, Uint8List? photo) async {
    debugPrint('HOUSEHOLD ID: ${widget.householdId}');
    debugPrint('USER ID: ${widget.userId}');
    debugPrint('USER NAME: ${widget.userName}');
    debugPrint('MESSAGE: $message');

    await widget.repository.sendMessage(
      householdId: widget.householdId,
      text: message,
      authorId: widget.userId,
      authorName: widget.userName,
      photo: photo,
    );
  }

  // Open activity creation dialog
  void _showCreateActivityDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return CreateActivityDialog(
          onCreate: (title, description) {
            return widget.repository.createActivity(
              householdId: widget.householdId,
              title: title,
              description: description,
              createdBy: widget.userId,
              creatorName: widget.userName,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const HouseholdBanner(),
            Row(
              children: [
                Expanded(
                  child: BulletinTabs(
                    controller: _tabController,
                  ),
                ),
                if (_tabController.index == 1)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: IconButton(
                      onPressed: _showCreateActivityDialog,
                      icon: const Icon(Icons.add),
                      tooltip: 'Add Activity',
                    ),
                  ),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildMessagesTab(),
                  _buildActivitiesTab(),
                ],
              ),
            ),
            if (_tabController.index == 0)
              MessageComposer(
                onSend: _sendMessage,
              ),
          ],
        ),
      ),
    );
  }

  // Messages tab
  Widget _buildMessagesTab() {
    final theme = Theme.of(context);

    return StreamBuilder<List<BulletinMessage>>(
      stream: _messagesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load messages.'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final messages = snapshot.data ?? [];

        if (messages.isEmpty) {
          return Center(
            child: Text(
              'No messages yet',
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        // Messages arrive newest first. The list is reversed, so the newest
        // sits at the bottom next to the text box, like a chat app.
        final now = DateTime.now();
        final items = <Widget>[];
        for (var i = 0; i < messages.length; i++) {
          final message = messages[i];
          final newer = i > 0 ? messages[i - 1] : null;
          final older = i + 1 < messages.length ? messages[i + 1] : null;
          final day = message.createdAt ?? now;
          final startsDay =
              older == null || !_sameDay(older.createdAt ?? now, day);

          // Several messages in a row from one person are grouped: name on
          // the first, picture on the last.
          final startsRun = startsDay || older.authorId != message.authorId;
          final endsRun = newer == null ||
              newer.authorId != message.authorId ||
              !_sameDay(newer.createdAt ?? now, day);

          items.add(Padding(
            // The key keeps each bubble's photo with the right message.
            key: ValueKey(message.id),
            padding: EdgeInsets.only(top: startsRun ? 10 : 2),
            child: MessageCard(
              message: message,
              householdId: widget.householdId,
              repository: widget.repository,
              isMine: message.authorId == widget.userId,
              showName: startsRun,
              showAvatar: endsRun,
            ),
          ));
          if (startsDay) {
            items.add(MessageDayDivider(
              key: ValueKey('day-${day.year}-${day.month}-${day.day}'),
              label: formatMessageDay(day, now),
            ));
          }
        }

        return ListView(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          children: items,
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Activities tab
  Widget _buildActivitiesTab() {
    final theme = Theme.of(context);

    return StreamBuilder<List<BulletinActivity>>(
      stream: _activitiesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load activities.'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final activities = snapshot.data ?? [];

        if (activities.isEmpty) {
          return Center(
            child: Text(
              'No activities yet',
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(24),
          itemCount: activities.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return ActivityCard(
              activity: activities[index],
            );
          },
        );
      },
    );
  }
}
