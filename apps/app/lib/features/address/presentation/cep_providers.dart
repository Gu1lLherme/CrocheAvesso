import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/http_cep_lookup.dart';
import '../domain/cep_address.dart';

final cepLookupProvider = Provider<CepLookup>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return HttpCepLookup(client);
});
