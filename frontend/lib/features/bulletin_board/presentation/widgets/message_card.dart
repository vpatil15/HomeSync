import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../shared/widgets/photo_picker.dart';
import '../../../profile/widgets/member_avatar.dart';
import '../../data/bulletin_board_repository.dart';
import '../../models/bulletin_message.dart';

/// One message as a chat bubble. My messages sit on the right in the app's
/// main color; everyone else's sit on the left in a neutral color, with
/// their picture and name.
class MessageCard extends StatelessWidget {
  final BulletinMessage message;
  final String householdId;
  final BulletinBoardRepository repository;

  /// Whether the logged-in person wrote this message.
  final bool isMine;

  /// Show the author's name above the bubble (first message of a run of
  /// messages from the same person).
  final bool showName;

  /// Show the author's picture next to the bubble (last message of a run).
  final bool showAvatar;

  const MessageCard({
    super.key,
    required this.message,
    required this.householdId,
    required this.repository,
    this.isMine = false,
    this.showName = true,
    this.showAvatar = true,
  });

  static const _avatarRadius = 14.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background = isMine ? scheme.primary : scheme.surfaceContainerHigh;
    final foreground = isMine ? scheme.onPrimary : scheme.onSurface;
    final faded = foreground.withValues(alpha: 0.7);

    // Rounded corners, except a small "tail" corner near the sender.
    const round = Radius.circular(18);
    const tail = Radius.circular(4);
    final radius = BorderRadius.only(
      topLeft: round,
      topRight: round,
      bottomLeft: isMine || !showAvatar ? round : tail,
      bottomRight: isMine && showAvatar ? tail : round,
    );

    final bubble = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.72,
      ),
      child: Container(
        padding: message.hasPhoto
            ? const EdgeInsets.all(4)
            : const EdgeInsets.fromLTRB(12, 8, 12, 6),
        decoration: BoxDecoration(color: background, borderRadius: radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.hasPhoto)
              _MessagePhoto(
                messageId: message.id,
                stream: repository.watchMessagePhoto(householdId, message.id),
              ),
            if (message.text.isNotEmpty)
              Padding(
                padding: message.hasPhoto
                    ? const EdgeInsets.fromLTRB(8, 6, 8, 0)
                    : EdgeInsets.zero,
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: Text(
                    message.text,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: foreground, fontSize: 15),
                  ),
                ),
              ),
            Padding(
              padding: message.hasPhoto
                  ? const EdgeInsets.fromLTRB(8, 2, 8, 4)
                  : const EdgeInsets.only(top: 2),
              child: Text(
                formatMessageTime(message.createdAt),
                style: TextStyle(fontSize: 11, color: faded),
              ),
            ),
          ],
        ),
      ),
    );

    if (isMine) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: _avatarRadius * 2,
          child: showAvatar
              ? MemberAvatar(
                  householdId: householdId,
                  uid: message.authorId,
                  radius: _avatarRadius,
                  backgroundColor: scheme.primaryContainer,
                  fallback: Text(
                    message.authorName.isEmpty
                        ? '?'
                        : message.authorName[0].toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                )
              : null,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showName)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 2),
                  child: Text(
                    message.authorName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ),
              bubble,
            ],
          ),
        ),
      ],
    );
  }
}

/// "3:05 PM", or "Sending..." while the server has not stamped it yet.
String formatMessageTime(DateTime? date) {
  if (date == null) return 'Sending...';
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

/// "Today", "Yesterday", "Monday", or "Nov 24, 2026".
String formatMessageDay(DateTime day, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(day.year, day.month, day.day);
  final days = (today.difference(date).inHours / 24).round();
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  const weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
    'Sunday', //
  ];
  if (days > 1 && days < 7) return weekdays[date.weekday - 1];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

/// A small centered label between messages from different days.
class MessageDayDivider extends StatelessWidget {
  const MessageDayDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

// The photo attached to a message. Tap it to see it full screen.
//
// The photo always takes the same space, before and after it loads, so the
// chat never changes height while scrolling (that made long flings bounce
// up and down on iPhone). Photos already loaded are remembered, so they
// show straight away when scrolled back into view.
class _MessagePhoto extends StatefulWidget {
  final String messageId;
  final Stream<Uint8List?> stream;

  const _MessagePhoto({required this.messageId, required this.stream});

  static const width = 220.0;
  static const height = 220.0;

  /// Photos already downloaded, by message id.
  static final Map<String, Uint8List> _loaded = {};

  @override
  State<_MessagePhoto> createState() => _MessagePhotoState();
}

class _MessagePhotoState extends State<_MessagePhoto> {
  // Kept so rebuilding the list doesn't download the photo again.
  late final Stream<Uint8List?> _stream = widget.stream;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: _MessagePhoto.width,
      height: _MessagePhoto.height,
      child: StreamBuilder<Uint8List?>(
        stream: _stream,
        initialData: _MessagePhoto._loaded[widget.messageId],
        builder: (context, snapshot) {
          final photo = snapshot.data ?? _MessagePhoto._loaded[widget.messageId];
          if (snapshot.data != null) {
            _MessagePhoto._loaded[widget.messageId] = snapshot.data!;
          }

          if (photo == null) {
            return Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: snapshot.connectionState == ConnectionState.waiting
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.broken_image_outlined),
            );
          }

          return GestureDetector(
            onTap: () => showPhotoFullScreen(context, photo),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                photo,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
          );
        },
      ),
    );
  }
}
