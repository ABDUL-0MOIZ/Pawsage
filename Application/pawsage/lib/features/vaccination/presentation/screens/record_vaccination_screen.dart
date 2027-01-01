import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/vaccination_pet.dart';
import '../providers/vaccination_providers.dart';
import '../widgets/selected_pet_card.dart';
import '../widgets/vaccination_date_field.dart';
import 'scan_vaccination_card_screen.dart';

/// Owner screen for manually recording a vaccination.
class RecordVaccinationScreen extends ConsumerStatefulWidget {
  const RecordVaccinationScreen({super.key, this.pet});

  final VaccinationPet? pet;

  @override
  ConsumerState<RecordVaccinationScreen> createState() =>
      _RecordVaccinationScreenState();
}

class _RecordVaccinationScreenState
    extends ConsumerState<RecordVaccinationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vaccineNameController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  XFile? _evidenceImage;

  VaccinationPet? _selectedPet;
  DateTime? _doseDate;
  DateTime? _nextDueDate;
  String? _doseDateError;
  String? _nextDueDateError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedPet = widget.pet;
  }

  @override
  void dispose() {
    _vaccineNameController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickDate({required bool isDoseDate}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final initial = isDoseDate
        ? (_doseDate ?? today)
        : (_nextDueDate ?? _doseDate ?? today);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: isDoseDate
          ? DateTime(2000)
          : (_doseDate ?? DateTime(2000)),
      lastDate: isDoseDate ? today : DateTime(2100),
      helpText: isDoseDate ? 'Select dose date' : 'Select next due date',
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (isDoseDate) {
        _doseDate = DateUtils.dateOnly(picked);
        _doseDateError = null;
        if (_nextDueDate != null && _nextDueDate!.isBefore(picked)) {
          _nextDueDate = null;
          _nextDueDateError = null;
        }
      } else {
        _nextDueDate = DateUtils.dateOnly(picked);
        _nextDueDateError = null;
      }
    });
  }

  Widget _buildPetSelection(AsyncValue<List<VaccinationPet>> petsAsync) {
    if (widget.pet != null) {
      return SelectedPetCard(pet: _selectedPet);
    }

    return petsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _PetMessage(
        message: 'Could not load your pets. Please try again.',
        actionLabel: 'Retry',
        onAction: () => ref.invalidate(ownerPetsProvider),
      ),
      data: (pets) {
        if (pets.isEmpty) {
          return const _PetMessage(
            message: 'No pet profile found. Add a pet before recording a vaccination.',
          );
        }

        if (_selectedPet == null ||
            !pets.any((pet) => pet.id == _selectedPet!.id)) {
          _selectedPet = pets.first;
        }

        return Column(
          children: [
            SelectedPetCard(pet: _selectedPet),
            if (pets.length > 1) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedPet!.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Change pet',
                  prefixIcon: Icon(Icons.pets_outlined),
                ),
                items: pets
                    .map(
                      (pet) => DropdownMenuItem<String>(
                        value: pet.id,
                        child: Text(pet.name),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id == null) return;
                  setState(() {
                    _selectedPet = pets.firstWhere((pet) => pet.id == id);
                  });
                },
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _pickEvidenceImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2000,
      );
      if (picked == null || !mounted) return;
      setState(() => _evidenceImage = picked);
    } catch (error) {
      if (mounted) _showMessage('Could not choose the evidence image.');
      debugPrint('Vaccination evidence picker failed: $error');
    }
  }

  Future<void> _scanVaccinationCard() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => const ScanVaccinationCardScreen(),
      ),
    );

    if (result == null || !mounted) return;
    final vaccineName = result['vaccineName'] as String?;
    final doseDate = result['doseDate'] as DateTime?;
    final imagePath = result['imagePath'] as String?;

    setState(() {
      if (vaccineName != null && vaccineName.trim().isNotEmpty) {
        _vaccineNameController.text = vaccineName;
      }
      if (doseDate != null) {
        _doseDate = DateUtils.dateOnly(doseDate);
        _doseDateError = null;
      }
      if (imagePath != null && imagePath.isNotEmpty) {
        _evidenceImage = XFile(imagePath);
      }
    });

    _showMessage('Scanned details added. Please review before saving.');
  }

  Future<void> _onSave() async {
    final valid = _formKey.currentState?.validate() ?? false;

    setState(() {
      _doseDateError =
          _doseDate == null ? 'Please select the dose date' : null;
      _nextDueDateError = _nextDueDate != null &&
              _doseDate != null &&
              _nextDueDate!.isBefore(_doseDate!)
          ? 'Due date cannot be before the dose date'
          : null;
    });

    if (!valid ||
        _selectedPet == null ||
        _doseDateError != null ||
        _nextDueDateError != null) {
      if (_selectedPet == null) {
        _showMessage('Please add or select a pet before saving.');
      }
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repository = ref.read(vaccinationRepositoryProvider);
      final isDuplicate = await repository.hasDuplicateVaccination(
        petId: _selectedPet!.id,
        vaccineName: _vaccineNameController.text,
        doseDate: _doseDate!,
      );
      if (isDuplicate) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        _showMessage(
          'This pet already has the same vaccine recorded for this dose date.',
        );
        return;
      }

      await repository.saveManualVaccination(
            petId: _selectedPet!.id,
            vaccineName: _vaccineNameController.text,
            doseDate: _doseDate!,
            nextDueDate: _nextDueDate,
            evidenceBytes: _evidenceImage == null
                ? null
                : await _evidenceImage!.readAsBytes(),
            evidenceExtension: _evidenceImage?.path.split('.').last,
            evidenceMimeType: _evidenceMimeType(_evidenceImage?.path),
          );

      if (!mounted) return;
      ref.invalidate(vaccinationRecordsProvider);
      var successMessage = 'Vaccination saved successfully.';
      if (_nextDueDate != null) {
        try {
          final records = await ref
              .read(vaccinationRepositoryProvider)
              .getOwnerVaccinationRecords();
          final scheduledCount = await ref
              .read(vaccinationReminderServiceProvider)
              .syncReminders(records, requestPermission: true);
          if (scheduledCount > 0) {
            successMessage =
                'Vaccination saved. $scheduledCount reminder(s) scheduled.';
          }
        } catch (reminderError) {
          debugPrint('Vaccination reminder scheduling failed: $reminderError');
        }
      }
      if (!mounted) return;
      _vaccineNameController.clear();

      setState(() {
        _doseDate = null;
        _nextDueDate = null;
        _evidenceImage = null;
        _doseDateError = null;
        _nextDueDateError = null;
        _isSaving = false;
      });
      _showMessage(successMessage);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final errorText = error.toString().toLowerCase();
      if (errorText.contains('23505') ||
          errorText.contains('already exists for this pet')) {
        _showMessage(
          'This pet already has the same vaccine recorded for this dose date.',
        );
      } else {
        _showMessage('Could not save vaccination. Please try again.');
      }
      debugPrint('Manual vaccination save failed: $error');
    }
  }

  String? _evidenceMimeType(String? path) {
    final extension = path?.split('.').last.toLowerCase();
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default: return null;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.primary, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final petsAsync = ref.watch(ownerPetsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.pets, color: AppColors.primary, size: 17),
                    const SizedBox(width: 6),
                    const Text(
                      'Pawsage',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(40, 32),
                      ),
                      child: const Text('Back', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                const Text(
                  'Record Vaccination',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 13),
                _buildPetSelection(petsAsync),
                const SizedBox(height: 13),
                const _FieldLabel('Vaccine name'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _vaccineNameController,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 120,
                  style: const TextStyle(fontSize: 13),
                  decoration: _inputDecoration('e.g. FVRCP').copyWith(
                    counterText: '',
                  ),
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) return 'Vaccine name is required';
                    if (name.length < 2) return 'Enter a valid vaccine name';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                VaccinationDateField(
                  label: 'Dose date',
                  value: _formatDate(_doseDate),
                  onTap: () => _pickDate(isDoseDate: true),
                  errorText: _doseDateError,
                ),
                const SizedBox(height: 10),
                VaccinationDateField(
                  label: 'Next due date',
                  optional: true,
                  value: _formatDate(_nextDueDate),
                  onTap: () => _pickDate(isDoseDate: false),
                  errorText: _nextDueDateError,
                ),
                const SizedBox(height: 14),
                const _FieldLabel('Vaccination evidence (optional)'),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _pickEvidenceImage,
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    _evidenceImage == null
                        ? 'Attach card photo'
                        : 'Change evidence photo',
                  ),
                ),
                if (_evidenceImage != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(_evidenceImage!.path),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () => setState(() => _evidenceImage = null),
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text('Remove photo'),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'This entry will be marked Owner-reported.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.primary.withOpacity(0.55),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save Vaccination',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 2),
                Center(
                  child: TextButton(
                    onPressed: _isSaving ? null : _scanVaccinationCard,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Scan a card instead'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      );
}

class _PetMessage extends StatelessWidget {
  const _PetMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.pets_outlined, color: AppColors.primary, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
