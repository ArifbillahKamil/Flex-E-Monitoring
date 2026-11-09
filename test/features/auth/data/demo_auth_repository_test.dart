import 'package:flex_e_monitor/features/auth/data/demo_auth_repository.dart';
import 'package:flex_e_monitor/features/auth/domain/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('role berasal dari akun demo yang cocok dengan email', () async {
    final repository = DemoAuthRepository();
    expect(
      (await repository.signIn(' OPERATOR@FLEXE.DEMO ', 'flexe123')).user?.role,
      UserRole.operator,
    );
    expect(
      (await repository.signIn('teknisi@flexe.demo', 'flexe123')).user?.role,
      UserRole.teknisi,
    );
    expect(
      (await repository.signIn('operator@flexe.demo', 'salah')).failure,
      AuthFailure.invalidCredentials,
    );
  });
}
