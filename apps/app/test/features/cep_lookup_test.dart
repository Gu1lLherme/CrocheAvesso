import 'dart:convert';

import 'package:avesso_croche/core/error/failure.dart';
import 'package:avesso_croche/core/error/result.dart';
import 'package:avesso_croche/features/address/data/http_cep_lookup.dart';
import 'package:avesso_croche/features/address/domain/cep_address.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  test('ViaCEP preenche o endereço', () async {
    final calls = <String>[];
    final lookup = HttpCepLookup(
      MockClient((req) async {
        calls.add(req.url.host);
        return json({
          'cep': '49000-000',
          'logradouro': 'Rua São João',
          'bairro': 'Centro',
          'localidade': 'Aracaju',
          'uf': 'se',
        });
      }),
    );
    final r = await lookup.lookup('49000000');
    expect(
      (r as Success<CepAddress>).value,
      const CepAddress(zip: '49000000', street: 'Rua São João', district: 'Centro', city: 'Aracaju', uf: 'SE'),
    );
    expect(calls, ['viacep.com.br']);
  });

  test('CEP inexistente no ViaCEP não consulta a reserva', () async {
    final calls = <String>[];
    final lookup = HttpCepLookup(
      MockClient((req) async {
        calls.add(req.url.host);
        return json({'erro': true});
      }),
    );
    final r = await lookup.lookup('99999999');
    final f = (r as Err<CepAddress>).failure;
    expect(f, isA<ValidationFailure>());
    expect(f.message, HttpCepLookup.notFoundMessage);
    expect(calls, ['viacep.com.br']);
  });

  test('ViaCEP fora do ar: usa a BrasilAPI', () async {
    final lookup = HttpCepLookup(
      MockClient((req) async {
        if (req.url.host == 'viacep.com.br') return http.Response('erro', 503);
        return json({'cep': '49000000', 'state': 'SE', 'city': 'Aracaju', 'neighborhood': 'Centro', 'street': 'Rua A'});
      }),
    );
    final r = await lookup.lookup('49000000');
    expect((r as Success<CepAddress>).value.street, 'Rua A');
  });

  test('as duas fora do ar: mensagem amigável, sem detalhe técnico', () async {
    final lookup = HttpCepLookup(MockClient((req) async => throw http.ClientException('socket closed')));
    final r = await lookup.lookup('49000000');
    final f = (r as Err<CepAddress>).failure;
    expect(f, isA<NetworkFailure>());
    expect(f.message, isNot(contains('socket')));
  });

  test('CEP com formato inválido nem chega à rede', () async {
    var called = false;
    final lookup = HttpCepLookup(
      MockClient((req) async {
        called = true;
        return json({});
      }),
    );
    expect(await lookup.lookup('4900'), isA<Err<CepAddress>>());
    expect(called, isFalse);
  });
}
