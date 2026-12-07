import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../providers/auth_providers.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Minha conta')),
      body: PageBody(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(user?.displayName ?? 'Cliente'),
            subtitle: Text(user?.email ?? ''),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Meus pedidos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/conta/pedidos'),
          ),
          ListTile(
            leading: const Icon(Icons.brush_outlined),
            title: const Text('Minhas encomendas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/conta/encomendas'),
          ),
          if (user?.role.canAccessBackoffice ?? false)
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Painel de gestão'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/admin'),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sair'),
            onTap: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) context.go('/loja');
            },
          ),
        ]),
      ),
    );
  }
}
