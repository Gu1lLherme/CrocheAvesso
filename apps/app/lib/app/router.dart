import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/admin_shell.dart';
import '../features/admin/presentation/pages/admin_options_page.dart';
import '../features/admin/presentation/pages/admin_orders_page.dart';
import '../features/admin/presentation/pages/admin_products_page.dart';
import '../features/admin/presentation/pages/admin_requests_page.dart';
import '../features/admin/presentation/pages/dashboard_page.dart';
import '../features/admin/presentation/pages/product_form_page.dart';
import '../features/auth/domain/entities/user_role.dart';
import '../features/auth/presentation/pages/access_denied_page.dart';
import '../features/auth/presentation/pages/account_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/register_page.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/cart/presentation/pages/cart_page.dart';
import '../features/catalog/presentation/pages/catalog_page.dart';
import '../features/catalog/presentation/pages/product_page.dart';
import '../features/checkout/presentation/pages/checkout_page.dart';
import '../features/checkout/presentation/pages/pix_page.dart';
import '../features/custom_orders/presentation/pages/my_requests_page.dart';
import '../features/custom_orders/presentation/pages/new_request_page.dart';
import '../features/custom_orders/presentation/pages/request_detail_page.dart';
import '../features/orders/presentation/pages/my_orders_page.dart';
import '../features/orders/presentation/pages/order_detail_page.dart';
import '../features/store/presentation/store_shell.dart';
import '../shared/widgets/placeholder_page.dart';

/// Áreas só para administrador (staff é redirecionado para /admin).
const _adminOnly = ['/admin/produtos', '/admin/personalizacao', '/admin/conteudo', '/admin/configuracoes', '/admin/usuarios'];

/// Decisão pura de redirecionamento (testável sem Flutter).
///
/// URLs públicas: `/` (home estática, servida pela Vercel), `/loja` e `/admin`.
String? guardRoute({required String location, required UserRole role}) {
  final path = Uri.parse(location).path;
  final isAdminArea = path.startsWith('/admin');
  final isProtected = path.startsWith('/conta') || path.startsWith('/checkout') || path.startsWith('/encomenda');

  if (path == '/') return '/loja'; // em produção a Vercel serve a home; isto cobre `flutter run`
  if ((isProtected || isAdminArea || path == '/acesso-restrito') && !role.isSignedIn) {
    return '/entrar?from=${Uri.encodeComponent(location)}';
  }
  // Logado sem permissão: explica (e permite atualizar o token) em vez de redirecionar em silêncio.
  if (isAdminArea && !role.canAccessBackoffice) return '/acesso-restrito';
  if (path == '/acesso-restrito' && role.canAccessBackoffice) return '/admin';
  if (_adminOnly.any(path.startsWith) && !role.canManageCatalog) return '/admin';
  if ((path == '/entrar' || path == '/cadastrar') && role.isSignedIn) {
    final from = Uri.parse(location).queryParameters['from'];
    return (from != null && from.startsWith('/') && !from.startsWith('//')) ? from : '/loja';
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(currentRoleProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    refreshListenable: refresh,
    redirect: (_, state) => guardRoute(location: state.uri.toString(), role: ref.read(currentRoleProvider)),
    errorBuilder: (_, s) => const PlaceholderPage('Página não encontrada'),
    routes: [
      // Endpoint 2 · Loja (a Home é a página estática em "/")
      ShellRoute(
        builder: (_, state, child) => StoreShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/loja', builder: (_, _) => const CatalogPage()),
          GoRoute(path: '/loja/:slug', builder: (_, s) => ProductPage(slug: s.pathParameters['slug']!)),
          GoRoute(path: '/carrinho', builder: (_, _) => const CartPage()),
          GoRoute(path: '/checkout', builder: (_, _) => const CheckoutPage()),
          GoRoute(path: '/checkout/pix/:orderId', builder: (_, s) => PixPage(orderId: s.pathParameters['orderId']!)),
          GoRoute(path: '/entrar', builder: (_, s) => LoginPage(from: s.uri.queryParameters['from'])),
          GoRoute(path: '/acesso-restrito', builder: (_, _) => const AccessDeniedPage()),
          GoRoute(path: '/cadastrar', builder: (_, s) => RegisterPage(from: s.uri.queryParameters['from'])),
          GoRoute(path: '/conta', builder: (_, _) => const AccountPage()),
          GoRoute(path: '/conta/pedidos', builder: (_, _) => const MyOrdersPage()),
          GoRoute(path: '/conta/pedidos/:id', builder: (_, s) => OrderDetailPage(orderId: s.pathParameters['id']!)),
          GoRoute(path: '/conta/encomendas', builder: (_, _) => const MyRequestsPage()),
          GoRoute(path: '/conta/encomendas/:id', builder: (_, s) => RequestDetailPage(requestId: s.pathParameters['id']!)),
          GoRoute(path: '/encomenda/nova', builder: (_, s) => NewRequestPage(baseProductSlug: s.uri.queryParameters['produto'])),
        ],
      ),
      // Endpoint 3 · Painel de gestão
      ShellRoute(
        builder: (_, state, child) => AdminShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/admin', builder: (_, _) => const DashboardPage()),
          GoRoute(path: '/admin/pedidos', builder: (_, _) => const AdminOrdersPage()),
          GoRoute(path: '/admin/pedidos/:id', builder: (_, s) => OrderDetailPage(orderId: s.pathParameters['id']!, backoffice: true)),
          GoRoute(path: '/admin/encomendas', builder: (_, _) => const AdminRequestsPage()),
          GoRoute(path: '/admin/encomendas/:id', builder: (_, s) => RequestDetailPage(requestId: s.pathParameters['id']!, backoffice: true)),
          GoRoute(path: '/admin/produtos', builder: (_, _) => const AdminProductsPage()),
          GoRoute(path: '/admin/produtos/novo', builder: (_, _) => const ProductFormPage()),
          GoRoute(path: '/admin/produtos/:id', builder: (_, s) => ProductFormPage(productId: s.pathParameters['id'])),
          GoRoute(path: '/admin/personalizacao', builder: (_, _) => const AdminOptionsPage()),
          GoRoute(path: '/admin/conteudo', builder: (_, _) => const PlaceholderPage('Conteúdo da home')),
          GoRoute(path: '/admin/configuracoes', builder: (_, _) => const PlaceholderPage('Configurações da loja')),
          GoRoute(path: '/admin/usuarios', builder: (_, _) => const PlaceholderPage('Usuários e papéis')),
        ],
      ),
    ],
  );
});
