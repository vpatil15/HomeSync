import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'invite_email_service.dart';

/// Sends invitation emails through a free Google Apps Script
/// (backend/apps-script/Code.gs). The script checks the person's Firebase
/// login before sending, so nobody else can use it.
class AppsScriptInviteEmailService implements InviteEmailService {
  AppsScriptInviteEmailService({
    required this.scriptUrl,
    http.Client? client,
    FirebaseAuth? auth,
  })  : _client = client ?? http.Client(),
        _auth = auth;

  final String scriptUrl;
  final http.Client _client;
  final FirebaseAuth? _auth;

  @override
  bool get isConfigured => scriptUrl.isNotEmpty;

  @override
  Future<void> send({
    required String householdId,
    required String memberId,
  }) async {
    final idToken =
        await (_auth ?? FirebaseAuth.instance).currentUser?.getIdToken();
    if (idToken == null) {
      throw const InviteEmailException('Please log in again.');
    }

    final http.Response response;
    try {
      var reply = await _client
          .post(
            Uri.parse(scriptUrl),
            headers: {'Content-Type': 'text/plain'},
            body: jsonEncode({
              'idToken': idToken,
              'householdId': householdId,
              'memberId': memberId,
            }),
          )
          .timeout(const Duration(seconds: 30));
      // Apps Script answers a POST with a redirect to where the result is.
      final location = reply.headers['location'];
      if ((reply.statusCode == 302 || reply.statusCode == 303) &&
          location != null) {
        reply = await _client
            .get(Uri.parse(location))
            .timeout(const Duration(seconds: 30));
      }
      response = reply;
    } on Exception {
      throw const InviteEmailException(
          'No connection. The email was not sent.');
    }

    Map<String, dynamic>? result;
    try {
      result = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      result = null;
    }
    if (result?['ok'] != true) {
      throw InviteEmailException(result?['error'] as String? ??
          'The email could not be sent. Please try again.');
    }
  }
}
