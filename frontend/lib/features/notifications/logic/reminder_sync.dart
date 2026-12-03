import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/session.dart';
import '../data/reminder_service.dart';
import 'reminder_plan.dart';

/// Keeps the phone's scheduled reminders in step with the household's
/// chores and bills, and with the Settings switches. Runs whenever anything
/// in the session changes.
class ReminderSync {
  ReminderSync(this._session, this._service, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    _session.addListener(_onChange);
    _onChange();
  }

  final Session _session;
  final ReminderService _service;
  final DateTime Function() _clock;

  List<Reminder>? _scheduled;
  Timer? _debounce;
  bool _askedPermission = false;

  void _onChange() {
    // Many changes arrive together when the app starts, so wait a moment.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _sync);
  }

  Future<void> _sync() async {
    final profile = _session.profile;
    final reminders = _session.status == SessionStatus.ready && profile != null
        ? planReminders(
            now: _clock(),
            memberId: _session.currentMemberId,
            settings: profile.notifications,
            chores: _session.chores,
            bills: _session.bills,
            nameOf: (id) => _session.memberById(id)?.name ?? 'Someone',
          )
        : const <Reminder>[];
    if (listEquals(reminders, _scheduled)) return;
    _scheduled = reminders;

    try {
      if (reminders.isNotEmpty && !_askedPermission) {
        _askedPermission = true;
        await _service.requestPermission();
      }
      await _service.replaceAll(reminders);
    } on Object catch (e) {
      debugPrint('Could not schedule reminders: $e');
      _scheduled = null;
    }
  }

  void dispose() {
    _debounce?.cancel();
    _session.removeListener(_onChange);
  }
}
