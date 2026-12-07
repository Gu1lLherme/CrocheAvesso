import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/open_external.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../cart/presentation/providers/cart_controller.dart';

/// Moldura da loja: links no topo em telas largas, barra inferior no celular.
class StoreShell extends ConsumerWidget {
  const StoreShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  static const _wideBreakpoint = 800.0;
  static const _labels = ['Início', 'Loja', 'Encomendar', 'Conta'];
  static const _icons = [Icons.home_outlined, Icons.storefront_outlined, Icons.brush_outlined, Icons.person_outline];

  int get _index {
    if (location.startsWith('/encomenda')) return 2;
    if (location.startsWith('/conta') || location.startsWith('/entrar') || location.startsWith('/cadastrar')) return 3;
    return 1;
  }

  void _go(BuildContext context, WidgetRef ref, int i) {
    final signedIn = ref.read(currentUserProvider) != null;
    switch (i) {
      case 0:
        openSamePage('/');
      case 1:
        context.go('/loja');
      case 2:
        context.go('/encomenda/nova');
      case 3:
        context.go(signedIn ? '/conta' : '/entrar');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;
    final count = ref.watch(cartCountProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: InkWell(
          onTap: () => openSamePage('/'),
          borderRadius: BorderRadius.circular(8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/logo.png', width: 34, height: 34),
            const SizedBox(width: 10),
            Text('Avesso', style: theme.textTheme.titleLarge?.copyWith(fontFamily: 'Fraunces', fontWeight: FontWeight.w600)),
          ]),
        ),
        actions: [
          if (wide)
            for (var i = 0; i < _labels.length; i++)
              TextButton(
                onPressed: () => _go(context, ref, i),
                child: Text(_labels[i], style: TextStyle(fontWeight: _index == i ? FontWeight.w800 : FontWeight.w500)),
              ),
          IconButton(
            tooltip: 'Carrinho',
            onPressed: () => context.go('/carrinho'),
            icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.shopping_bag_outlined)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: child,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => _go(context, ref, i),
              destinations: [
                for (var i = 0; i < _labels.length; i++) NavigationDestination(icon: Icon(_icons[i]), label: _labels[i]),
              ],
            ),
    );
  }
}
