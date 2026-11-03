import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/widgets/snack.dart';

/// Receipt photos are saved inside Firestore (free plan), where one document
/// can hold about 1 MB. Photos are shrunk when picked, so they stay well
/// under this size.
const maxReceiptBytes = 900 * 1024;

/// Asks whether to use the camera or the photo library, then returns the
/// shrunk photo, or null if the person cancelled or something went wrong.
Future<Uint8List?> pickReceiptPhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take photo'),
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return null;

  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 60,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > maxReceiptBytes) {
      if (context.mounted) {
        showSnack(context, 'This photo is too large. Please try another one.');
      }
      return null;
    }
    return bytes;
  } on PlatformException {
    if (context.mounted) {
      showSnack(
          context,
          source == ImageSource.camera
              ? 'The camera is not available. Check camera access in '
                  'Settings, or choose a photo from the gallery.'
              : 'Could not open your photos. Check photo access in Settings.');
    }
    return null;
  }
}

/// Shows a receipt photo full screen, with pinch to zoom.
void showReceiptFullScreen(BuildContext context, Uint8List photo) {
  Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Receipt'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: InteractiveViewer(maxScale: 5, child: Image.memory(photo)),
      ),
    ),
  ));
}
