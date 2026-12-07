import 'package:equatable/equatable.dart';

import '../../../../core/utils/money.dart';
import 'custom_request_status.dart';

class CustomSpec extends Equatable {
  const CustomSpec({
    required this.pieceType,
    required this.description,
    this.yarn,
    this.colors = const [],
    this.size,
    this.texture,
    this.desiredDate,
    this.budget,
    this.referenceImages = const [],
  });

  final String pieceType;
  final String description;
  final String? yarn;
  final List<String> colors;
  final String? size;
  final String? texture;
  final DateTime? desiredDate;
  final String? budget;
  final List<String> referenceImages;

  @override
  List<Object?> get props => [pieceType, description, yarn, colors, size, texture, desiredDate, budget, referenceImages];
}

class Quote extends Equatable {
  const Quote({
    required this.amount,
    required this.depositPercent,
    required this.estimatedDays,
    this.validUntil,
    this.notes,
  });

  final Money amount;
  final int depositPercent;
  final int estimatedDays;
  final DateTime? validUntil;
  final String? notes;

  Money get deposit => Money(amount.cents * depositPercent ~/ 100);

  @override
  List<Object?> get props => [amount, depositPercent, estimatedDays, validUntil];
}

class CustomRequest extends Equatable {
  const CustomRequest({
    required this.id,
    required this.userId,
    required this.status,
    required this.spec,
    required this.contactName,
    required this.createdAt,
    this.quote,
    this.orderId,
  });

  final String id;
  final String userId;
  final CustomRequestStatus status;
  final CustomSpec spec;
  final String contactName;
  final DateTime? createdAt;
  final Quote? quote;
  final String? orderId;

  @override
  List<Object?> get props => [id, status, quote, orderId];
}

class ChatMessage extends Equatable {
  const ChatMessage({required this.id, required this.authorUid, required this.authorRole, required this.text, this.createdAt});
  final String id;
  final String authorUid;
  final String authorRole;
  final String text;
  final DateTime? createdAt;

  bool get fromShop => authorRole == 'staff' || authorRole == 'admin';

  @override
  List<Object?> get props => [id, text];
}
