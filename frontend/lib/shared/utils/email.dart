/// Emails identify people across the app (invites are sent by email), so
/// they are always compared in this trimmed, lowercase form.
String normalizeEmail(String email) => email.trim().toLowerCase();
