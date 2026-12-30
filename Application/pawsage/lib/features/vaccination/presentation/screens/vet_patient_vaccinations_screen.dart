import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../../core/constants/app_colors.dart';

final _acceptedPatientVaccinationsProvider =
    FutureProvider.autoDispose<List<_VetPatientVaccinations>>((ref) async {
  final db = ref.watch(supabaseProvider);
  final vetId = db.auth.currentUser?.id;
  if (vetId == null) throw StateError('Please sign in again.');

  final requests = await db
      .from('consultation_requests')
      .select('pet_id, pets!inner(id,name,species,breed,age,weight)')
      .eq('vet_id', vetId)
      .eq('status', 'accepted');

  final petsById = <String, Map<String, dynamic>>{};
  for (final row in requests) {
    final pet = Map<String, dynamic>.from(row['pets'] as Map);
    petsById[pet['id'] as String] = pet;
  }
  if (petsById.isEmpty) return const [];

  final records = await db
      .from('vaccination_records')
      .select('id,pet_id,vaccine_name,dose_date,next_due_date,veterinarian_name,clinic_name,notes,is_owner_reported')
      .inFilter('pet_id', petsById.keys.toList())
      .order('dose_date', ascending: false);

  final grouped = <String, List<Map<String, dynamic>>>{};
  for (final raw in records) {
    final record = Map<String, dynamic>.from(raw);
    final petId = record['pet_id'] as String;
    grouped.putIfAbsent(petId, () => []).add(record);
  }

  return petsById.entries
      .map((entry) => _VetPatientVaccinations(
            pet: entry.value,
            records: grouped[entry.key] ?? const [],
          ))
      .toList()
    ..sort((a, b) => (a.pet['name'] as String)
        .toLowerCase()
        .compareTo((b.pet['name'] as String).toLowerCase()));
});

class VetPatientVaccinationsScreen extends ConsumerWidget {
  const VetPatientVaccinationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patients = ref.watch(_acceptedPatientVaccinationsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Patient Vaccinations'),
        backgroundColor: AppColors.background,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(_acceptedPatientVaccinationsProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: patients.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 42),
                const SizedBox(height: 12),
                const Text('Could not load patient vaccination records.'),
                TextButton(
                  onPressed: () => ref.invalidate(_acceptedPatientVaccinationsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.vaccines_outlined, size: 48, color: AppColors.textSecondary),
                    SizedBox(height: 12),
                    Text('No accepted patients yet', style: TextStyle(fontWeight: FontWeight.w700)),
                    SizedBox(height: 6),
                    Text(
                      'Vaccination history appears here after an owner consultation request is accepted.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(_acceptedPatientVaccinationsProvider);
              await ref.read(_acceptedPatientVaccinationsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _PatientCard(item: items[index]),
            ),
          );
        },
      ),
    );
  }
}

class _VetPatientVaccinations {
  const _VetPatientVaccinations({required this.pet, required this.records});
  final Map<String, dynamic> pet;
  final List<Map<String, dynamic>> records;
}

class _PatientCard extends StatelessWidget {
  const _PatientCard({required this.item});
  final _VetPatientVaccinations item;

  @override
  Widget build(BuildContext context) {
    final pet = item.pet;
    final name = pet['name'] as String? ?? 'Pet';
    final species = pet['species'] as String? ?? 'Pet';
    final breed = pet['breed'] as String? ?? '';
    final records = item.records;
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.primarySoft),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primarySoft,
                  child: const Icon(Icons.pets, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('$species${breed.isEmpty ? '' : ' • $breed'}',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                Chip(label: Text('${records.length} records')),
              ],
            ),
            const Divider(height: 24),
            if (records.isEmpty)
              const Text(
                'No vaccination records have been added by the owner yet.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              for (final record in records) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.vaccines_outlined, color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(record['vaccine_name'] as String? ?? 'Vaccine',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text(
                            'Dose: ${record['dose_date']}'
                            '${record['next_due_date'] == null ? '' : ' • Next due: ${record['next_due_date']}'}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          Text(
                            record['is_owner_reported'] == true ? 'Owner reported' : 'Vet recorded',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          if ((record['notes'] as String?)?.trim().isNotEmpty == true)
                            Text(record['notes'] as String, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (record != records.last) const Divider(height: 20),
              ],
          ],
        ),
      ),
    );
  }
}
