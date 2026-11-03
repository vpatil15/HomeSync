import 'package:flutter/widgets.dart';

import 'app_services.dart';
import 'session.dart';

/// Makes the repositories and the session available to every screen.
///
/// In build methods:   final session = AppScope.session(context);
/// In button actions:  final session = AppScope.readSession(context);
///                     AppScope.services(context).chores.addChore(...)
///
/// Widgets that call AppScope.session rebuild whenever the session changes.
class AppScope extends InheritedNotifier<Session> {
  const AppScope({
    super.key,
    required this.appServices,
    required Session session,
    required super.child,
  }) : super(notifier: session);

  final AppServices appServices;

  static Session session(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  }

  /// Reads the session once, without rebuilding when it changes.
  static Session readSession(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
  }

  static AppServices services(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppScope>()!.appServices;
  }
}
