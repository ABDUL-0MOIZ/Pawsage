import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_botton.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/loading_overlay.dart';
import '../../domain/health_record.dart';
import '../providers/health_record_providers.dart';

/// S1-17: save a dated visit, treatment or dose for one pet.
class AddRecordScreen extends ConsumerStatefulWidget {
  const AddRecordScreen({super.key, required this.petId, required this.petName});

  final String petId;
  final String petName;

  @override
  ConsumerState<AddRecordScreen> createState() => _AddRecordScreenState();
}

class _AddRecordScreenState extends ConsumerState<AddRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _details = TextEditingController();

  RecordType _type = RecordType.visit;
  DateTime _date = _today();
  bool _saving = false;
  AppException? _error;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: _today(), // no future dates
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await ref.read(healthRecordRepositoryProvider).addRecord(
            petId: widget.petId,
            type: _type,
            date: _date,
            title: _title.text,
            details: _details.text,
          );
      if (!mounted) return;
      ref.invalidate(timelineProvider(widget.petId));
      showAppSnackBar(context, 'Record saved');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = AppException.from(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('Add record · ${widget.petName}')),
      body: LoadingOverlay(
        isLoading: _saving,
        message: 'Saving...',
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Type', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<RecordType>(
                    segments: [
                      for (final t in RecordType.values)
                        ButtonSegment(value: t, label: Text(t.label)),
                    ],
                    selected: {_type},
                    onSelectionChanged: _saving
                        ? null
                        : (s) => setState(() => _type = s.first),
                  ),
                  const SizedBox(height: 16),
                  Text('Date', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Material(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _saving ? null : _pickDate,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              formatDate(_date),
                              style: theme.textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Title',
                    hint: 'e.g. Checkup, antibiotic, vaccine',
                    controller: _title,
                    textInputAction: TextInputAction.next,
                    enabled: !_saving,
                    validator: (v) =>
                        Validators.required(v, 'Title') ??
                        (v!.trim().length > 100
                            ? 'Title is too long (100 letters at most)'
                            : null),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Details (optional)',
                    hint: 'What happened? Medicine, amount, notes...',
                    controller: _details,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    enabled: !_saving,
                    validator: (v) => (v ?? '').trim().length > 2000
                        ? 'Details are too long (2000 letters at most)'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Source: Owner (you)',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    ErrorBanner.fromException(
                      _error!,
                      onClose: () => setState(() => _error = null),
                    ),
                  ],
                  const SizedBox(height: 24),
                  AppButton(label: 'Save record', isLoading: _saving, onPressed: _save),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

