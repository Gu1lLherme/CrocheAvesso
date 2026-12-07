import '../../../../core/error/result.dart';

abstract interface class AuthRepository {
  Future<Result<void>> signIn({required String email, required String password});
  Future<Result<void>> register({required String name, required String email, required String password});
  Future<Result<void>> sendPasswordReset(String email);
  Future<void> signOut();

  /// Força a renovação do token para ler o papel (custom claim) mais recente.
  Future<void> refreshPermissions();
}
