import 'package:equatable/equatable.dart';

import '../../../core/error/result.dart';

/// Endereço devolvido pela busca de CEP. Campos podem vir vazios (CEP geral de cidade pequena).
class CepAddress extends Equatable {
  const CepAddress({
    required this.zip,
    required this.street,
    required this.district,
    required this.city,
    required this.uf,
  });
  final String zip;
  final String street;
  final String district;
  final String city;
  final String uf;

  @override
  List<Object?> get props => [zip, street, district, city, uf];
}

abstract interface class CepLookup {
  /// [cep] só com dígitos (8).
  Future<Result<CepAddress>> lookup(String cep);
}
