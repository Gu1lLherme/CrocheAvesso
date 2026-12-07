import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/custom_request_repository_impl.dart';
import '../../domain/entities/custom_request.dart';
import '../../domain/entities/custom_request_status.dart';
import '../../domain/repositories/custom_request_repository.dart';

/// Versão dos termos aceitos no orçamento (manter igual a settings/public.termsVersion).
const termsVersion = '2026-12';

final customRequestRepositoryProvider = Provider<CustomRequestRepository>(
  (ref) => CustomRequestRepositoryImpl(
    ref.watch(firestoreProvider),
    ref.watch(storageProvider),
    ref.watch(functionsProvider),
  ),
);

final myRequestsProvider = StreamProvider.autoDispose<List<CustomRequest>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(customRequestRepositoryProvider).watchMine(uid);
});

final requestProvider = StreamProvider.autoDispose.family<CustomRequest?, String>(
  (ref, id) => ref.watch(customRequestRepositoryProvider).watch(id),
);

final messagesProvider = StreamProvider.autoDispose.family<List<ChatMessage>, String>(
  (ref, id) => ref.watch(customRequestRepositoryProvider).watchMessages(id),
);

class RequestStatusFilter extends Notifier<CustomRequestStatus?> {
  @override
  CustomRequestStatus? build() => null;
  void set(CustomRequestStatus? s) => state = s;
}

final requestStatusFilterProvider =
    NotifierProvider<RequestStatusFilter, CustomRequestStatus?>(RequestStatusFilter.new);

final adminRequestsProvider = StreamProvider.autoDispose<List<CustomRequest>>((ref) {
  final status = ref.watch(requestStatusFilterProvider);
  return ref.watch(customRequestRepositoryProvider).watchAll(status: status);
});
