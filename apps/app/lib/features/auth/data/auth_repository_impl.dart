import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/guard.dart';
import '../../../core/error/result.dart';
import '../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._auth, this._db);
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Future<Result<void>> signIn({required String email, required String password}) =>
      _auth$(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<Result<void>> register({required String name, required String email, required String password}) =>
      _auth$(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        final user = cred.user!;
        await user.updateDisplayName(name.trim());
        // Regras exigem role == 'customer' na criação; o papel real vem da custom claim.
        await _db.collection(FirestorePaths.users).doc(user.uid).set({
          'displayName': name.trim(),
          'email': user.email,
          'role': 'customer',
          'disabled': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  @override
  Future<Result<void>> sendPasswordReset(String email) =>
      _auth$(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> refreshPermissions() async {
    await _auth.currentUser?.getIdToken(true);
  }

  Future<Result<void>> _auth$(Future<void> Function() action) async {
    try {
      await action();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Err(ValidationFailure(_message(e.code)));
    } catch (e) {
      // Falhas de rede/Firestore reaproveitam o mapeamento padrão.
      return Err(failureFrom(e));
    }
  }

  static String _message(String code) => switch (code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'E-mail ou senha incorretos.',
        'email-already-in-use' => 'Já existe uma conta com esse e-mail.',
        'weak-password' => 'Use uma senha com pelo menos 6 caracteres.',
        'invalid-email' => 'E-mail inválido.',
        'user-disabled' => 'Esta conta está desativada.',
        'too-many-requests' => 'Muitas tentativas. Aguarde um pouco e tente de novo.',
        'network-request-failed' => 'Sem conexão. Tente novamente.',
        _ => 'Não foi possível concluir. Tente novamente.',
      };
}
