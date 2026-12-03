/// A registered user of the app (one row of the `users` table).
///
/// The password is never stored on this object; see `AuthService` for how
/// credentials are kept.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
  });

  /// The user's primary key in the database.
  final int id;
  final String name;
  final String email;
  final DateTime createdAt;

  /// The first word of [name], used for friendly greetings.
  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  /// Up to two initials for the avatar, e.g. "Jane Doe" -> "JD".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}
