import 'package:flutter/material.dart';

/// Shows a short message at the bottom of the screen, replacing any
/// message that is already showing.
void showSnack(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));
}
