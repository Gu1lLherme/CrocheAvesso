import 'package:avesso_croche/core/error/guard.dart';
import 'package:avesso_croche/core/error/result.dart';
import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

String messageOf(Result<void> r) => switch (r) {
      Err(:final failure) => failure.message,
      Success() => 'ok',
    };

void main() {
  test('mensagem das nossas Functions (em português) é repassada', () async {
    final r = await guard<void>(() async => throw FirebaseFunctionsException(
        code: 'failed-precondition', message: 'Estoque insuficiente para "Cesto".'));
    expect(messageOf(r), 'Estoque insuficiente para "Cesto".');
  });

  test('erro interno do servidor nunca vaza o texto', () async {
    final r = await guard<void>(() async => throw FirebaseFunctionsException(code: 'internal', message: 'TypeError: x is undefined at /workspace/lib/a.js:12'));
    expect(messageOf(r), isNot(contains('TypeError')));
    expect(messageOf(r), 'Algo deu errado. Tente novamente em instantes.');
  });

  test('erro do Firestore (índice, regras) nunca vaza o texto', () async {
    final r = await guard<void>(() async => throw FirebaseException(
        plugin: 'cloud_firestore', code: 'failed-precondition', message: 'The query requires an index. https://console.firebase.google.com/...'));
    expect(messageOf(r), isNot(contains('index')));
    expect(messageOf(r), isNot(contains('http')));
  });

  test('exceção qualquer vira mensagem genérica', () async {
    final r = await guard<void>(() async => throw StateError('detalhe interno'));
    expect(messageOf(r), isNot(contains('detalhe')));
  });

  test('sem conexão e sem permissão têm mensagens próprias', () async {
    expect(messageOf(await guard<void>(() async => throw FirebaseException(plugin: 'x', code: 'unavailable'))), 'Sem conexão. Tente novamente.');
    expect(messageOf(await guard<void>(() async => throw FirebaseException(plugin: 'x', code: 'permission-denied'))), 'Você não tem permissão para isso.');
  });
}
