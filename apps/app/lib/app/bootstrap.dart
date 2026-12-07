import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../features/auth/presentation/providers/auth_providers.dart';
import '../firebase_options.dart';
import 'app.dart';
import 'theme.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installErrorHandlers();
  usePathUrlStrategy(); // URLs limpas: /loja, /admin (sem #)
  await initializeDateFormatting('pt_BR');

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } on Object catch (e) {
    runApp(SetupNeededApp(error: kDebugMode ? '$e' : null));
    return;
  }

  // Aguarda o estado de login antes de montar o router: evita redirecionar um administrador para
  // /entrar durante o carregamento inicial. A escuta fica ativa (um `read(...future)` solto deixa o stream
  // pausado no Riverpod 3 e só terminaria no timeout). Visitante: responde em milissegundos.
  final container = ProviderContainer();
  final authReady = Completer<void>();
  container.listen(authStateProvider, (_, next) {
    if (!next.isLoading && !authReady.isCompleted) authReady.complete();
  }, fireImmediately: true);
  await authReady.future.timeout(const Duration(seconds: 3), onTimeout: () {});
  runApp(UncontrolledProviderScope(container: container, child: const AvessoCrocheApp()));
}

/// Tela exibida enquanto o Firebase não estiver configurado (ver docs/06-firebase-setup.md).
class SetupNeededApp extends StatelessWidget {
  const SetupNeededApp({super.key, this.error});

  /// Detalhe técnico: só é passado em modo debug (o visitante nunca vê).
  final String? error;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Crochê Avesso',
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(kDebugMode ? 'Firebase ainda não configurado' : 'Estamos com uma instabilidade',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  Text(kDebugMode
                      ? 'Rode `flutterfire configure` em apps/app para gerar lib/firebase_options.dart. '
                          'O passo a passo completo está em docs/06-firebase-setup.md.'
                      : 'Não conseguimos carregar a loja agora. Atualize a página em instantes.'),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    SelectableText(error!, style: const TextStyle(fontSize: 12)),
                  ],
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Erros não tratados vão para o console (e, no futuro, para um serviço de monitoramento);
/// a pessoa nunca vê pilha de erro. Telas quebradas mostram um aviso genérico em vez do quadro cinza.
void _installErrorHandlers() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (kDebugMode) {
      previous?.call(details);
    } else {
      debugPrint('[erro] ${details.exceptionAsString()}');
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[erro] $error');
    return true; // tratado: não propaga para o console do navegador em produção
  };
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const Material(
          color: Color(0xFFFBF8F2),
          child: Center(child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Não foi possível exibir esta parte da página.', textAlign: TextAlign.center),
          )),
        );
  }
}
