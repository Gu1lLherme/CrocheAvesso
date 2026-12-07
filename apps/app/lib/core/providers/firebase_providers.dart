import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Banco do Firestore usado pelo projeto (não é o `(default)`). Mantenha igual a `firebase.json`,
/// `functions/src/lib/admin.ts` e `scripts/firebase/*.mjs`.
const firestoreDatabaseId = 'avessodata';

/// Região das Cloud Functions (São Paulo). Deve ser a mesma do deploy.
const functionsRegion = 'southamerica-east1';

final firebaseAuthProvider = Provider<FirebaseAuth>((_) => FirebaseAuth.instance);
/// Cache local persistente (IndexedDB): na 2ª visita o catálogo aparece na hora, mesmo antes da rede.
final firestoreProvider = Provider<FirebaseFirestore>((_) {
  final db = FirebaseFirestore.instanceFor(app: Firebase.app(), databaseId: firestoreDatabaseId);
  db.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: 40 * 1024 * 1024);
  return db;
});
final storageProvider = Provider<FirebaseStorage>((_) => FirebaseStorage.instance);
final functionsProvider = Provider<FirebaseFunctions>(
  (_) => FirebaseFunctions.instanceFor(region: functionsRegion),
);
