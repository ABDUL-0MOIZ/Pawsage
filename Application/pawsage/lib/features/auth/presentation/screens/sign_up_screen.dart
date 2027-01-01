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
import '../widgets/auth_status_view.dart';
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


  // PART 1: sign_up_screen.dart mein `Future<void> _submit()` se le kar
// `Widget _professionalDetails()` se bilkul pehle tak sab is se replace karein.

  bool _privacy = false;
  bool _privacyMissing = false;
  String? _status; // null = form, 'verify' = check email, 'inUse'

  bool _isEmailInUse(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('already registered') ||
        text.contains('already in use') ||
        text.contains('already exists') ||
        text.contains('already_exists');
  }

  void _handleError(Object error) {
    if (!mounted) return;
    setState(() {
      if (_isEmailInUse(error)) {
        _error = null;
        _status = 'inUse';
      } else {
        _error = AppException.from(error);
      }
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    final valid = _formKeys[_step].currentState!.validate();
    if (_step == 0) setState(() => _privacyMissing = !_privacy);
    if (!valid || (_step == 0 && !_privacy)) return;

    if (_role == UserRole.vet && _step < 2) {
      setState(() => _step++);
      return;
    }

    if (_role == UserRole.vet) {
      setState(() {
        _consentMissing = !_consent;
        _documentsMissing = !_hasRequiredDocuments;
      });
      if (!_consent || _documentsMissing || _readingDocuments) return;
    }

    final controller = ref.read(authControllerProvider.notifier);

    // OWNER
    if (_role == UserRole.owner) {
      try {
        await controller.signUpOwner(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          password: _password.text,
        );
        if (!mounted) return;

        final state = ref.read(authControllerProvider);
        if (state.hasError) return _handleError(state.error!);

        ref.invalidate(currentUserProvider);
        final user = await ref.read(currentUserProvider.future);
        // Session nahi bani to email verify karni hai
        if (mounted && user == null) setState(() => _status = 'verify');
      } catch (error) {
        _handleError(error);
      }
      return;
    }

    // VET
    final inProgress = ref.read(vetRegistrationInProgressProvider.notifier);
    setState(() => _vetSubmitting = true);
    inProgress.set(true);

    try {
      final existing = ref.read(currentUserProvider).value;
      final userId = existing?.id ??
          await controller.createVetAccount(
            fullName: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            password: _password.text,
          );

      await controller.submitVetApplication(
        clinicName: _clinic.text.trim(),
        degree: _degree.text.trim(),
        university: _university.text.trim(),
        graduationYear: _graduationYear.text.trim(),
        licenseNumber: _license.text.trim(),
        licenseAuthority: _authority.text.trim(),
        documentPaths: const [],
      );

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

      showAppSnackBar(context, 'Application submitted for admin review.');
      context.go(RouteNames.vetVerification);
    } catch (error) {
      inProgress.set(false);
      _handleError(error);
    } finally {
      if (mounted) setState(() => _vetSubmitting = false);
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
      AppTextField(
        label: 'Full name',
        hint: 'Enter full name',
        controller: _name,
        prefixIcon: Icons.person_outline,
        iconAtEnd: true,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        validator: Validators.fullName,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Email address',
        hint: 'Enter email address',
        controller: _email,
        prefixIcon: Icons.mail_outline,
        iconAtEnd: true,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.email],
        validator: (v) => Validators.email(v) == null
            ? null
            : 'Enter a complete email address.',
      ),
      const SizedBox(height: 28),
      AppTextField(
        label: 'Phone number',
        hint: 'Enter phone number',
        controller: _phone,
        prefixIcon: Icons.phone_outlined,
        iconAtEnd: true,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.telephoneNumber],
        validator: Validators.phone,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Password',
        hint: 'At least 8 characters',
        controller: _password,
        isPassword: true,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.newPassword],
        validator: (v) => (v ?? '').length < 8
            ? 'Use a longer password.'
            : Validators.password(v),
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
    const green = Color(0xFF145643);
    const dark = Color(0xFF17251F);

    final loading =
        ref.watch(authControllerProvider).isLoading || _vetSubmitting;
    ref.listen(authControllerProvider, (_, next) {
      if (next.hasError) {
        setState(() => _error = AppException.from(next.error!));
      }
    });

    if (_status != null) {
      final verify = _status == 'verify';
      void toSignIn() => context.go(RouteNames.signIn);
      return AuthScaffold(
        isLoading: loading,
        child: AuthStatusView(
          warning: !verify,
          title: verify ? 'Check your email' : 'Email already in use',
          message: verify
              ? 'Use the verification link in your inbox, then return here to sign in.'
              : 'Try signing in or reset the password for your existing account.',
          buttonLabel: verify ? 'Back to sign in' : 'Sign in',
          onPressed: toSignIn,
          onBack: () => setState(() => _status = null),
          secondaryLabel: verify ? 'Use another email' : null,
          onSecondary: () => setState(() {
            _email.clear();
            _status = null;
          }),
        ),
      );
    }

    final vet = _role == UserRole.vet;
    final lastStep = !vet || _step == 2;
    final screen = !vet || _step == 0
        ? _personalDetails()
        : _step == 1
        ? _professionalDetails()
        : _documentsAndConsent();

    return AuthScaffold(
      isLoading: loading,
      loadingMessage: vet
          ? 'Submitting your application...'
          : 'Creating your account...',
      child: Form(
        key: vet ? _formKeys[_step] : _formKeys[0],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Back button (vet steps mein pichle step par jata hai)
            if (!widget.vetApplicationOnly || _step > _firstStep)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back, size: 18, color: green),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFECEFEB)),
                  ),
                  onPressed: loading
                      ? null
                      : () {
                    if (vet && _step > _firstStep) {
                      setState(() => _step--);
                    } else {
                      context.go(RouteNames.signIn);
                    }
                  },
                ),
              ),
            const SizedBox(height: 18),
            Text(
              widget.vetApplicationOnly
                  ? 'Veterinarian application'
                  : 'Create an account',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: dark,
              ),
            ),
            const SizedBox(height: 26),
            if (!widget.vetApplicationOnly) ...[
              RoleSelector(
                selected: _role,
                onChanged: loading
                    ? (_) {}
                    : (role) => setState(() {
                  _role = role;
                  _step = 0;
                }),
              ),
              const SizedBox(height: 22),
            ],
            if (vet) ...[
              LinearProgressIndicator(value: (_step + 1) / 3, color: green),
              const SizedBox(height: 6),
              Text('Step ${_step + 1} of 3',
                  style: const TextStyle(fontSize: 11)),
              const SizedBox(height: 14),
            ],
            screen,
            const SizedBox(height: 8),

            // Privacy checkbox: owner aur vet step 1
            if (_step == 0) ...[
              InkWell(
                onTap: loading
                    ? null
                    : () => setState(() {
                  _privacy = !_privacy;
                  _privacyMissing = false;
                }),
                child: Semantics(
                  checked: _privacy,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          _privacy
                              ? Icons.check_circle_outline
                              : Icons.radio_button_unchecked,
                          size: 18,
                          color: green,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'I accept the privacy notice',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: green,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_privacyMissing)
                const Text(
                  'Please accept to continue.',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
            ],

            _errorBanner(),
            const SizedBox(height: 4),
            FilledButton(
              onPressed: loading || _readingDocuments ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                !vet
                    ? 'Create owner account'
                    : lastStep
                    ? 'Submit for review'
                    : _step == 0
                    ? 'Next • Practice details'
                    : 'Next',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: loading
                  ? null
                  : () {
                if (widget.vetApplicationOnly) {
                  ref.read(authRepositoryProvider).signOut();
                } else {
                  context.go(RouteNames.signIn);
                }
              },
              style: TextButton.styleFrom(foregroundColor: green),
              child: Text(
                widget.vetApplicationOnly
                    ? 'Sign out'
                    : 'Already registered? Sign in',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}
