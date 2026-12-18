import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/route_names.dart';
import '../../domain/entities/vaccination_pet.dart';
import '../providers/vaccination_providers.dart';
import '../widgets/selected_pet_card.dart';
import '../widgets/vaccination_date_field.dart';

/// S1-14: owner manually records a vaccination against one of their pets.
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
  final _veterinarianController = TextEditingController();
  final _clinicController = TextEditingController();
  final _notesController = TextEditingController();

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
    _veterinarianController.dispose();
    _clinicController.dispose();
    _notesController.dispose();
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
      error: (error, _) => _PetMessage(
        icon: Icons.error_outline,
        message: 'Could not load your pets. Please check your connection and retry.',
        actionLabel: 'Retry',
        onAction: () => ref.invalidate(ownerPetsProvider),
      ),
      data: (pets) {
        if (pets.isEmpty) {
          return const _PetMessage(
            icon: Icons.pets_outlined,
            message: 'No pet profile found. Add a pet before recording a vaccination.',
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              value: _selectedPet?.id,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Choose pet',
                hintText: 'Select the pet for this vaccine',
                prefixIcon: Icon(Icons.pets_outlined),
              ),
              items: pets.map((pet) {
                return DropdownMenuItem<String>(
                  value: pet.id,
                  child: Text(pet.name, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (id) {
                if (id == null) return;
                setState(() {
                  _selectedPet = pets.firstWhere((pet) => pet.id == id);
                });
              },
              validator: (_) =>
                  _selectedPet == null ? 'Please choose a pet' : null,
            ),
            if (_selectedPet != null) ...[
              const SizedBox(height: 10),
              SelectedPetCard(pet: _selectedPet),
            ],
          ],
        );
      },
    );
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
      if (_selectedPet == null && widget.pet == null) {
        _showMessage('Please choose a pet before saving.');
      }
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(vaccinationRepositoryProvider).saveManualVaccination(
            petId: _selectedPet!.id,
            vaccineName: _vaccineNameController.text,
            doseDate: _doseDate!,
            nextDueDate: _nextDueDate,
            veterinarianName: _veterinarianController.text,
            clinicName: _clinicController.text,
            notes: _notesController.text,
          );
      if (!mounted) return;
      ref.invalidate(vaccinationRecordsProvider);

      _vaccineNameController.clear();
      _veterinarianController.clear();
      _clinicController.clear();
      _notesController.clear();
      setState(() {
        _doseDate = null;
        _nextDueDate = null;
        _doseDateError = null;
        _nextDueDateError = null;
        _isSaving = false;
      });
      _showMessage('Vaccination saved successfully.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage(
        'Could not save vaccination. Please try again.',
      );
      debugPrint('Manual vaccination save failed: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final petsAsync = ref.watch(ownerPetsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.pets, color: AppColors.primary, size: 19),
                    const SizedBox(width: 7),
                    const Text(
                      'Pawsage',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Back'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Record Vaccination',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Add a vaccine dose to your pet’s health record.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                _buildPetSelection(petsAsync),
                const SizedBox(height: 18),
                const _FieldLabel('Vaccine name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _vaccineNameController,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Rabies, DHPP, FVRCP',
                    counterText: '',
                  ),
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) return 'Vaccine name is required';
                    if (name.length < 2) return 'Enter a valid vaccine name';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                VaccinationDateField(
                  label: 'Dose date',
                  value: _formatDate(_doseDate),
                  onTap: () => _pickDate(isDoseDate: true),
                  errorText: _doseDateError,
                ),
                const SizedBox(height: 16),
                VaccinationDateField(
                  label: 'Next due date',
                  optional: true,
                  value: _formatDate(_nextDueDate),
                  onTap: () => _pickDate(isDoseDate: false),
                  errorText: _nextDueDateError,
                ),
                const SizedBox(height: 18),
                const _FieldLabel('Veterinarian name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _veterinarianController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Enter veterinarian name (optional)',
                  ),
                ),
                const SizedBox(height: 16),
                const _FieldLabel('Clinic name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _clinicController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Enter clinic name (optional)',
                  ),
                ),
                const SizedBox(height: 16),
                const _FieldLabel('Notes'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesController,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    hintText: 'Add any useful details (optional)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline,
                          color: AppColors.primary, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This entry will be marked as owner-reported.',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _onSave,
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Vaccination'),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => _showMessage(
                              'Vaccination card scanning will be added in the scan feature.',
                            ),
                    child: const Text('Scan a card instead'),
                  ),
                ),
                Center(
                  child: TextButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => context.push(RouteNames.vaccinationSchedule),
                    icon: const Icon(Icons.calendar_month_outlined, size: 17),
                    label: const Text('View vaccination schedule'),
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
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      );
}

class _PetMessage extends StatelessWidget {
  const _PetMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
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
