import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/health_record_repository.dart';
import '../../domain/health_record.dart';

final healthRecordRepositoryProvider = Provider<HealthRecordRepository>(
  (ref) => HealthRecordRepository(ref.watch(supabaseProvider)),
);

/// The timeline of one pet (newest first).
final timelineProvider =
    FutureProvider.autoDispose.family<List<HealthRecord>, String>(
  (ref, petId) {
    // Reload if a different person signs in on this phone.
    ref.watch(currentUserProvider.select((u) => u.value?.id));
    return ref.watch(healthRecordRepositoryProvider).getTimeline(petId);
  },
  retry: (retryCount, error) => null,
);

/// One record, by id.
final recordProvider = FutureProvider.autoDispose.family<HealthRecord, String>(
  (ref, recordId) {
    ref.watch(currentUserProvider.select((u) => u.value?.id));
    return ref.watch(healthRecordRepositoryProvider).getRecord(recordId);
  },
  retry: (retryCount, error) => null,
);

