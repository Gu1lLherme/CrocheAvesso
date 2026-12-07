/// Falhas tipadas do domínio. A UI nunca vê exceções de Firebase.
sealed class Failure {
  const Failure(this.message);
  final String message;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Sem conexão. Tente novamente.']);
}

final class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Você não tem permissão para isso.']);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Item não encontrado.']);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Algo deu errado. Tente novamente em instantes.']);
}
