import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../domain/health_record.dart';
import '../providers/health_record_providers.dart';
import 'add_record_screen.dart';
import 'record_detail_screen.dart';

/// Zawar's timeline, connected to the owner's selected pet and vaccinations.
class PetTimelineScreen extends ConsumerWidget {
  const PetTimelineScreen({super.key, required this.petId, required this.petName});

  final String petId, petName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(timelineProvider(petId));
    return Scaffold(
      appBar: AppBar(title: Text('Health history · $petName')),
      floatingActionButton: state.hasValue && !state.hasError
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => AddRecordScreen(petId: petId, petName: petName),
              )),
              icon: const Icon(Icons.add),
              label: const Text('Add record'),
            )
          : null,
      body: AsyncValueView<List<HealthRecord>>(
        value: state,
        onRetry: () => ref.invalidate(timelineProvider(petId)),
        data: (records) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(timelineProvider(petId));
            await ref.read(timelineProvider(petId).future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              if (records.isEmpty)
                const _EmptyTimeline()
              else
                for (final record in records)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _RecordTile(petId: petId, record: record),
                  ),
            ],
          ),
        ),
      ),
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
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => RecordDetailScreen(record: record),
        )),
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
                      '${formatDate(record.date)} · ${record.isVaccination ? 'Vaccination' : record.type.label}',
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

