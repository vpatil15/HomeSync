/// Settings that change between setups, kept in one place.
class AppConfig {
  /// The web app link of the Google Apps Script that emails invitations
  /// (see backend/apps-script/README.md). While it is empty, invitations are
  /// still saved and can be shared with the Share button, but no email is
  /// sent automatically.
  static const inviteEmailScriptUrl =
      'https://script.google.com/macros/s/AKfycbztX2fvGEvIk9gbFYqzW8BCE-al167Of4b0oQWZAhRhHuqthDCocBRvaSfiEDTeWde5Cw/exec';
}
