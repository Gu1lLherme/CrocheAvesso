import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_stats.dart';

final dashboardStatsProvider = FutureProvider.autoDispose<DashboardStats>((ref) async {
  final r = await DashboardRepository(ref.watch(firestoreProvider)).load();
  return r.when(success: (s) => s, failure: (f) => throw f);
});
