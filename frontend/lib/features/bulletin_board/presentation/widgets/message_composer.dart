import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../../../../shared/widgets/photo_picker.dart';

class MessageComposer extends StatefulWidget {
  final Future<void> Function(String message, Uint8List? photo) onSend;

  const MessageComposer({
    super.key,
    required this.onSend,
  });

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final TextEditingController _controller = TextEditingController();

  bool _sending = false;

  // A photo picked but not sent yet.
  Uint8List? _photo;

  Future<void> _pickPhoto() async {
    final photo =
        await pickPhoto(context, title: 'Add a photo to your message');
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final message = _controller.text.trim();

    // A message can be just a photo, just text, or both.
    if ((message.isEmpty && _photo == null) || _sending) return;

    setState(() {
      _sending = true;
    });

    try {
      await widget.onSend(message, _photo);

      if (!mounted) return;

      _controller.clear();
      setState(() => _photo = null);
    } catch (e, stackTrace) {
      debugPrint('SEND MESSAGE ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to send message: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final scheme = theme.colorScheme;
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: BorderSide.none,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_photo != null) _buildPhotoPreview(theme),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Add a photo',
                onPressed: _sending ? null : _pickPhoto,
                icon: Icon(Icons.add_a_photo_outlined, color: scheme.primary),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  style: const TextStyle(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Message',
                    hintStyle: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 15,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: scheme.surfaceContainerHigh,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    border: pill,
                    enabledBorder: pill,
                    focusedBorder: pill,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                tooltip: 'Send',
                onPressed: _sending ? null : _sendMessage,
                icon: _sending
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // The picked photo, shown above the text box until it is sent
  Widget _buildPhotoPreview(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 0, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                _photo!,
                height: 90,
                width: 90,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              top: 2,
              right: 2,
              child: IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                tooltip: 'Remove photo',
                onPressed:
                    _sending ? null : () => setState(() => _photo = null),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
