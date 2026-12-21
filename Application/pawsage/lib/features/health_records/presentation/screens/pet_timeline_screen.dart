import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../owner_home/data/pet_store.dart' as pet_store;
import '../../domain/health_record.dart';
import '../providers/health_record_providers.dart';

class PetTimelineScreen extends ConsumerWidget {
  const PetTimelineScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petAsync = ref.watch(healthPetProvider(petId));
    return Scaffold(
      appBar: AppBar(title: Text(petAsync.value?.name ?? 'Health history')),
      floatingActionButton: petAsync.hasValue
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => context.push(RouteNames.addRecord(petId)),
              icon: const Icon(Icons.add),
              label: const Text('Add record'),
            )
          : null,
      body: AsyncValueView<pet_store.Pet>(
        value: petAsync,
        onRetry: () => ref.invalidate(healthPetProvider(petId)),
        data: (_) => _Timeline(petId: petId),
      ),
    );
  }
}

class _Timeline extends ConsumerWidget {
  const _Timeline({required this.petId});
  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView<List<HealthRecord>>(
      value: ref.watch(timelineProvider(petId)),
      onRetry: () => ref.invalidate(timelineProvider(petId)),
      data: (records) {
        if (records.isEmpty) {
          return const Center(child: Text('No records yet. Add the first visit, treatment or dose.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: records.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _RecordTile(
            petId: petId,
            record: records[index],
          ),
        );
      },
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.petId, required this.record});
  final String petId;
  final HealthRecord record;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push(
          RouteNames.recordDetail(petId, record.id),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primarySoft,
                child: Icon(record.type.icon, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text('${formatDate(record.date)} · ${record.type.label}'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(record.source.label,
                style: const TextStyle(color: AppColors.primary, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
