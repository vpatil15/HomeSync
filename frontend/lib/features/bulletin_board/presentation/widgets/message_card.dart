import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../shared/widgets/photo_picker.dart';
import '../../../profile/widgets/member_avatar.dart';
import '../../data/bulletin_board_repository.dart';
import '../../models/bulletin_message.dart';

class MessageCard extends StatelessWidget {
  final BulletinMessage message;
  final String householdId;
  final BulletinBoardRepository repository;

  const MessageCard({
    super.key,
    required this.message,
    required this.householdId,
    required this.repository,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MemberAvatar(
                householdId: householdId,
                uid: message.authorId,
                radius: 19,
                backgroundColor:
                    theme.colorScheme.surfaceContainerHighest,
                fallback: Icon(
                  Icons.person_outline,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message.authorName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                _formatDate(message.createdAt),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (message.text.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              message.text,
              style: theme.textTheme.bodyLarge,
            ),
          ],
          if (message.hasPhoto) ...[
            const SizedBox(height: 12),
            _MessagePhoto(
              stream: repository.watchMessagePhoto(
                householdId,
                message.id,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Just now';

    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '$hour:$minute $period';
    }

    return '${date.month}/${date.day}/${date.year}';
  }
}

// The photo attached to a message. Tap it to see it full screen.
class _MessagePhoto extends StatefulWidget {
  final Stream<Uint8List?> stream;

  const _MessagePhoto({required this.stream});

  @override
  State<_MessagePhoto> createState() => _MessagePhotoState();
}

class _MessagePhotoState extends State<_MessagePhoto> {
  // Kept so rebuilding the list doesn't download the photo again.
  late final Stream<Uint8List?> _stream = widget.stream;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<Uint8List?>(
      stream: _stream,
      builder: (context, snapshot) {
        final photo = snapshot.data;

        if (photo == null) {
          return Container(
            height: 180,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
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
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: Image.memory(
                photo,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      },
    );
  }
}
