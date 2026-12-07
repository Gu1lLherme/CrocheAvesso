import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'failure.dart';
import 'result.dart';

/// Converte qualquer exceção em `Result`/`Failure`: a UI nunca vê exceções cruas nem detalhes técnicos.
Future<Result<T>> guard<T>(Future<T> Function() action) async {
  try {
    return Success(await action());
  } catch (e) {
    return Err(failureFrom(e));
  }
}

/// Mensagem amigável para qualquer erro. Os detalhes técnicos só aparecem no console em modo debug.
Failure failureFrom(Object error) {
  if (kDebugMode) debugPrint('[erro] $error');
  return switch (error) {
    final Failure f => f,
    final FirebaseFunctionsException e => _fromFunctions(e.code, e.message),
    final FirebaseException e => _fromFirebase(e.code),
    _ => const UnexpectedFailure(),
  };
}

/// Mensagens vindas das nossas Cloud Functions já são escritas para o cliente (em português).
/// Para códigos "técnicos" (internal, unknown...) nunca repassamos o texto.
Failure _fromFunctions(String code, String? message) {
  final text = (message != null && message.trim().isNotEmpty && message.length <= 200) ? message.trim() : null;
  return switch (code) {
    'unauthenticated' => const PermissionFailure('Entre na sua conta para continuar.'),
    'permission-denied' => PermissionFailure(text ?? 'Você não tem permissão para isso.'),
    'not-found' => NotFoundFailure(text ?? 'Item não encontrado.'),
    'failed-precondition' || 'invalid-argument' || 'already-exists' || 'out-of-range' =>
      ValidationFailure(text ?? 'Não foi possível concluir. Confira os dados e tente novamente.'),
    'unavailable' || 'deadline-exceeded' => const NetworkFailure('Serviço indisponível no momento. Tente novamente.'),
    _ => const UnexpectedFailure(),
  };
}

/// Erros do Firestore/Storage: nunca repassamos o texto (pode citar índices, caminhos e regras).
Failure _fromFirebase(String code) => switch (code) {
      'permission-denied' || 'unauthenticated' => const PermissionFailure(),
      'unavailable' || 'network-request-failed' || 'deadline-exceeded' => const NetworkFailure(),
      'not-found' => const NotFoundFailure(),
      'canceled' || 'cancelled' => const UnexpectedFailure('Operação cancelada.'),
      _ => const UnexpectedFailure(),
    };
