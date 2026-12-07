import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/user_role.dart';

/// Usuário atual com papel lido da custom claim `role`. `null` = visitante.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return FirebaseAuth.instance.idTokenChanges().asyncMap((user) async {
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

final currentRoleProvider = Provider<UserRole>((ref) {
  final user = ref.watch(authStateProvider).value;
  return user?.role ?? UserRole.visitor;
});
