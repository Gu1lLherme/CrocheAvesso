import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/entities/user_role.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/catalog/presentation/pages/catalog_page.dart';
import '../shared/widgets/placeholder_page.dart';

/// Rotas que exigem papel mínimo. Prefixo mais específico vence.
const _adminOnly = ['/admin/produtos', '/admin/personalizacao', '/admin/conteudo', '/admin/configuracoes', '/admin/usuarios'];

/// Decisão pura de redirecionamento (testável sem Flutter).
String? guardRoute({required String location, required UserRole role}) {
  final isAdminArea = location.startsWith('/admin');
  final isAccount = location.startsWith('/conta') ||
      location.startsWith('/checkout') ||
      location.startsWith('/encomenda');

  if ((isAccount || isAdminArea) && !role.isSignedIn) {
    return '/entrar?from=${Uri.encodeComponent(location)}';
  }
  if (isAdminArea && !role.canAccessBackoffice) return '/';
  if (_adminOnly.any(location.startsWith) && !role.canManageCatalog) return '/admin';
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(currentRoleProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    refreshListenable: refresh,
    redirect: (_, state) => guardRoute(
      location: state.uri.toString(),
      role: ref.read(currentRoleProvider),
    ),
    routes: [
      // Endpoint 1 · Home
      GoRoute(path: '/', builder: (_, _) => const PlaceholderPage('Início')),
      GoRoute(path: '/eventos', builder: (_, _) => const PlaceholderPage('Eventos')),
      GoRoute(path: '/encomenda/nova', builder: (_, _) => const PlaceholderPage('Nova encomenda')),
      // Endpoint 2 · Loja
      GoRoute(path: '/loja', builder: (_, _) => const CatalogPage()),
      GoRoute(path: '/loja/:slug', builder: (_, s) => PlaceholderPage('Produto ${s.pathParameters['slug']}')),
      GoRoute(path: '/carrinho', builder: (_, _) => const PlaceholderPage('Carrinho')),
      GoRoute(path: '/checkout', builder: (_, _) => const PlaceholderPage('Checkout')),
      GoRoute(path: '/entrar', builder: (_, _) => const PlaceholderPage('Entrar')),
      GoRoute(path: '/cadastrar', builder: (_, _) => const PlaceholderPage('Cadastrar')),
      GoRoute(path: '/conta/pedidos', builder: (_, _) => const PlaceholderPage('Meus pedidos')),
      GoRoute(path: '/conta/encomendas', builder: (_, _) => const PlaceholderPage('Minhas encomendas')),
      // Endpoint 3 · Admin
      GoRoute(path: '/admin', builder: (_, _) => const PlaceholderPage('Dashboard')),
      GoRoute(path: '/admin/pedidos', builder: (_, _) => const PlaceholderPage('Pedidos')),
      GoRoute(path: '/admin/encomendas', builder: (_, _) => const PlaceholderPage('Encomendas')),
      GoRoute(path: '/admin/produtos', builder: (_, _) => const PlaceholderPage('Produtos')),
      GoRoute(path: '/admin/personalizacao', builder: (_, _) => const PlaceholderPage('Personalização')),
      GoRoute(path: '/admin/conteudo', builder: (_, _) => const PlaceholderPage('Conteúdo')),
      GoRoute(path: '/admin/configuracoes', builder: (_, _) => const PlaceholderPage('Configurações')),
      GoRoute(path: '/admin/usuarios', builder: (_, _) => const PlaceholderPage('Usuários')),
    ],
  );
});
