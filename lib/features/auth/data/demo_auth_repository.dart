import '../domain/app_user.dart';

class DemoAuthRepository implements AuthRepository {
  static const users = [
    AppUser(
      uid: 'demo-technician',
      name: 'Andreas Nababan',
      email: 'teknisi@flexe.demo',
      role: UserRole.teknisi,
    ),
    AppUser(
      uid: 'demo-operator',
      name: 'Abil Kamil',
      email: 'operator@flexe.demo',
      role: UserRole.operator,
    ),
  ];

  @override
  Future<AuthResult> signIn(String email, String password) async {
    for (final user in users) {
      if (user.email == email.trim().toLowerCase() && password == 'flexe123') {
        return AuthResult.success(user);
      }
    }
    return const AuthResult.failure(AuthFailure.invalidCredentials);
  }
}
