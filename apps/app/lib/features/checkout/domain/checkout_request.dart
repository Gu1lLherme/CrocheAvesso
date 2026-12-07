import '../../../core/utils/money.dart';

class ShippingAddress {
  const ShippingAddress({
    required this.recipient,
    required this.zip,
    required this.street,
    required this.number,
    required this.district,
    required this.city,
    required this.state,
    this.complement = '',
  });

  final String recipient, zip, street, number, district, city, state, complement;

  Map<String, dynamic> toMap() => {
        'recipient': recipient,
        'zip': zip,
        'street': street,
        'number': number,
        'complement': complement,
        'district': district,
        'city': city,
        'state': state,
      };
}

enum ShippingMethod { delivery, pickup }

/// Dados enviados à Function `createOrder`. O total é recalculado no servidor.
class CheckoutRequest {
  const CheckoutRequest({
    required this.items,
    required this.method,
    required this.payerName,
    required this.payerPhone,
    required this.cpf,
    this.address,
  });

  final List<({String productId, int qty})> items;
  final ShippingMethod method;
  final ShippingAddress? address;
  final String payerName, payerPhone, cpf;

  Map<String, dynamic> toMap() => {
        'items': [for (final i in items) {'productId': i.productId, 'qty': i.qty}],
        'shippingMethod': method.name,
        'address': address?.toMap(),
        'payer': {'name': payerName, 'phone': payerPhone, 'cpf': cpf},
      };
}

/// Configuração pública de frete (`settings/public`).
class ShippingConfig {
  const ShippingConfig({
    this.pickupEnabled = true,
    this.pickupAddress,
    this.rates = const [],
    this.freeOver,
  });

  final bool pickupEnabled;
  final String? pickupAddress;
  final List<({String label, List<String> ufs, Money price, int days})> rates;
  final Money? freeOver;

  /// Frete estimado para a UF (null = não entregamos lá).
  ({String label, Money price, int days})? rateFor(String uf, Money subtotal) {
    for (final r in rates) {
      if (r.ufs.isEmpty || r.ufs.contains(uf.toUpperCase())) {
        final free = freeOver != null && subtotal.cents >= freeOver!.cents;
        return (label: r.label, price: free ? const Money.zero() : r.price, days: r.days);
      }
    }
    return null;
  }

  bool get deliveryEnabled => rates.isNotEmpty;
}
