import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/open_external.dart';
import '../../auth/domain/entities/user_role.dart';
import '../../auth/presentation/providers/auth_providers.dart';

class _Dest {
  const _Dest(this.label, this.icon, this.route, {this.adminOnly = false});
  final String label;
  final IconData icon;
  final String route;
  final bool adminOnly;
}

const _destinations = [
  _Dest('Dashboard', Icons.dashboard_outlined, '/admin'),
  _Dest('Pedidos', Icons.receipt_long_outlined, '/admin/pedidos'),
  _Dest('Encomendas', Icons.brush_outlined, '/admin/encomendas'),
  _Dest('Produtos', Icons.inventory_2_outlined, '/admin/produtos', adminOnly: true),
  _Dest('Personalização', Icons.palette_outlined, '/admin/personalizacao', adminOnly: true),
  _Dest('Conteúdo', Icons.edit_note_outlined, '/admin/conteudo', adminOnly: true),
  _Dest('Configurações', Icons.settings_outlined, '/admin/configuracoes', adminOnly: true),
  _Dest('Usuários', Icons.group_outlined, '/admin/usuarios', adminOnly: true),
];

/// Moldura do painel: trilho lateral no desktop, barra inferior + "Mais" no celular.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  List<_Dest> _visible(UserRole role) =>
      _destinations.where((d) => !d.adminOnly || role.canManageCatalog).toList();

  int _indexOf(List<_Dest> items) {
    // Rota mais específica vence ("/admin" só casa exatamente).
    var best = 0;
    for (var i = 0; i < items.length; i++) {
      final r = items[i].route;
      if (r == '/admin' ? location == '/admin' : location.startsWith(r)) best = i;
    }
    return best;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentRoleProvider);
    final items = _visible(role);
    final index = _indexOf(items);
    final wide = MediaQuery.sizeOf(context).width >= 900;

    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            extended: MediaQuery.sizeOf(context).width >= 1100,
            selectedIndex: index,
            onDestinationSelected: (i) => context.go(items[i].route),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Image.asset('assets/logo.png', width: 40, height: 40),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: IconButton(tooltip: 'Ver loja', onPressed: () => context.go('/loja'), icon: const Icon(Icons.storefront_outlined)),
                ),
              ),
            ),
            destinations: [for (final d in items) NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label))],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: child),
        ]),
      );
    }

    // Celular: 4 principais + "Mais".
    final main = items.take(4).toList();
    final more = items.skip(4).toList();
    final selected = index < main.length ? index : main.length;
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected.clamp(0, main.length),
        onDestinationSelected: (i) {
          if (i < main.length) return context.go(main[i].route);
          showModalBottomSheet<void>(
            context: context,
            builder: (ctx) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (final d in more)
                  ListTile(leading: Icon(d.icon), title: Text(d.label), onTap: () { Navigator.pop(ctx); context.go(d.route); }),
                ListTile(leading: const Icon(Icons.storefront_outlined), title: const Text('Ver loja'), onTap: () { Navigator.pop(ctx); context.go('/loja'); }),
                ListTile(leading: const Icon(Icons.home_outlined), title: const Text('Ir para o site'), onTap: () => openSamePage('/')),
              ]),
            ),
          );
        },
        destinations: [
          for (final d in main) NavigationDestination(icon: Icon(d.icon), label: d.label),
          const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Mais'),
        ],
      ),
    );
  }
}
