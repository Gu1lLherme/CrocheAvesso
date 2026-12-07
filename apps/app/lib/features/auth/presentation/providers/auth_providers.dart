import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/firebase_providers.dart';
import '../../data/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/user_role.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(firebaseAuthProvider), ref.watch(firestoreProvider)),
);

/// Usuário atual com papel lido da custom claim `role`. `null` = visitante.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(firebaseAuthProvider).idTokenChanges().asyncMap((user) async {
    if (user == null) return null;
    final token = await user.getIdTokenResult();
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      role: UserRole.fromClaim(token.claims?['role']),
    );
  });
});

final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authStateProvider).value);

final currentRoleProvider = Provider<UserRole>(
  (ref) => ref.watch(currentUserProvider)?.role ?? UserRole.visitor,
);
