import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/error/guard.dart';
import '../../../core/error/result.dart';
import '../../catalog/domain/repositories/product_repository.dart';
import '../domain/entities/custom_request.dart';
import '../domain/entities/custom_request_status.dart';
import '../domain/repositories/custom_request_repository.dart';
import 'custom_request_model.dart';

class CustomRequestRepositoryImpl implements CustomRequestRepository {
  const CustomRequestRepositoryImpl(this._db, this._storage, this._fn);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final FirebaseFunctions _fn;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(FirestorePaths.customRequests);

  @override
  Stream<List<CustomRequest>> watchMine(String uid) => _col
      .where('userId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(CustomRequestModel.fromDoc).toList());

  @override
  Stream<CustomRequest?> watch(String id) =>
      _col.doc(id).snapshots().map((d) => d.exists ? CustomRequestModel.fromDoc(d) : null);

  @override
  Stream<List<ChatMessage>> watchMessages(String id) => _col
      .doc(id)
      .collection('messages')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => s.docs.map(CustomRequestModel.messageFromDoc).toList());

  @override
  Future<Result<String>> submit({
    required String uid,
    required String contactName,
    required String contactEmail,
    required CustomSpec spec,
    List<NewImage> images = const [],
  }) =>
      guard(() async {
        final ref = _col.doc(); // id antes do upload: Storage usa customRequests/{id}/{uid}/...
        final urls = <String>[];
        for (final img in images) {
          final file = _storage.ref('customRequests/${ref.id}/$uid/${DateTime.now().microsecondsSinceEpoch}_${img.name}');
          await file.putData(Uint8List.fromList(img.bytes), SettableMetadata(contentType: img.contentType));
          urls.add(await file.getDownloadURL());
        }
        await ref.set({
          'userId': uid,
          'status': CustomRequestStatus.newRequest.wire,
          'contact': {'name': contactName, 'email': contactEmail},
          'spec': CustomRequestModel.specToMap(spec, urls),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return ref.id;
      });

  @override
  Future<Result<void>> sendMessage({
    required String requestId,
    required String uid,
    required String role,
    required String text,
  }) =>
      guard(() => _col.doc(requestId).collection('messages').add({
            'authorUid': uid,
            'authorRole': role,
            'text': text,
            'imageUrls': <String>[],
            'createdAt': FieldValue.serverTimestamp(),
          }));

  @override
  Future<Result<void>> acceptQuote(String requestId, {required String termsVersion}) => guard(
      () => _fn.httpsCallable('acceptQuote').call<void>({'requestId': requestId, 'termsVersion': termsVersion}));

  @override
  Future<Result<void>> declineQuote(String requestId) =>
      guard(() => _fn.httpsCallable('declineQuote').call<void>({'requestId': requestId}));

  @override
  Stream<List<CustomRequest>> watchAll({CustomRequestStatus? status}) {
    Query<Map<String, dynamic>> q = _col;
    if (status != null) q = q.where('status', isEqualTo: status.wire);
    return q
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map(CustomRequestModel.fromDoc).toList());
  }

  @override
  Future<Result<void>> sendQuote(
    String requestId, {
    required int amountCents,
    required int depositPercent,
    required int estimatedDays,
    required int validityDays,
    String? notes,
  }) =>
      guard(() => _fn.httpsCallable('sendQuote').call<void>({
            'requestId': requestId,
            'amountCents': amountCents,
            'depositPercent': depositPercent,
            'estimatedDays': estimatedDays,
            'validityDays': validityDays,
            if (notes != null && notes.isNotEmpty) 'notes': notes,
          }));

  @override
  Future<Result<void>> updateStatus(String requestId, CustomRequestStatus status) => guard(() =>
      _fn.httpsCallable('updateCustomRequestStatus').call<void>({'requestId': requestId, 'status': status.wire}));
}
