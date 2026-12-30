import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/workspace_store.dart';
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
  AuthState build() {
    final uid = ref.read(workspaceControllerProvider).demoUid;
    return AuthState(
      user: DemoAuthRepository.users
          .where((user) => user.uid == uid)
          .firstOrNull,
    );
  }

  Future<void> login(String email, String password) async {
    if (state.isLoading) return;
    state = const AuthState(isLoading: true);
    final result = await ref
        .read(authRepositoryProvider)
        .signIn(email, password);
    if (!ref.mounted) return;
    final user = result.user;
    if (user == null) {
      state = AuthState(failure: result.failure);
      return;
    }
    final saved = await ref
        .read(workspaceControllerProvider.notifier)
        .commit((data) => data.copyWith(demoUid: user.uid));
    if (!ref.mounted) return;
    state = saved
        ? AuthState(user: user)
        : const AuthState(failure: AuthFailure.storageUnavailable);
  }

  Future<bool> logout() async {
    final saved = await ref
        .read(workspaceControllerProvider.notifier)
        .commit((data) => data.copyWith(clearLogin: true));
    if (saved && ref.mounted) state = const AuthState();
    return saved;
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
