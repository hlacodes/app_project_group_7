class Validators {
  Validators._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _spam = RegExp(
    r'https?:|www\.|followers|\bfree\b|\bbuy\b|(.)\1{5,}',
    caseSensitive: false,
  );
  static final _bad = RegExp(
    r'\b(idiot|stupid|fuck|shit|dumb)\b',
    caseSensitive: false,
  );

  static bool isEmail(String v) => _email.hasMatch(v.trim());

  static String? email(String? v) =>
      isEmail(v ?? '') ? null : 'Enter a valid email.';

  static String? password(String? v) =>
      (v ?? '').length >= 6 ? null : 'Password needs 6+ characters.';

  static String? name(String? v) =>
      (v ?? '').trim().isEmpty ? 'Enter your name.' : null;

  static String? required(String? v, [String msg = 'Required.']) =>
      (v ?? '').trim().isEmpty ? msg : null;

  /// Upper-case, keep only A-Z, 0-9 and "-".
  static String normalizeCode(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9-]'), '');

  static bool isSpam(String text) =>
      text.isNotEmpty && (_spam.hasMatch(text) || _bad.hasMatch(text));
}
