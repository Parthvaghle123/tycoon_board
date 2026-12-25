class AppUser {
  const AppUser({
    required this.id,
    required this.isGuest,
    this.displayName,
    this.email,
    this.photoUrl,
  });

  final String id;
  final bool isGuest;
  final String? displayName;
  final String? email;
  final String? photoUrl;

  /// Best available name to show in the UI.
  String get label => isGuest ? 'Guest' : displayName ?? email ?? 'Player';
}
