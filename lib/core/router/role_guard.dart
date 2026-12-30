import '../../features/auth/domain/app_user.dart';

abstract final class RoleGuard {
  static String? redirect(AppUser? user, String path) {
    final public = path == '/' || path == '/login';
    if (user == null) return public ? null : '/login';
    final home = user.role == UserRole.operator ? '/fleet' : '/home';
    if (public) return home;
    if (user.role == UserRole.teknisi &&
        (path == '/fleet' ||
            path == '/management' ||
            path == '/sensor-test' ||
            path.startsWith('/sensor-history/'))) {
      return '/home';
    }
    if (user.role == UserRole.operator && path == '/home') return '/fleet';
    return null;
  }
}
