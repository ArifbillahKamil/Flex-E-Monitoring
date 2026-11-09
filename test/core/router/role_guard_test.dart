import 'package:flex_e_monitor/core/router/role_guard.dart';
import 'package:flex_e_monitor/features/auth/domain/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const technician = AppUser(
    uid: 't',
    name: 'T',
    email: 't@demo',
    role: UserRole.teknisi,
  );
  const operator = AppUser(
    uid: 'o',
    name: 'O',
    email: 'o@demo',
    role: UserRole.operator,
  );
  test('melindungi rute internal sebelum login', () {
    expect(RoleGuard.redirect(null, '/fleet'), '/login');
    expect(RoleGuard.redirect(null, '/map'), '/login');
    expect(RoleGuard.redirect(null, '/'), isNull);
  });
  test('mengarahkan role ke beranda dan melindungi pengelolaan', () {
    expect(RoleGuard.redirect(technician, '/login'), '/home');
    expect(RoleGuard.redirect(operator, '/login'), '/fleet');
    expect(RoleGuard.redirect(technician, '/management'), '/home');
    expect(RoleGuard.redirect(technician, '/fleet'), '/home');
    expect(RoleGuard.redirect(operator, '/home'), '/fleet');
    expect(RoleGuard.redirect(operator, '/management'), isNull);
  });
}
