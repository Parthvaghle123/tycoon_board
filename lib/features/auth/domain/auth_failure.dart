/// An authentication error with a message that can be shown to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => 'AuthFailure: $message';
}

/// The user closed the sign-in sheet; not an error worth showing.
class AuthCancelled implements Exception {
  const AuthCancelled();
}
