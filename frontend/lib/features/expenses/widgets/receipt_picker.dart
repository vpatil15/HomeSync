import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/widgets/photo_picker.dart';

/// The most receipt photos one expense can have. Each photo is up to about
/// 1 MB, and one save can send at most 10 MB to Firestore.
const maxReceiptPhotos = 8;

/// Takes or chooses receipt photos, asking for camera or photo permission
/// first. [alreadyAdded] photos count towards [maxReceiptPhotos]. Returns an
/// empty list if the person cancelled.
Future<List<Uint8List>> pickReceiptPhotos(BuildContext context,
    {int alreadyAdded = 0}) {
  final left = maxReceiptPhotos - alreadyAdded;
  return pickPhotos(context,
      title: left == 1 ? 'Add 1 more receipt photo' : 'Add receipt photos',
      max: left);
}

/// Shows receipt photos full screen; swipe to see the others.
void showReceiptsFullScreen(BuildContext context, List<Uint8List> photos,
        {int initialIndex = 0}) =>
    showPhotoGallery(context, photos,
        initialIndex: initialIndex, title: 'Receipt');

/// A small square receipt photo with a remove button in the corner.
/// While [photo] is null (still loading) it shows a spinner.
class ReceiptThumbnail extends StatelessWidget {
  const ReceiptThumbnail({
    super.key,
    required this.photo,
    required this.onTap,
    required this.onRemove,
  });

  final Uint8List? photo;
  final VoidCallback? onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: photo == null
                ? ColoredBox(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: const Center(
                        child: SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2))),
                  )
                : InkWell(
                    onTap: onTap,
                    child: Image.memory(photo, fit: BoxFit.cover),
                  ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              tooltip: 'Remove photo',
              icon: const Icon(Icons.close),
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
