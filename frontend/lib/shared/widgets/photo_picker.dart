import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'snack.dart';

/// Photos are saved inside Firestore (free plan), where one document can
/// hold about 1 MB. Photos are shrunk when picked, so they stay well under
/// this size.
const maxPhotoBytes = 900 * 1024;

/// Asks whether to use the camera or the photo library, asks for permission
/// to use it, then returns the shrunk photo. Returns null if the person
/// cancelled, said no to the permission, or something went wrong.
///
/// [maxSize] is the longest side in pixels: 1280 keeps receipts readable,
/// while profile pictures only need about 512.
Future<Uint8List?> pickPhoto(
  BuildContext context, {
  String title = 'Add a photo',
  double maxSize = 1280,
}) async {
  final source = await _chooseSource(context, title, multiple: false);
  if (source == null || !context.mounted) return null;
  if (!await _askPermission(context, source)) return null;
  if (!context.mounted) return null;

  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: maxSize,
      maxHeight: maxSize,
      imageQuality: 60,
    );
    if (file == null || !context.mounted) return null;
    final photos = await _readPhotos(context, [file]);
    return photos.isEmpty ? null : photos.first;
  } on PlatformException {
    if (context.mounted) _showPickerError(context, source);
    return null;
  }
}

/// Like [pickPhoto], but lets the person add up to [max] photos at once:
/// several from the gallery, or one after another with the camera.
/// Returns an empty list if they cancelled.
Future<List<Uint8List>> pickPhotos(
  BuildContext context, {
  String title = 'Add photos',
  required int max,
  double maxSize = 1280,
}) async {
  if (max <= 0) return const [];
  final source = await _chooseSource(context, title, multiple: max > 1);
  if (source == null || !context.mounted) return const [];
  if (!await _askPermission(context, source)) return const [];
  if (!context.mounted) return const [];

  final picker = ImagePicker();
  try {
    if (source == ImageSource.gallery) {
      final files = max == 1
          ? [
              if (await picker.pickImage(
                      source: source,
                      maxWidth: maxSize,
                      maxHeight: maxSize,
                      imageQuality: 60)
                  case final file?)
                file,
            ]
          : await picker.pickMultiImage(
              maxWidth: maxSize,
              maxHeight: maxSize,
              imageQuality: 60,
              limit: max,
            );
      if (!context.mounted) return const [];
      final photos = await _readPhotos(context, files);
      // Older phones ignore the limit, so we keep only the first [max].
      return photos.take(max).toList();
    }

    // Camera: take a photo, then offer to take another until the person is
    // done or the limit is reached.
    final photos = <Uint8List>[];
    while (photos.length < max) {
      final file = await picker.pickImage(
        source: source,
        maxWidth: maxSize,
        maxHeight: maxSize,
        imageQuality: 60,
      );
      if (file == null || !context.mounted) break;
      photos.addAll(await _readPhotos(context, [file]));
      if (!context.mounted || photos.length >= max) break;
      if (!await _askTakeAnother(context, photos.length)) break;
    }
    return photos;
  } on PlatformException {
    if (context.mounted) _showPickerError(context, source);
    return const [];
  }
}

Future<ImageSource?> _chooseSource(BuildContext context, String title,
    {required bool multiple}) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(multiple ? 'Take photos' : 'Take photo'),
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            subtitle: multiple ? const Text('You can pick several') : null,
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
}

/// Reads the picked files, leaving out any that are too large to save.
Future<List<Uint8List>> _readPhotos(
    BuildContext context, List<XFile> files) async {
  final photos = <Uint8List>[];
  var tooLarge = 0;
  for (final file in files) {
    final bytes = await file.readAsBytes();
    if (bytes.length > maxPhotoBytes) {
      tooLarge++;
    } else {
      photos.add(bytes);
    }
  }
  if (tooLarge > 0 && context.mounted) {
    showSnack(
        context,
        tooLarge == 1
            ? 'One photo was too large and was skipped.'
            : '$tooLarge photos were too large and were skipped.');
  }
  return photos;
}

Future<bool> _askTakeAnother(BuildContext context, int count) async {
  final another = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(count == 1 ? '1 photo added' : '$count photos added'),
      content: const Text('Do you want to take another photo?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Done'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Take another'),
        ),
      ],
    ),
  );
  return another ?? false;
}

void _showPickerError(BuildContext context, ImageSource source) {
  // For example, the iOS Simulator has no camera.
  showSnack(
      context,
      source == ImageSource.camera
          ? 'The camera is not available on this device. Choose a photo '
              'from the gallery instead.'
          : 'Could not open your photos. Please try again.');
}

/// Shows the phone's permission popup the first time. If the person said no
/// before, the phone won't ask again, so we explain how to turn it on in
/// Settings instead.
Future<bool> _askPermission(BuildContext context, ImageSource source) async {
  final bool allowed;
  if (source == ImageSource.camera) {
    allowed = (await Permission.camera.request()).isGranted;
  } else if (Platform.isAndroid) {
    // Android 13 and newer use "photos"; older versions use "storage".
    final statuses = await [Permission.photos, Permission.storage].request();
    allowed =
        statuses.values.any((status) => status.isGranted || status.isLimited);
  } else {
    // "Limited" means the person picked only some photos, which is fine.
    final status = await Permission.photos.request();
    allowed = status.isGranted || status.isLimited;
  }
  if (allowed) return true;
  if (!context.mounted) return false;

  final what = source == ImageSource.camera ? 'camera' : 'photos';
  final openSettings = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Allow access to your $what'),
      content: Text('HomeSync needs access to your $what to add a picture. '
          'You can turn it on in Settings.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Open Settings'),
        ),
      ],
    ),
  );
  if (openSettings == true) await openAppSettings();
  return false;
}

/// Shows a photo full screen, with pinch to zoom.
void showPhotoFullScreen(BuildContext context, Uint8List photo,
    {String title = 'Photo'}) {
  Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: InteractiveViewer(maxScale: 5, child: Image.memory(photo)),
      ),
    ),
  ));
}

/// Shows several photos full screen. Swipe left and right to move between
/// them, and pinch to zoom.
void showPhotoGallery(BuildContext context, List<Uint8List> photos,
    {int initialIndex = 0, String title = 'Photo'}) {
  Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) =>
        _PhotoGallery(photos: photos, initialIndex: initialIndex, title: title),
  ));
}

class _PhotoGallery extends StatefulWidget {
  const _PhotoGallery(
      {required this.photos, required this.initialIndex, required this.title});

  final List<Uint8List> photos;
  final int initialIndex;
  final String title;

  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<_PhotoGallery> {
  late int _index = widget.initialIndex;
  late final _pages = PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.photos.length;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(count == 1
            ? widget.title
            : '${widget.title} ${_index + 1} of $count'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: PageView.builder(
        controller: _pages,
        itemCount: count,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) => Center(
          child: InteractiveViewer(
              maxScale: 5, child: Image.memory(widget.photos[index])),
        ),
      ),
    );
  }
}
