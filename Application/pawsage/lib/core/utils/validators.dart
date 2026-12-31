/// Form validators. Null return = valid, String return = error message.
class Validators {
  Validators._();

  static final _emailRe = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  // Pakistan mobile: 03001234567, 3001234567, +923001234567
  static final _phoneRe = RegExp(r'^(\+92|0)?3\d{9}$');

  static String? required(String? v, [String field = 'This field']) {
    if (v == null || v.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? fullName(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your full name';
    if (v.trim().length < 3) return 'Name is too short';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your email';
    if (!_emailRe.hasMatch(v.trim())) return 'Please enter a valid email address';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your phone number';
    final cleaned = v.replaceAll(RegExp(r'[\s-]'), '');
    if (!_phoneRe.hasMatch(cleaned)) return 'Enter a valid phone number';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Please enter a password';
    if (!PasswordRules.minLength(v)) return 'Minimum 8 characters';
    if (!PasswordRules.hasNumber(v)) return 'Add at least 1 number';
    if (!PasswordRules.hasSpecial(v)) return 'Add at least 1 special symbol';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (v) {
      if (v == null || v.isEmpty) return 'Please confirm your password';
      if (v != original()) return 'Passwords do not match';
      return null;
    };
  }
}

/// Password checklist UI (Set New Password screen) bhi yahi use karegi.
class PasswordRules {
  PasswordRules._();

  static bool minLength(String v) => v.length >= 8;
  static bool hasNumber(String v) => RegExp(r'\d').hasMatch(v);
  static bool hasSpecial(String v) =>
      RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/;~`]').hasMatch(v);
}
