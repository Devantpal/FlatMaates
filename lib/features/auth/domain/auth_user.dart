/// Authenticated application user representation.
final class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.fullName,
  });

  final String id;
  final String email;
  final String? fullName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser &&
          other.id == id &&
          other.email == email &&
          other.fullName == fullName;

  @override
  int get hashCode => Object.hash(id, email, fullName);
}
