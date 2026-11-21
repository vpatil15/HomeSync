import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';

/// A round picture of a household member. Shows their profile picture when
/// they have one, otherwise [fallback] (for example their initials).
class MemberAvatar extends StatefulWidget {
  const MemberAvatar({
    super.key,
    required this.householdId,
    required this.uid,
    required this.fallback,
    this.radius = 20,
    this.backgroundColor,
  });

  final String householdId;
  final String uid;
  final Widget fallback;
  final double radius;
  final Color? backgroundColor;

  @override
  State<MemberAvatar> createState() => _MemberAvatarState();
}

class _MemberAvatarState extends State<MemberAvatar> {
  StreamSubscription<Uint8List?>? _subscription;
  Timer? _retry;
  Uint8List? _photo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_subscription == null && _retry == null) _listen();
  }

  @override
  void didUpdateWidget(MemberAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid ||
        oldWidget.householdId != widget.householdId) {
      _photo = null;
      _listen();
    }
  }

  /// Firestore stops a live listener after an error (for example no
  /// internet, or access denied), so we listen again a little later instead
  /// of showing initials forever.
  void _listen() {
    _retry?.cancel();
    _retry = null;
    _subscription?.cancel();
    _subscription = AppScope.services(context)
        .users
        .watchPhoto(widget.householdId, widget.uid)
        .listen(
      (photo) {
        if (mounted) setState(() => _photo = photo);
      },
      onError: (Object _) {
        _subscription = null;
        _retry = Timer(const Duration(seconds: 5), () {
          if (mounted) _listen();
        });
      },
    );
  }

  @override
  void dispose() {
    _retry?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor,
      backgroundImage: photo == null ? null : MemoryImage(photo),
      child: photo == null ? widget.fallback : null,
    );
  }
}
