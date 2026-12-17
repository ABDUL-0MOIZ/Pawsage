import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/vaccination_pet.dart';
import '../widgets/selected_pet_card.dart';
import '../widgets/vaccination_date_field.dart';

/// S1-14: owner manually enters a vaccination record.
/// Persistence will be connected once the pets schema is confirmed.
class RecordVaccinationScreen extends StatefulWidget {
  const RecordVaccinationScreen({super.key, this.pet});

  final VaccinationPet? pet;

  @override
  State<RecordVaccinationScreen> createState() => _RecordVaccinationScreenState();
}

class _RecordVaccinationScreenState extends State<RecordVaccinationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vaccineNameController = TextEditingController();
  DateTime? _doseDate;
  DateTime? _nextDueDate;
  String? _doseDateError;
  String? _nextDueDateError;

  @override
  void dispose() {
    _vaccineNameController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickDate({required bool isDoseDate}) async {
    final now = DateTime.now();
    final initial = isDoseDate ? (_doseDate ?? now) : (_nextDueDate ?? _doseDate ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isDoseDate ? 'Select dose date' : 'Select next due date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isDoseDate) {
        _doseDate = picked;
        _doseDateError = null;
        if (_nextDueDate != null && _nextDueDate!.isBefore(picked)) {
          _nextDueDate = null;
        }
      } else {
        _nextDueDate = picked;
        _nextDueDateError = null;
      }
    });
  }

  void _onSave() {
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _doseDateError = _doseDate == null ? 'Please select the dose date' : null;
      _nextDueDateError = _nextDueDate != null &&
              _doseDate != null && _nextDueDate!.isBefore(_doseDate!)
          ? 'Due date cannot be before the dose date'
          : null;
    });
    if (!valid || _doseDateError != null || _nextDueDateError != null) return;
    if (widget.pet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a pet before saving.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Form validated. Database save will be connected with the pets feature.')),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    const Text('Pawsage', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 14)),
                    const Spacer(),
                    TextButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('Back')),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Record Vaccination', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                SelectedPetCard(pet: widget.pet),
                const SizedBox(height: 18),
                const Text('Vaccine name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _vaccineNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Enter vaccine name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Vaccine name is required'
                      : value.trim().length < 2 ? 'Enter a valid vaccine name' : null,
                ),
                const SizedBox(height: 16),
                VaccinationDateField(
                  label: 'Dose date', value: _formatDate(_doseDate),
                  onTap: () => _pickDate(isDoseDate: true), errorText: _doseDateError,
                ),
                const SizedBox(height: 16),
                VaccinationDateField(
                  label: 'Next due date', optional: true,
                  value: _formatDate(_nextDueDate),
                  onTap: () => _pickDate(isDoseDate: false), errorText: _nextDueDateError,
                ),
                const SizedBox(height: 16),
                const Text('This entry will be marked Owner-reported.', style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _onSave,
                    child: const Text('Save Vaccination'),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Vaccination card scanning will be added in the next step.')),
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
