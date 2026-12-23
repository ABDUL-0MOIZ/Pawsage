import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_botton.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/loading_overlay.dart';
import '../providers/pet_providers.dart';

class AddPetScreen extends ConsumerStatefulWidget {
  const AddPetScreen({super.key});

  @override
  ConsumerState<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends ConsumerState<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _breed = TextEditingController();

  String _species = 'dog';
  bool _saving = false;
  AppException? _error;

  @override
  void dispose() {
    _name.dispose();
    _breed.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await ref.read(petRepositoryProvider).addPet(
            name: _name.text,
            species: _species,
            breed: _breed.text,
          );
      ref.invalidate(myPetsProvider);
      if (!mounted) return;
      showAppSnackBar(context, 'Pet added');
      context.pop();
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
      appBar: AppBar(title: const Text('Add pet')),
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
                  AppTextField(
                    label: 'Pet name',
                    hint: 'e.g. Bruno',
                    controller: _name,
                    prefixIcon: Icons.pets,
                    textInputAction: TextInputAction.next,
                    enabled: !_saving,
                    validator: (v) =>
                        Validators.required(v, 'Pet name') ??
                        (v!.trim().length > 60 ? 'Name is too long' : null),
                  ),
                  const SizedBox(height: 16),
                  Text('Species', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'dog', label: Text('Dog')),
                      ButtonSegment(value: 'cat', label: Text('Cat')),
                      ButtonSegment(value: 'other', label: Text('Other')),
                    ],
                    selected: {_species},
                    onSelectionChanged: _saving
                        ? null
                        : (s) => setState(() => _species = s.first),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Breed (optional)',
                    hint: 'e.g. Labrador',
                    controller: _breed,
                    textInputAction: TextInputAction.done,
                    enabled: !_saving,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    ErrorBanner.fromException(
                      _error!,
                      onClose: () => setState(() => _error = null),
                    ),
                  ],
                  const SizedBox(height: 24),
                  AppButton(label: 'Save pet', onPressed: _save),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
