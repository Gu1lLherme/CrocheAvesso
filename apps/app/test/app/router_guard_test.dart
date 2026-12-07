import 'package:avesso_croche/app/router.dart';
import 'package:avesso_croche/features/auth/domain/entities/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('visitante vai ao login em rota protegida, com retorno', () {
    expect(guardRoute(location: '/checkout', role: UserRole.visitor), startsWith('/entrar?from='));
  });
  test('cliente logado em /admin vê a tela de acesso restrito; staff não fica nela', () {
    expect(guardRoute(location: '/admin', role: UserRole.customer), '/acesso-restrito');
    expect(guardRoute(location: '/acesso-restrito', role: UserRole.staff), '/admin');
    expect(guardRoute(location: '/acesso-restrito', role: UserRole.customer), isNull);
    expect(guardRoute(location: '/acesso-restrito', role: UserRole.visitor), startsWith('/entrar?from='));
  });
  test('staff não acessa área só-admin', () {
    expect(guardRoute(location: '/admin/produtos', role: UserRole.staff), '/admin');
    expect(guardRoute(location: '/admin/pedidos', role: UserRole.staff), isNull);
  });
  test('rotas públicas liberadas', () {
    expect(guardRoute(location: '/loja', role: UserRole.visitor), isNull);
  });
  test('raiz do app cai na loja (em produção "/" é a home estática)', () {
    expect(guardRoute(location: '/', role: UserRole.visitor), '/loja');
  });
  test('logado em /entrar volta para a rota de origem, sem open redirect', () {
    expect(guardRoute(location: '/entrar?from=%2Fcheckout', role: UserRole.customer), '/checkout');
    expect(guardRoute(location: '/entrar?from=%2F%2Fevil.com', role: UserRole.customer), '/loja');
    expect(guardRoute(location: '/entrar', role: UserRole.customer), '/loja');
  });
  test('admin acessa todas as áreas do painel', () {
    expect(guardRoute(location: '/admin/produtos/novo', role: UserRole.admin), isNull);
  });
}
