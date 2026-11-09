import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/demo_auth_repository.dart';
import '../domain/app_user.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => DemoAuthRepository(),
);

class AuthState {
  const AuthState({this.user, this.isLoading = false, this.failure});
  final AppUser? user;
  final bool isLoading;
  final AuthFailure? failure;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<void> login(String email, String password) async {
    if (state.isLoading) return;
    state = const AuthState(isLoading: true);
    final result = await ref
        .read(authRepositoryProvider)
        .signIn(email, password);
    if (!ref.mounted) return;
    state = AuthState(user: result.user, failure: result.failure);
  }

  void logout() => state = const AuthState();
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
