import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/health_record.dart';

/// Details of the authorized record selected from the pet timeline.
class RecordDetailScreen extends StatelessWidget {
  const RecordDetailScreen({super.key, required this.record});

  final HealthRecord record;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Record details')),
    body: _Details(record: record),
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.record});

  final HealthRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasDetails = record.details.trim().isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primarySoft,
                    child: Icon(record.type.icon, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Text(record.isVaccination ? 'Vaccination' : record.type.label, style: theme.textTheme.bodyMedium),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                record.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              _InfoRow(label: 'Date', value: formatDate(record.date)),
              const SizedBox(height: 12),
              _InfoRow(label: 'Source', value: record.source.label),
              if (record.entryMethod != null) ...[
                const SizedBox(height: 12),
                _InfoRow(label: 'Entry', value: record.entryMethod!),
              ],
              const Divider(height: 32),
              Text('Details', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Text(
                hasDetails ? record.details : 'No extra details were added.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: hasDetails
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: theme.textTheme.bodyMedium),
        ),
        Expanded(child: Text(value, style: theme.textTheme.labelLarge)),
      ],
    );
  }
}

