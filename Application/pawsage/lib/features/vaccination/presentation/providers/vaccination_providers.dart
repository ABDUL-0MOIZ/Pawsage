import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../data/datasources/vaccination_remote_data_source.dart';
import '../../data/repositories/vaccination_repository_impl.dart';
import '../../data/services/vaccination_reminder_service.dart';
import '../../domain/entities/vaccination_pet.dart';
import '../../domain/entities/vaccination_record.dart';
import '../../domain/repositories/vaccination_repository.dart';

final vaccinationRemoteDataSourceProvider =
    Provider<VaccinationRemoteDataSource>(
  (ref) => VaccinationRemoteDataSource(ref.watch(supabaseProvider)),
);

final vaccinationRepositoryProvider = Provider<VaccinationRepository>(
  (ref) => VaccinationRepositoryImpl(
    ref.watch(vaccinationRemoteDataSourceProvider),
  ),
);

final ownerPetsProvider = FutureProvider.autoDispose<List<VaccinationPet>>(
  (ref) => ref.watch(vaccinationRepositoryProvider).getOwnerPets(),
);

final vaccinationRecordsProvider = FutureProvider.autoDispose<List<VaccinationRecord>>(
  (ref) => ref.watch(vaccinationRepositoryProvider).getOwnerVaccinationRecords(),
);

final vaccinationReminderServiceProvider = Provider<VaccinationReminderService>(
  (ref) => VaccinationReminderService.instance,
);

