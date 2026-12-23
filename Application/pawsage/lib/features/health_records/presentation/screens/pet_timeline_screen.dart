import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../pets/domain/pet.dart';
import '../../../pets/presentation/providers/pet_providers.dart';
import '../../domain/health_record.dart';
import '../providers/health_record_providers.dart';

/// S1-18: the health timeline of one pet, newest date first.
class PetTimelineScreen extends ConsumerWidget {
  const PetTimelineScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petAsync = ref.watch(petProvider(petId));

    return Scaffold(
      appBar: AppBar(title: Text(petAsync.value?.name ?? 'Health history')),
      // The button shows only after we know this is really the owner's pet.
      floatingActionButton: petAsync.hasValue
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => context.push(RouteNames.addRecord(petId)),
              icon: const Icon(Icons.add),
              label: const Text('Add record'),
            )
          : null,
      body: AsyncValueView<Pet>(
        value: petAsync,
        onRetry: () => ref.invalidate(petProvider(petId)),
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
        if (records.isEmpty) return const _EmptyTimeline();
        return ListView.separated(
          // Extra space at the bottom so the button does not cover the last entry.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: records.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) =>
              _RecordTile(petId: petId, record: records[i]),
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
    final theme = Theme.of(context);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push(RouteNames.recordDetail(petId, record.id)),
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
                    Text(
                      record.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDate(record.date)} · ${record.type.label}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // The source of the entry (Owner for now).
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  record.source.label,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyTimeline extends StatelessWidget {
  const _EmptyTimeline();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.primarySoft,
              child: Icon(Icons.event_note_outlined,
                  size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text('No records yet', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Text(
              'Tap "Add record" to save the first visit, treatment or dose.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
