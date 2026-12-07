import 'package:avesso_croche/app/theme.dart';
import 'package:avesso_croche/core/error/failure.dart';
import 'package:avesso_croche/core/error/result.dart';
import 'package:avesso_croche/features/auth/domain/repositories/auth_repository.dart';
import 'package:avesso_croche/features/auth/presentation/pages/login_page.dart';
import 'package:avesso_croche/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuth implements AuthRepository {
  int signIns = 0;
  @override
  Future<Result<void>> signIn({required String email, required String password}) async {
    signIns++;
    return const Err(ValidationFailure('E-mail ou senha incorretos.'));
  }

  @override
  Future<Result<void>> register({required String name, required String email, required String password}) async => const Success(null);
  @override
  Future<Result<void>> sendPasswordReset(String email) async => const Success(null);
  @override
  Future<void> signOut() async {}
  @override
  Future<void> refreshPermissions() async {}
}

void main() {
  testWidgets('valida campos e mostra erro do servidor', (tester) async {
    final auth = FakeAuth();
    await tester.pumpWidget(ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: MaterialApp(theme: AppTheme.light(), home: const LoginPage()),
    ));

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();
    expect(find.text('Informe um e-mail válido'), findsOneWidget);
    expect(auth.signIns, 0);

    await tester.enterText(find.widgetWithText(TextFormField, 'E-mail'), 'a@b.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();
    await tester.pump();
    expect(auth.signIns, 1);
    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
  });
}
