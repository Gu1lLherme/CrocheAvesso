import 'package:avesso_croche/app/router.dart';
import 'package:avesso_croche/features/auth/domain/entities/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('visitante vai ao login em rota protegida, com retorno', () {
    expect(guardRoute(location: '/checkout', role: UserRole.visitor), startsWith('/entrar?from='));
  });
  test('cliente não acessa admin', () {
    expect(guardRoute(location: '/admin', role: UserRole.customer), '/');
  });
  test('staff não acessa área só-admin', () {
    expect(guardRoute(location: '/admin/produtos', role: UserRole.staff), '/admin');
    expect(guardRoute(location: '/admin/pedidos', role: UserRole.staff), isNull);
  });
  test('rotas públicas liberadas', () {
    expect(guardRoute(location: '/loja', role: UserRole.visitor), isNull);
  });
}
