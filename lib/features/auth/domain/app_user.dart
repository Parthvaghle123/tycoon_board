class AppUser {
  const AppUser({
    required this.id,
    required this.isGuest,
    this.displayName,
    this.email,
  });

  final String id;
  final bool isGuest;
  final String? displayName;
  final String? email;
}
