import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/route_names.dart';
import '../../domain/entities/vaccination_record.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/vaccination_providers.dart';

/// S1-15: displays vaccination history and upcoming due dates for owner pets.
class VaccinationScheduleScreen extends ConsumerWidget {
  const VaccinationScheduleScreen({super.key, this.petId});

  final String? petId;

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordsAsync = ref.watch(vaccinationRecordsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          petId == null ? 'Vaccination Schedule' : 'Pet Vaccination Schedule',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(vaccinationRecordsProvider),
            icon: const Icon(Icons.refresh, color: AppColors.primary),
          ),
        ],
      ),
      body: recordsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ScheduleMessage(
          icon: Icons.cloud_off_outlined,
          title: 'Could not load vaccinations',
          message: 'Check your connection and try again.',
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(vaccinationRecordsProvider),
        ),
        data: (records) {
          final visibleRecords = petId == null
              ? records
              : records.where((record) => record.petId == petId).toList();

          if (visibleRecords.isEmpty) {
            return _ScheduleMessage(
              icon: Icons.vaccines_outlined,
              title: petId == null
                  ? 'No vaccinations recorded yet'
                  : 'No vaccination records found for this pet',
              message: petId == null
                  ? 'Your pets’ vaccination history and next due dates will appear here.'
                  : 'This pet does not have any saved vaccination records yet.',
              actionLabel: 'Record vaccination',
              onAction: () => context.push(RouteNames.recordVaccination),
            );
          }

          final withDueDate = visibleRecords
              .where((record) => record.nextDueDate != null)
              .toList();
          final withoutDueDate = visibleRecords
              .where((record) => record.nextDueDate == null)
              .toList();

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(vaccinationRecordsProvider);
              await ref.read(vaccinationRecordsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                _ScheduleSummary(
                  total: visibleRecords.length,
                  upcoming: withDueDate.length,
                  missing: withoutDueDate.length,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final count = await ref
                          .read(vaccinationReminderServiceProvider)
                          .syncReminders(records, requestPermission: true);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(count == 0
                                ? 'No future vaccination reminders to schedule, or notification permission was denied.'
                                : '$count vaccination reminder(s) scheduled.'),
                          ),
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not schedule reminders. Please try again.'),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Enable vaccination reminders'),
                ),
                const SizedBox(height: 18),
                const _SectionTitle('Vaccination records'),
                const SizedBox(height: 10),
                for (final record in withDueDate)
                  _VaccinationRecordCard(
                    record: record,
                    formatDate: _formatDate,
                  ),
                const SizedBox(height: 18),
                if (withoutDueDate.isNotEmpty) ...[
                  const _SectionTitle('Due date not recorded'),
                  const SizedBox(height: 8),
                  const Text(
                    'These records do not have a next dose date. Add one when it is confirmed by your veterinarian.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final record in withoutDueDate)
                    _MissingDueDateTile(record: record),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.push(RouteNames.recordVaccination),
                  icon: const Icon(Icons.add),
                  label: const Text('Record another vaccination'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ScheduleSummary extends StatelessWidget {
  const _ScheduleSummary({
    required this.total,
    required this.upcoming,
    required this.missing,
  });

  final int total;
  final int upcoming;
  final int missing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _SummaryValue(value: total, label: 'Records'),
          const SizedBox(width: 22),
          _SummaryValue(value: upcoming, label: 'With due date'),
          const SizedBox(width: 22),
          _SummaryValue(value: missing, label: 'No due date'),
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      );
}

class _VaccinationRecordCard extends ConsumerWidget {
  const _VaccinationRecordCard({
    required this.record,
    required this.formatDate,
  });

  final VaccinationRecord record;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dueDate = record.nextDueDate;
    final status = dueDate == null
        ? 'Due date not recorded'
        : record.isOverdue
            ? 'Overdue'
            : record.isDueToday
                ? 'Due today'
                : 'Next dose: ${formatDate(dueDate)}';

    final statusColor = record.isOverdue
        ? const Color(0xFFB3261E)
        : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primarySoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.vaccines_outlined,
                  color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  record.vaccineName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                record.recordSource == 'scanned' ? 'Scanned' : 'Manual',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            record.petName,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Dose date: ${formatDate(record.doseDate)}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            status,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          if (record.sourceImagePath != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                try {
                  final url = await ref
                      .read(vaccinationRepositoryProvider)
                      .createEvidenceSignedUrl(record.sourceImagePath!);
                  if (!context.mounted) return;
                  await showDialog<void>(
                    context: context,
                    builder: (dialogContext) => Dialog(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: InteractiveViewer(
                          child: Image.network(
                            url,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('Could not load this evidence image.'),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not open vaccination evidence.')),
                    );
                  }
                }
              },
              icon: const Icon(Icons.image_outlined, size: 17),
              label: const Text('View attached evidence'),
            ),
          ],
          if (record.isOwnerReported) ...[
            const SizedBox(height: 8),
            const Text(
              'Owner-reported',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MissingDueDateTile extends StatelessWidget {
  const _MissingDueDateTile({required this.record});

  final VaccinationRecord record;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.event_busy, color: AppColors.textSecondary),
        title: Text(
          record.vaccineName,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          record.petName,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
        trailing: const Text(
          'Not recorded',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
          ),
        ),
      );
}

class _ScheduleMessage extends StatelessWidget {
  const _ScheduleMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: AppColors.primary),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      );
}
