import '../../../core/session.dart';
import '../data/push_service.dart';

/// Signs this phone up for push notifications once someone is logged in.
class PushSync {
  PushSync(this._session, this._service) {
    _session.addListener(_onChange);
    _onChange();
  }

  final Session _session;
  final PushService _service;
  String? _registeredUid;

  void _onChange() {
    final uid = _session.userId;
    // Wait for the profile, which is where the phone's token is saved.
    if (uid == null || _session.profile == null) {
      if (uid == null) _registeredUid = null;
      return;
    }
    if (uid == _registeredUid) return;
    _registeredUid = uid;
    _service.register(uid);
  }

  void dispose() => _session.removeListener(_onChange);
}
