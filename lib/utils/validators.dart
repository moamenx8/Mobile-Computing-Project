/// Form validators shared by the auth and profile screens.
class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your name.';
    if (v.length < 2) return 'Name must be at least 2 characters.';
    if (v.length > 50) return 'Name must be 50 characters or fewer.';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please enter your email.';
    if (!_email.hasMatch(v)) return 'Enter a valid email, e.g. name@uni.edu.eg';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter your password.';
    if (v.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  /// Photo URL is optional, but if given it must be an http(s) URL.
  static String? optionalImageUrl(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'Enter a full image link starting with https://';
    }
    return null;
  }

  static String? requiredField(String? value, String label) {
    if ((value?.trim() ?? '').isEmpty) return 'Please enter the $label.';
    return null;
  }
}

/// "Mariam Hassan" -> "MH", "ali" -> "A", "" -> "?"
String initialsFor(String name, {String fallbackEmail = ''}) {
  final source = name.trim().isNotEmpty ? name.trim() : fallbackEmail.trim();
  if (source.isEmpty) return '?';
  final parts = source
      .split(RegExp(r'[\s@._-]+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1 || name.trim().isEmpty) {
    return parts.first.firstChar.toUpperCase();
  }
  return (parts.first.firstChar + parts[1].firstChar)
      .toUpperCase();
}

extension on String {
  /// First user-perceived character (safe for Arabic and most scripts;
  /// avoids splitting a surrogate pair for emoji).
  String get firstChar {
    if (isEmpty) return '';
    final rune = runes.first;
    return String.fromCharCode(rune);
  }
}
