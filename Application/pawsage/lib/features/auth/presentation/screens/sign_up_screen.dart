import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_botton.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../domain/entities/user_role.dart';
import '../../data/services/vet_document_ocr_service.dart';
import '../providers/auth_controller.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/role_selector.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, this.vetApplicationOnly = false});

  final bool vetApplicationOnly;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}


class _RegistrationDocument {
  const _RegistrationDocument(
      this.name,
      this.bytes,
      this.extension, {
        this.docType = 'degree',
      });

  final String name;
  final Uint8List bytes;
  final String extension;
  final String docType;
}


class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKeys = List.generate(3, (_) => GlobalKey<FormState>());
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _clinic = TextEditingController();
  final _degree = TextEditingController();
  final _university = TextEditingController();
  final _graduationYear = TextEditingController();
  final _license = TextEditingController();
  final _authority = TextEditingController();

  late UserRole _role = widget.vetApplicationOnly
      ? UserRole.vet
      : UserRole.owner;
  late int _step = _firstStep;
  bool _consent = false;
  bool _consentMissing = false;
  bool _documentsMissing = false;
  bool _vetSubmitting = false;
  AppException? _error;
  final List<_RegistrationDocument> _documents = [];
  final _ocrService = VetDocumentOcrService();
  bool _readingDocuments = false;
  String? _ocrMessage;

  // Account pehle se bana ho to personal details (step 0) dobara nahi poochni
  int get _firstStep => widget.vetApplicationOnly ? 1 : 0;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _email,
      _phone,
      _password,
      _clinic,
      _degree,
      _university,
      _graduationYear,
      _license,
      _authority,
    ]) {
      controller.dispose();
    }
    _ocrService.close();
    super.dispose();
  }

  Future<void> _pickDocuments() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      allowMultiple: true,
      withData: true,
    );

    if (result == null || !mounted) return;

    if (_documents.length + result.files.length > 5) {
      showAppSnackBar(context, 'You can upload up to 5 documents.');
      return;
    }

    setState(() {
      _readingDocuments = true;
      _ocrMessage = 'Reading your documents...';
    });

    try {
      var incomplete = false;

      for (final file in result.files) {
        if (!mounted) return;

        final size = file.size;
        final extension = (file.extension ?? '').toLowerCase();
        final bytes = file.bytes;

        if (bytes == null || bytes.isEmpty || size == 0) {
          showAppSnackBar(context, 'Could not read ${file.name}.');
          incomplete = true;
          continue;
        }

        if (size > 5 * 1024 * 1024) {
          showAppSnackBar(context, '${file.name} is over the 5 MB limit.');
          incomplete = true;
          continue;
        }

        if (!['pdf', 'jpg', 'jpeg', 'png'].contains(extension)) {
          showAppSnackBar(
            context,
            'Only PDF, JPG and PNG files are supported.',
          );
          incomplete = true;
          continue;
        }

        var text = '';

        try {
          text = await _ocrService.readText(
            bytes: bytes,
            extension: extension,
          );
        } catch (_) {
          // Keep the attachment available for manual classification.
        }

        if (!mounted) return;

        if (text.trim().isEmpty) {
          incomplete = true;
        }

        final docType = _guessDocumentType(text);

        _documents.add(
          _RegistrationDocument(
            file.name,
            bytes,
            extension,
            docType: docType,
          ),
        );

        _fillDetailsFromDocument(text, docType);
      }

      if (!mounted) return;

      setState(() {
        _documentsMissing = !_hasRequiredDocuments;
        _ocrMessage = incomplete
            ? 'Some text could not be read. Check document types and fill missing details manually.'
            : 'Text reading complete. Please review the filled details.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _ocrMessage =
        'Could not read one of the files. You can still enter details manually.';
      });

      showAppSnackBar(
        context,
        'Document reading failed. Please check the file and try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _readingDocuments = false);
      }
    }
  }


  bool get _hasRequiredDocuments {
    final types = _documents.map((document) => document.docType).toSet();
    return types.contains('degree') && types.contains('license');
  }

  String _guessDocumentType(String text) {
    final content = text.toLowerCase();

    if (content.contains('license') ||
        content.contains('licence') ||
        content.contains('registration number') ||
        content.contains('veterinary council')) {
      return 'license';
    }

    if (content.contains('clinic') ||
        content.contains('practice registration') ||
        content.contains('establishment')) {
      return 'clinic_registration';
    }

    return 'degree';
  }

  void _fillDetailsFromDocument(String text, String docType) {
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    String? findValue(List<String> labels) {
      for (final line in lines) {
        final lower = line.toLowerCase();
        for (final label in labels) {
          final index = lower.indexOf(label);
          if (index >= 0) {
            final value = line.substring(index + label.length)
                .replaceFirst(RegExp(r'^\s*[:：#-]\s*'), '')
                .trim();
            if (value.length >= 2) return value;
          }
        }
      }
      return null;
    }

    if (docType == 'degree') {
      final degree = findValue(['degree:', 'qualification:', 'degree name:']);
      final university = findValue(['university:', 'awarded by:', 'institution:']);
      final year = findValue(['graduation year:', 'year of passing:', 'year:']);

      if (_degree.text.trim().isEmpty) {
        final match = RegExp(
          r'\b(DVM|BVSc|B\.V\.Sc|Doctor of Veterinary Medicine)\b',
          caseSensitive: false,
        ).firstMatch(text);
        if (degree != null) {
          _degree.text = degree;
        } else if (match != null) {
          _degree.text = match.group(0)!;
        }
      }

      if (_university.text.trim().isEmpty && university != null) {
        _university.text = university;
      }

      if (_graduationYear.text.trim().isEmpty) {
        final match = RegExp(r'\b(19[5-9]\d|20[0-2]\d)\b').firstMatch(year ?? text);
        if (match != null) _graduationYear.text = match.group(0)!;
      }
    }

    if (docType == 'license') {
      final number = findValue(['license number:', 'licence number:', 'registration no:', 'registration number:']);
      final authority = findValue([
        'issuing authority:',
        'issued by:',
        'authority:',
        'veterinary council:',
      ]);
      if (_license.text.trim().isEmpty && number != null) {
        _license.text = number;
      }
      if (_authority.text.trim().isEmpty && authority != null) {
        _authority.text = authority;
      }
    }
    if (docType == 'clinic_registration') {
      final clinic = findValue([
        'clinic name:',
        'practice name:',
        'name of clinic:',
        'establishment name:',
      ]);

      if (_clinic.text.trim().isEmpty && clinic != null) {
        _clinic.text = clinic;
      }
    }
    if (mounted) setState(() {});
  }


  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (_error != null) {
      setState(() => _error = null);
    }

    if (!_formKeys[_step].currentState!.validate()) return;

    if (_role == UserRole.vet && _step < 2) {
      setState(() => _step++);
      return;
    }

    setState(() {
      _consentMissing = !_consent;
      _documentsMissing =
          _role == UserRole.vet && !_hasRequiredDocuments;
    });

    if (!_consent || _documentsMissing || _readingDocuments) return;

    final controller = ref.read(authControllerProvider.notifier);

    // OWNER REGISTRATION
    if (_role == UserRole.owner) {
      try {
        await controller.signUpOwner(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          password: _password.text,
        );
      } catch (error) {
        if (mounted) {
          setState(() => _error = AppException.from(error));
        }
      }
      return;
    }

    // VET REGISTRATION
    final inProgress =
    ref.read(vetRegistrationInProgressProvider.notifier);

    setState(() => _vetSubmitting = true);
    inProgress.set(true);

    try {

      // Existing logged-in vet account reuse
      final existing = ref.read(currentUserProvider).value;

      final userId = existing?.id ??
          await controller.createVetAccount(
            fullName: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            password: _password.text,
          );

      // STEP 1: Submit application FIRST
      // This creates the vet_profiles row.
      await controller.submitVetApplication(
        clinicName: _clinic.text.trim(),
        degree: _degree.text.trim(),
        university: _university.text.trim(),
        graduationYear: _graduationYear.text.trim(),
        licenseNumber: _license.text.trim(),
        licenseAuthority: _authority.text.trim(),
        documentPaths: const [],
      );

      // STEP 2: Upload documents AFTER vet_profiles exists
      for (final document in _documents) {
        await controller.uploadVetDocument(
          userId: userId,
          fileName: document.name,
          bytes: document.bytes,
          contentType: _contentType(document.extension),
          docType: document.docType,
        );
      }



      inProgress.set(false);

      ref.invalidate(currentUserProvider);
      await ref.read(currentUserProvider.future);

      if (!mounted) return;

      showAppSnackBar(
        context,
        'Application submitted for admin review.',
      );

      context.go(RouteNames.vetVerification);

    } catch (error) {
      inProgress.set(false);

      if (mounted) {
        setState(() {
          _error = AppException.from(error);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _vetSubmitting = false);
      }
    }
  }


  String _contentType(String extension) => switch (extension) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    _ => 'image/jpeg',
  };

  Widget _personalDetails() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Personal details', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Full Name',
        controller: _name,
        prefixIcon: Icons.person_outline,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        validator: Validators.fullName,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Email Address',
        controller: _email,
        prefixIcon: Icons.mail_outline,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.email],
        validator: Validators.email,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Phone Number',
        hint: '03XX XXXXXXX',
        controller: _phone,
        prefixIcon: Icons.phone_outlined,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.telephoneNumber],
        validator: Validators.phone,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Password',
        controller: _password,
        prefixIcon: Icons.lock_outline,
        isPassword: true,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.newPassword],
        helperText: 'At least 8 characters, one number and one symbol',
        validator: Validators.password,
      ),
    ],
  );

  Widget _professionalDetails() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Professional details',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Clinic / Practice name',
        controller: _clinic,
        prefixIcon: Icons.local_hospital_outlined,
        validator: (v) => Validators.required(v, 'Clinic name'),
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Veterinary degree',
        hint: 'e.g. DVM',
        controller: _degree,
        prefixIcon: Icons.school_outlined,
        validator: (v) => Validators.required(v, 'Degree'),
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'University',
        controller: _university,
        prefixIcon: Icons.account_balance_outlined,
        validator: (v) => Validators.required(v, 'University'),
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Graduation year',
        hint: 'e.g. 2022',
        controller: _graduationYear,
        keyboardType: TextInputType.number,
        prefixIcon: Icons.calendar_today_outlined,
        validator: _yearValidator,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'License / registration number',
        controller: _license,
        prefixIcon: Icons.badge_outlined,
        validator: (v) => Validators.required(v, 'License number'),
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'License issuing authority',
        controller: _authority,
        prefixIcon: Icons.verified_outlined,
        validator: (v) => Validators.required(v, 'Issuing authority'),
      ),
    ],
  );

  String? _yearValidator(String? value) {
    final required = Validators.required(value, 'Graduation year');
    if (required != null) return required;
    final year = int.tryParse(value!.trim());
    if (year == null || year < 1950 || year > DateTime.now().year) {
      return 'Enter a valid graduation year';
    }
    return null;
  }

  Widget _documentsAndConsent() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Documents & consent',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 8),
      Text(
        'Upload your degree certificate and veterinary license (PDF, JPG or PNG; up to 5 MB each, 5 files max). Text will be read automatically. Review and correct the fields before submitting.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: _readingDocuments ? null : _pickDocuments,
        icon: const Icon(Icons.upload_file),
        label: Text(_readingDocuments ? 'Reading documents...' : 'Choose documents'),
      ),
      if (_readingDocuments) const LinearProgressIndicator(),
      if (_ocrMessage != null) ...[
        const SizedBox(height: 8),
        Text(_ocrMessage!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],

      for (final (index, document) in _documents.indexed)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.description_outlined),
          title: Text(document.name),
          subtitle: DropdownButton<String>(
            value: document.docType,
            isExpanded: true,
            items: const [
              DropdownMenuItem(
                value: 'degree',
                child: Text('Degree certificate'),
              ),
              DropdownMenuItem(
                value: 'license',
                child: Text('Veterinary license'),
              ),
              DropdownMenuItem(
                value: 'clinic_registration',
                child: Text('Clinic registration'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _documents[index] = _RegistrationDocument(
                  document.name,
                  document.bytes,
                  document.extension,
                  docType: value,
                );
              });
            },
          ),
          trailing: IconButton(
            tooltip: 'Remove ${document.name}',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() {
              _documents.removeAt(index);
            }),
          ),
        ),
      if (_documentsMissing)
        const Text(
          'Degree certificate and veterinary license are both required.',
          style: TextStyle(color: AppColors.error, fontSize: 12.5),
        ),
      const SizedBox(height: 12),
      Text(
        'Please review all extracted details. OCR can make mistakes and does not prove a document is genuine. Your application stays pending until an admin checks the original documents.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 12),
      CheckboxListTile(
        value: _consent,
        onChanged: (value) => setState(() {
          _consent = value ?? false;
          _consentMissing = false;
        }),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'I consent to secure storage and admin review of my registration documents.',
        ),
      ),
      if (_consentMissing)
        const Text(
          'Please accept to continue.',
          style: TextStyle(color: AppColors.error, fontSize: 12.5),
        ),
    ],
  );

  Widget _errorBanner() => AnimatedSize(
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
    alignment: Alignment.topCenter,
    child: _error == null
        ? const SizedBox(width: double.infinity)
        : Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: ErrorBanner.fromException(
        _error!,
        onClose: () => setState(() => _error = null),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final loading =
        ref.watch(authControllerProvider).isLoading || _vetSubmitting;
    ref.listen(authControllerProvider, (_, next) {
      if (next.hasError) {
        setState(() => _error = AppException.from(next.error!));
      }
    });
    final vet = _role == UserRole.vet;
    final screen = !vet || _step == 0
        ? _personalDetails()
        : _step == 1
        ? _professionalDetails()
        : _documentsAndConsent();
    final currentFormKey = vet ? _formKeys[_step] : _formKeys[0];

    return AuthScaffold(
      isLoading: loading,
      loadingMessage: vet
          ? 'Submitting your application...'
          : 'Creating your account...',
      child: Form(
        key: currentFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthLogo(),
            const SizedBox(height: 16),
            Text(
              widget.vetApplicationOnly
                  ? 'Veterinarian Application'
                  : 'Create Account',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              widget.vetApplicationOnly
                  ? 'Finish your veterinarian application.'
                  : 'Choose your account type and enter your details.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (!widget.vetApplicationOnly) ...[
              const SizedBox(height: 20),
              Text('I am a', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              RoleSelector(
                selected: _role,
                onChanged: loading
                    ? (_) {}
                    : (role) => setState(() {
                  _role = role;
                  _step = 0;
                }),
              ),
            ],
            if (vet) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: (_step + 1) / 3),
              const SizedBox(height: 8),
              Text(
                'Step ${_step + 1} of 3',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 16),
            screen,
            if (!vet || _step == 2) ...[
              if (!vet) ...[
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _consent,
                  onChanged: (value) => setState(() {
                    _consent = value ?? false;
                    _consentMissing = false;
                  }),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'I consent to Pawsage securely storing my account details.',
                  ),
                ),
                if (_consentMissing)
                  const Text(
                    'Please accept to continue.',
                    style: TextStyle(color: AppColors.error, fontSize: 12.5),
                  ),
              ],
              const SizedBox(height: 12),
              _errorBanner(),
              AppButton(
                label: vet ? 'Submit for review' : 'Create owner account',
                icon: Icons.arrow_forward,
                onPressed: _readingDocuments ? null : _submit,
              ),
              if (vet && _step > _firstStep) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: loading ? null : () => setState(() => _step--),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back'),
                ),
              ],
            ] else ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  if (_step > _firstStep)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: loading
                            ? null
                            : () => setState(() => _step--),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Back'),
                      ),
                    ),
                  if (_step > _firstStep) const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Next',
                      icon: Icons.arrow_forward,
                      onPressed: loading ? null : _submit,
                    ),
                  ),
                ],
              ),
            ],
            if (!widget.vetApplicationOnly) ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Already have an account?'),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => context.go(RouteNames.signIn),
                    child: const Text('Sign In'),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: loading
                      ? null
                      : () => ref.read(authRepositoryProvider).signOut(),
                  child: const Text('Sign out'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
