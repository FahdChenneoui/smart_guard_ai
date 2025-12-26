class AppConstants {
  // Firestore Collections
  static const String usersCollection = 'users';

  // SharedPreferences Keys
  static const String isLoggedInKey = 'isLoggedIn';
  static const String userIdKey = 'userId';

  // Validation
  static const int minPasswordLength = 6;

  // Error Messages
  static const String emailEmptyError = 'Please enter your email';
  static const String emailInvalidError = 'Please enter a valid email';
  static const String passwordEmptyError = 'Please enter your password';
  static const String passwordShortError =
      'Password must be at least 6 characters';
  static const String nameEmptyError = 'Please enter your name';
  static const String passwordMismatchError = 'Passwords do not match';

  // Regex
  static final RegExp emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
}
