import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/firebase_providers.dart';
import '../../data/shipping_config_repository.dart';
import '../../domain/checkout_request.dart';

final shippingConfigProvider = FutureProvider.autoDispose<ShippingConfig>((ref) async {
  final r = await ShippingConfigRepository(ref.watch(firestoreProvider)).load();
  return r.when(success: (c) => c, failure: (f) => throw f);
});
