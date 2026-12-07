import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../providers/auth_providers.dart';

/// Mostrada a quem está logado mas sem papel de gestão ao abrir `/admin`.
/// O papel vem do token: logo depois de receber a permissão é preciso renová-lo.
class AccessDeniedPage extends ConsumerStatefulWidget {
  const AccessDeniedPage({super.key});

  @override
  ConsumerState<AccessDeniedPage> createState() => _AccessDeniedPageState();
}

class _AccessDeniedPageState extends ConsumerState<AccessDeniedPage> {
  bool _busy = false;

  Future<void> _refresh() async {
    setState(() => _busy = true);
    await ref.read(authRepositoryProvider).refreshPermissions();
    if (!mounted) return;
    setState(() => _busy = false);
    // Se o papel mudou, o router leva ao /admin sozinho; senão avisamos.
    if (!ref.read(currentRoleProvider).canAccessBackoffice) {
      showMessage(context, 'Esta conta ainda não tem permissão de gestão.');
    }
  }

  Future<void> _signOutAndRetry() async {
    await ref.read(authRepositoryProvider).signOut();
    if (mounted) context.go('/entrar?from=%2Fadmin');
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Acesso restrito')),
      body: PageBody(
        maxWidth: 480,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const Icon(Icons.lock_outline, size: 48),
          const SizedBox(height: 12),
          Text('Esta área é só para a equipe.', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text('Você entrou como ${user?.email ?? ''} (perfil: ${user?.role.label ?? '—'}).'),
          const SizedBox(height: 8),
          const Text('Se você acabou de receber a permissão de gestão, atualize-a abaixo '
              'ou saia e entre novamente.'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _refresh,
            child: Text(_busy ? 'Atualizando…' : 'Atualizar permissões'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _busy ? null : _signOutAndRetry, child: const Text('Sair e entrar de novo')),
          TextButton(onPressed: () => context.go('/loja'), child: const Text('Voltar à loja')),
        ]),
      ),
    );
  }
}
