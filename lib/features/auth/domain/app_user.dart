enum UserRole { teknisi, operator }

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
  });
  final String uid;
  final String name;
  final String email;
  final UserRole role;
}

enum AuthFailure { invalidCredentials, storageUnavailable }

class AuthResult {
  const AuthResult.success(AppUser value) : user = value, failure = null;
  const AuthResult.failure(AuthFailure value) : failure = value, user = null;
  final AppUser? user;
  final AuthFailure? failure;
}

abstract interface class AuthRepository {
  Future<AuthResult> signIn(String email, String password);
}
