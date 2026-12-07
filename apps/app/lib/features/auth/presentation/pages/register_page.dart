import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_view.dart';
import '../providers/auth_providers.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key, this.from});
  final String? from;

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _accepted = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_accepted) {
      showMessage(context, 'Aceite os termos para continuar.');
      return;
    }
    setState(() => _busy = true);
    final r = await ref
        .read(authRepositoryProvider)
        .register(name: _name.text, email: _email.text, password: _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    r.when(
      success: (_) => context.go(widget.from ?? '/loja'),
      failure: (f) => showFailure(context, f),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Criar conta')),
        body: PageBody(
          maxWidth: 440,
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(24), children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome'),
                validator: (v) => (v == null || v.trim().length < 2) ? 'Informe seu nome' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-mail'),
                validator: (v) => (v == null || !v.contains('@')) ? 'Informe um e-mail válido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Senha', helperText: 'Mínimo de 6 caracteres'),
                validator: (v) => (v == null || v.length < 6) ? 'Mínimo de 6 caracteres' : null,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _accepted,
                onChanged: (v) => setState(() => _accepted = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: const Text('Li e aceito os termos de uso e a política de privacidade'),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Criando…' : 'Criar conta')),
              const SizedBox(height: 12),
              TextButton(onPressed: () => context.go('/entrar'), child: const Text('Já tenho conta')),
            ]),
          ),
        ),
      );
}
