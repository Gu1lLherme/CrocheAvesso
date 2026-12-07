import 'package:equatable/equatable.dart';

import '../../../core/error/result.dart';
import '../../../core/utils/money.dart';

enum OptionType {
  yarn('yarn', 'Fio'),
  color('color', 'Cor'),
  size('size', 'Tamanho'),
  texture('texture', 'Textura');

  const OptionType(this.wire, this.label);
  final String wire;
  final String label;

  static OptionType fromWire(String? v) => values.firstWhere((t) => t.wire == v, orElse: () => yarn);
}

class CustomizationOption extends Equatable {
  const CustomizationOption({
    required this.id,
    required this.type,
    required this.name,
    this.hex,
    this.priceDelta = const Money.zero(),
    this.active = true,
    this.order = 0,
  });

  final String id;
  final OptionType type;
  final String name;
  final String? hex; // cor em "#RRGGBB"
  final Money priceDelta;
  final bool active;
  final int order;

  @override
  List<Object?> get props => [id, type, name, hex, priceDelta, active, order];
}

abstract interface class CustomizationRepository {
  Stream<List<CustomizationOption>> watch({bool onlyActive = true});
  Future<Result<void>> save(CustomizationOption option);
  Future<Result<void>> setActive(String id, bool active);
}
