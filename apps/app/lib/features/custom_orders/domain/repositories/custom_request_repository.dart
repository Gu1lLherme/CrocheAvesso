import '../../../../core/error/result.dart';
import '../../../catalog/domain/repositories/product_repository.dart';
import '../entities/custom_request.dart';
import '../entities/custom_request_status.dart';

abstract interface class CustomRequestRepository {
  // Cliente
  Stream<List<CustomRequest>> watchMine(String uid);
  Stream<CustomRequest?> watch(String id);
  Stream<List<ChatMessage>> watchMessages(String id);
  Future<Result<String>> submit({
    required String uid,
    required String contactName,
    required String contactEmail,
    required CustomSpec spec,
    List<NewImage> images = const [],
  });
  Future<Result<void>> sendMessage({required String requestId, required String uid, required String role, required String text});
  Future<Result<void>> acceptQuote(String requestId, {required String termsVersion});
  Future<Result<void>> declineQuote(String requestId);

  // Backoffice
  Stream<List<CustomRequest>> watchAll({CustomRequestStatus? status});
  Future<Result<void>> sendQuote(
    String requestId, {
    required int amountCents,
    required int depositPercent,
    required int estimatedDays,
    required int validityDays,
    String? notes,
  });
  Future<Result<void>> updateStatus(String requestId, CustomRequestStatus status);
}
