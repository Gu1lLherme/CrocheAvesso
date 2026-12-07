import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/money.dart';
import '../domain/entities/custom_request.dart';
import '../domain/entities/custom_request_status.dart';

abstract final class CustomRequestModel {
  static CustomRequest fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final s = (d['spec'] as Map<String, dynamic>?) ?? const {};
    final q = d['quote'] as Map<String, dynamic>?;
    return CustomRequest(
      id: doc.id,
      userId: d['userId'] as String,
      status: CustomRequestStatus.fromWire(d['status'] as String?),
      contactName: (d['contact']?['name'] as String?) ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      orderId: d['orderId'] as String?,
      spec: CustomSpec(
        pieceType: (s['pieceType'] as String?) ?? '',
        description: (s['description'] as String?) ?? '',
        yarn: s['yarnName'] as String?,
        colors: List<String>.from(s['colorNames'] as List? ?? const []),
        size: s['sizeText'] as String?,
        texture: s['textureName'] as String?,
        desiredDate: (s['desiredDate'] as Timestamp?)?.toDate(),
        budget: s['budgetText'] as String?,
        referenceImages: List<String>.from(s['referenceImages'] as List? ?? const []),
      ),
      quote: q == null
          ? null
          : Quote(
              amount: Money(q['amountCents'] as int),
              depositPercent: (q['depositPercent'] as int?) ?? 50,
              estimatedDays: (q['estimatedDays'] as int?) ?? 0,
              validUntil: (q['validUntil'] as Timestamp?)?.toDate(),
              notes: q['notes'] as String?,
            ),
    );
  }

  static Map<String, dynamic> specToMap(CustomSpec s, List<String> imageUrls) => {
        'pieceType': s.pieceType,
        'description': s.description,
        'yarnName': s.yarn,
        'colorNames': s.colors,
        'sizeText': s.size,
        'textureName': s.texture,
        'budgetText': s.budget,
        'desiredDate': s.desiredDate == null ? null : Timestamp.fromDate(s.desiredDate!),
        'referenceImages': imageUrls,
      };

  static ChatMessage messageFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return ChatMessage(
      id: doc.id,
      authorUid: d['authorUid'] as String,
      authorRole: (d['authorRole'] as String?) ?? 'customer',
      text: (d['text'] as String?) ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
