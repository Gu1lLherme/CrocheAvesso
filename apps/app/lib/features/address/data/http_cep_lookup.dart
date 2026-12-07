import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../domain/cep_address.dart';

/// Busca de CEP: ViaCEP (principal) e BrasilAPI (reserva, se o ViaCEP estiver fora do ar).
/// Ambas são gratuitas, sem chave e liberam CORS (funcionam direto do navegador).
class HttpCepLookup implements CepLookup {
  HttpCepLookup(this._client, {this.timeout = const Duration(seconds: 4)});
  final http.Client _client;
  final Duration timeout;

  static const notFoundMessage = 'CEP não encontrado. Confira o número ou preencha o endereço.';
  static const offlineMessage = 'Não conseguimos buscar o CEP agora. Preencha o endereço manualmente.';

  @override
  Future<Result<CepAddress>> lookup(String cep) async {
    if (!RegExp(r'^\d{8}$').hasMatch(cep)) return const Err(ValidationFailure('CEP inválido.'));
    try {
      return await _viaCep(cep);
    } on _NotFound {
      return const Err(ValidationFailure(notFoundMessage));
    } catch (_) {
      // ViaCEP indisponível: tenta a BrasilAPI.
      try {
        return await _brasilApi(cep);
      } on _NotFound {
        return const Err(ValidationFailure(notFoundMessage));
      } catch (_) {
        return const Err(NetworkFailure(offlineMessage));
      }
    }
  }

  Future<Result<CepAddress>> _viaCep(String cep) async {
    final res = await _client.get(Uri.parse('https://viacep.com.br/ws/$cep/json/')).timeout(timeout);
    if (res.statusCode == 400) throw _NotFound();
    if (res.statusCode != 200) throw Exception('viacep ${res.statusCode}');
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (j['erro'] == true || j['erro'] == 'true') throw _NotFound();
    return Success(
      CepAddress(
        zip: cep,
        street: _s(j['logradouro']),
        district: _s(j['bairro']),
        city: _s(j['localidade']),
        uf: _s(j['uf']).toUpperCase(),
      ),
    );
  }

  Future<Result<CepAddress>> _brasilApi(String cep) async {
    final res = await _client.get(Uri.parse('https://brasilapi.com.br/api/cep/v2/$cep')).timeout(timeout);
    if (res.statusCode == 404 || res.statusCode == 400) throw _NotFound();
    if (res.statusCode != 200) throw Exception('brasilapi ${res.statusCode}');
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return Success(
      CepAddress(
        zip: cep,
        street: _s(j['street']),
        district: _s(j['neighborhood']),
        city: _s(j['city']),
        uf: _s(j['state']).toUpperCase(),
      ),
    );
  }

  static String _s(Object? v) => (v is String ? v : '').trim();
}

class _NotFound implements Exception {}
