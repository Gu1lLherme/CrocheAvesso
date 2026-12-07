import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/input_masks.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/async_view.dart';
import '../providers/auth_providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.from});

  /// Rota para onde voltar após entrar.
  final String? from;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final r = await ref.read(authRepositoryProvider).signIn(email: _email.text, password: _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    r.when(
      success: (_) => context.go(widget.from ?? '/loja'),
      failure: (f) => showFailure(context, f),
    );
  }

  Future<void> _reset() async {
    if (_email.text.trim().isEmpty) {
      showMessage(context, 'Digite seu e-mail para receber o link de redefinição.');
      return;
    }
    final r = await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
    if (!mounted) return;
    r.when(
      success: (_) => showMessage(context, 'Enviamos um link para o seu e-mail.'),
      failure: (f) => showFailure(context, f),
    );
  }

  @override
  Widget build(BuildContext context) {
    final from = widget.from;
    return Scaffold(
      appBar: AppBar(title: const Text('Entrar')),
      body: PageBody(
        maxWidth: 440,
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(24), children: [
            Text('Bem-vinda de volta', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 24),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              inputFormatters: Masks.email,
              decoration: const InputDecoration(labelText: 'E-mail'),
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Senha'),
              validator: (v) => (v == null || v.isEmpty) ? 'Informe a senha' : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _reset, child: const Text('Esqueci a senha'))),
            const SizedBox(height: 8),
            FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Entrando…' : 'Entrar')),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go(from == null ? '/cadastrar' : '/cadastrar?from=${Uri.encodeComponent(from)}'),
              child: const Text('Criar conta'),
            ),
          ]),
        ),
      ),
    );
  }
}
