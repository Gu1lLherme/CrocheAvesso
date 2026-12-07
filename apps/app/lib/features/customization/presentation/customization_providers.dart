import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/customization_repository_impl.dart';
import '../domain/customization.dart';

final customizationRepositoryProvider = Provider<CustomizationRepository>(
  (ref) => CustomizationRepositoryImpl(ref.watch(firestoreProvider)),
);

final activeOptionsProvider = StreamProvider.autoDispose<List<CustomizationOption>>(
  (ref) => ref.watch(customizationRepositoryProvider).watch(),
);

final allOptionsProvider = StreamProvider.autoDispose<List<CustomizationOption>>(
  (ref) => ref.watch(customizationRepositoryProvider).watch(onlyActive: false),
);
