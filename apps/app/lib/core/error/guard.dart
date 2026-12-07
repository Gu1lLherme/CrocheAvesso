import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:firebase_core/firebase_core.dart';

import 'failure.dart';
import 'result.dart';

/// Converte exceções do Firebase em `Result`/`Failure`, para a UI nunca ver exceções cruas.
Future<Result<T>> guard<T>(Future<T> Function() action) async {
  try {
    return Success(await action());
  } on FirebaseFunctionsException catch (e) {
    return Err(_fromCode(e.code, e.message));
  } on FirebaseException catch (e) {
    return Err(_fromCode(e.code, e.message));
  } on Failure catch (f) {
    return Err(f);
  }
}

Failure _fromCode(String code, String? message) => switch (code) {
      'permission-denied' || 'unauthenticated' => const PermissionFailure(),
      'unavailable' || 'network-request-failed' => const NetworkFailure(),
      'not-found' => NotFoundFailure(message ?? 'Item não encontrado.'),
      'failed-precondition' || 'invalid-argument' || 'already-exists' =>
        ValidationFailure(message ?? 'Dados inválidos.'),
      _ => UnexpectedFailure(message ?? 'Algo deu errado.'),
    };
