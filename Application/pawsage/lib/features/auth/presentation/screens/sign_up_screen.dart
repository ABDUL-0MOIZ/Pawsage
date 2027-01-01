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
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../domain/entities/user_role.dart';
import '../../data/services/vet_document_ocr_service.dart';
import '../providers/auth_controller.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_page_layout.dart';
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
    this.recognizedText = '',
  });

  final String name;
  final Uint8List bytes;
  final String extension;
  final String docType;
  final String recognizedText;
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKeys = List.generate(5, (_) => GlobalKey<FormState>());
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
  int get _firstStep => widget.vetApplicationOnly ? 2 : 0;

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

  Future<void> _pickDocuments({String? requiredType}) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      allowMultiple: requiredType == null,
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
          text = await _ocrService.readText(bytes: bytes, extension: extension);
        } catch (_) {
          // Keep the attachment available for manual classification.
        }

        if (!mounted) return;

        if (text.trim().isEmpty) {
          incomplete = true;
        }

        final docType = requiredType ?? _guessDocumentType(text);

        _documents.add(
          _RegistrationDocument(
            file.name,
            bytes,
            extension,
            docType: docType,
            recognizedText: text,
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
        _ocrMessage = 'Could not read one of the files. You can still enter details manually.';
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
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final lower = line.toLowerCase();
        for (final label in labels) {
          final key = label.replaceFirst(RegExp(r':$'), '');
          final index = lower.indexOf(key);
          if (index >= 0) {
            final value = line
                .substring(index + key.length)
                .replaceFirst(RegExp(r'^\s*[:：#-]?\s*'), '')
                .trim();
            if (value.length >= 2) return value;
            if (i + 1 < lines.length) return lines[i + 1];
          }
        }
      }
      return null;
    }

    if (docType == 'degree') {
      final degree = findValue(['degree name:', 'degree:', 'qualification:']);
      final university = findValue([
        'university:',
        'awarded by:',
        'institution:',
      ]);
      final year = findValue(['graduation year:', 'year of passing:', 'year:']);

      final degreeMatch = RegExp(
        r'\b(DVM|BVSc|B\.V\.Sc|Doctor of Veterinary Medicine)\b',
        caseSensitive: false,
      ).firstMatch(text);
      if (degree != null && _degree.text.isEmpty) {
        _degree.text = degree;
      } else if (degreeMatch != null && _degree.text.isEmpty) {
        _degree.text = degreeMatch.group(0)!;
      }

      if (university != null && _university.text.isEmpty) {
        _university.text = university;
      }

      final yearMatch = RegExp(r'\b(19[5-9]\d|20[0-2]\d)\b')
          .firstMatch(year ?? text);
      if (yearMatch != null && _graduationYear.text.isEmpty) {
        _graduationYear.text = yearMatch.group(0)!;
      }
    }

    if (docType == 'license') {
      final number = findValue([
        'license number:',
        'licence number:',
        'registration no:',
        'registration number:',
      ]);
      final authority = findValue([
        'issuing authority:',
        'issued by:',
        'authority:',
        'veterinary council:',
      ]);
      if (number != null && _license.text.isEmpty) {
        _license.text = number;
      }
      if (authority != null && _authority.text.isEmpty) {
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

      if (clinic != null && _clinic.text.isEmpty) {
        _clinic.text = clinic;
      }
    }
  }

  // PART 1: sign_up_screen.dart mein `Future<void> _submit()` se le kar
  // `Widget _professionalDetails()` se bilkul pehle tak sab is se replace karein.

  bool _privacy = false;
  bool _privacyMissing = false;
  String? _status; // null = form, 'verify' = check email, 'inUse'

  bool _isEmailInUse(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('email') &&
        (text.contains('already registered') ||
            text.contains('already in use') ||
            text.contains('already exists') ||
            text.contains('already_exists'));
  }

  void _handleError(Object error) {
    if (!mounted) return;
    setState(() {
      if (_role == UserRole.vet &&
          error.toString().toLowerCase().contains(
            'email confirmation is enabled',
          )) {
        _error = null;
        _status = 'verify';
      } else if (_isEmailInUse(error)) {
        _error = null;
        _status = 'inUse';
      } else {
        _error = AppException.from(error);
      }
    });
  }

  Future<void> _checkLicenseNumber() async {
    final available = await ref
        .read(authControllerProvider.notifier)
        .isVetLicenseAvailable(_license.text.trim());
    if (!available) {
      throw const AppException(
        'An account already uses this registration number. You cannot create another account with it. Please check the number.',
        title: 'Duplicate registration number',
      );
    }
  }

  Future<void> _chooseMissingDocument() async {
    final types = _documents.map((document) => document.docType).toSet();
    final missing = types.contains('degree') ? 'license' : 'degree';
    await _pickDocuments(requiredType: missing);
    if (!mounted || !_hasRequiredDocuments) return;
    setState(() => _step = _consent ? 4 : 2);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    final valid = _formKeys[_step].currentState!.validate();
    if (_step == 0) setState(() => _privacyMissing = !_privacy);
    if (!valid || (_step == 0 && !_privacy)) return;

    if (_role == UserRole.vet && _step == 0) {
      setState(() => _step = 2);
      return;
    }

    if (_role == UserRole.vet && _step == 2) {
      if (!_hasRequiredDocuments) {
        setState(() => _step = 3);
        return;
      }
      setState(() => _consentMissing = !_consent);
      if (_consent) setState(() => _step = 4);
      return;
    }

    if (_role == UserRole.vet && _step == 3) {
      await _chooseMissingDocument();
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
      await _checkLicenseNumber();
      final existing = ref.read(currentUserProvider).value;
      final userId =
          existing?.id ??
          await controller.createVetAccount(
            fullName: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            password: _password.text,
            licenseNumber: _license.text.trim(),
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

  Widget _professionalDetails({bool review = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!review) ...[
        Text(
          'Professional details',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
      ],
      AppTextField(
        label: 'Clinic / Practice name',
        controller: _clinic,
        prefixIcon: review ? null : Icons.local_hospital_outlined,
        validator: (v) => Validators.required(v, 'Clinic name'),
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Veterinary degree',
        hint: 'e.g. DVM',
        controller: _degree,
        prefixIcon: review ? null : Icons.school_outlined,
        validator: (v) => Validators.required(v, 'Degree'),
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'University',
        controller: _university,
        prefixIcon: review ? null : Icons.account_balance_outlined,
        validator: (v) => Validators.required(v, 'University'),
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'Graduation year',
        hint: 'e.g. 2022',
        controller: _graduationYear,
        keyboardType: TextInputType.number,
        prefixIcon: review ? null : Icons.calendar_today_outlined,
        validator: _yearValidator,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'License / registration number',
        controller: _license,
        prefixIcon: review ? null : Icons.badge_outlined,
        validator: _licenseValidator,
      ),
      const SizedBox(height: 16),
      AppTextField(
        label: 'License issuing authority',
        controller: _authority,
        prefixIcon: review ? null : Icons.verified_outlined,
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

  String? _licenseValidator(String? value) {
    final required = Validators.required(value, 'License number');
    if (required != null) return required;
    final normalized = value!.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (normalized.length > 100 ||
        !RegExp(r'[A-Za-z0-9]').hasMatch(normalized)) {
      return 'Enter a valid registration number.';
    }
    return null;
  }

  String _documentLabel(String type) => switch (type) {
    'license' => 'Veterinary license',
    'clinic_registration' => 'Clinic registration',
    _ => 'Veterinary degree',
  };

  Future<void> _editDocument(int index) async {
    final document = _documents[index];
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final type in ['degree', 'license', 'clinic_registration'])
              ListTile(
                title: Text(_documentLabel(type)),
                trailing: document.docType == type
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(context, type),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove document'),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    setState(() {
      if (choice == 'remove') {
        _documents.removeAt(index);
      } else {
        _documents[index] = _RegistrationDocument(
          document.name,
          document.bytes,
          document.extension,
          docType: choice,
          recognizedText: document.recognizedText,
        );
        _fillDetailsFromDocument(document.recognizedText, choice);
      }
      if (_step == 3 && _hasRequiredDocuments) {
        _step = _consent ? 4 : 2;
      }
    });
  }

  Widget _documentCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    bool missing = false,
  }) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFE2E9E3)),
    ),
    child: ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: missing ? const Color(0xFFF8DED8) : const Color(0xFFD5E9DF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: missing ? AppColors.error : AuthPageStyle.green,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: AuthPageStyle.green),
    ),
  );

  Widget _documentsAndConsent() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Material(
        color: const Color(0xFFD5E9DF),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _readingDocuments ? null : () => _pickDocuments(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
            child: Column(
              children: [
                const Icon(
                  Icons.upload_outlined,
                  color: AuthPageStyle.green,
                  size: 26,
                ),
                const SizedBox(height: 8),
                Text(
                  _readingDocuments
                      ? 'Reading documents...'
                      : 'Choose documents',
                  style: const TextStyle(
                    color: AuthPageStyle.green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'PDF, JPG or PNG · Up to 5 MB each',
                  style: TextStyle(fontSize: 12, color: AuthPageStyle.muted),
                ),
              ],
            ),
          ),
        ),
      ),
      if (_readingDocuments) const LinearProgressIndicator(),
      const SizedBox(height: 18),
      for (final (index, document) in _documents.indexed)
        _documentCard(
          title: document.name,
          subtitle: _documentLabel(document.docType),
          icon: Icons.description_outlined,
          onTap: () => _editDocument(index),
        ),
      if (_ocrMessage != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(_ocrMessage!, style: authBodyStyle),
        ),
      CheckboxListTile(
        value: _consent,
        onChanged: (value) => setState(() {
          _consent = value ?? false;
          _consentMissing = false;
        }),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'I agree to share these documents with reviewers for verification.',
        ),
      ),
      if (_consentMissing)
        const Text(
          'Please accept to continue.',
          style: TextStyle(color: AppColors.error),
        ),
    ],
  );

  Widget _missingDocumentView() {
    final types = _documents.map((document) => document.docType).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final type in ['degree', 'license'])
          _documentCard(
            title: types.contains(type)
                ? _documentLabel(type)
                : type == 'degree'
                ? 'Add degree'
                : 'Add registration',
            subtitle: types.contains(type)
                ? _documents
                      .firstWhere((document) => document.docType == type)
                      .name
                : 'Choose a clear image or PDF',
            icon: types.contains(type)
                ? Icons.description_outlined
                : Icons.upload_outlined,
            missing: !types.contains(type),
            onTap: () async {
              if (types.contains(type)) {
                final index = _documents.indexWhere(
                  (document) => document.docType == type,
                );
                await _editDocument(index);
              } else {
                await _pickDocuments(requiredType: type);
                if (mounted && _hasRequiredDocuments) {
                  setState(() => _step = _consent ? 4 : 2);
                }
              }
            },
          ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8DED8),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              Icon(Icons.warning_amber_outlined, color: AppColors.error),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'A required document is missing. Your application has not been submitted.',
                  style: TextStyle(color: AppColors.error, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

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

  Widget _documentStage(bool loading) {
    final title = switch (_step) {
      2 => 'Supporting documents',
      3 => 'Missing document',
      _ => 'Check scanned details',
    };
    final label = _step == 4 ? 'DOCUMENT REVIEW / 03' : 'VETERINARIAN / 03';
    final content = switch (_step) {
      2 => _documentsAndConsent(),
      3 => _missingDocumentView(),
      _ => _professionalDetails(review: true),
    };
    return AuthPageLayout(
      footer: [
        AuthPrimaryButton(
          label: loading
              ? 'Submitting...'
              : _step == 2
              ? 'Review scanned details'
              : _step == 3
              ? 'Choose document'
              : 'Confirm and submit',
          onPressed: loading || _readingDocuments
              ? null
              : _step == 3
              ? _chooseMissingDocument
              : _submit,
        ),
        const SizedBox(height: 28),
      ],
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton.filledTonal(
            tooltip: 'Back',
            onPressed: loading || _readingDocuments
                ? null
                : () async {
                    if (_step == 2 && widget.vetApplicationOnly) {
                      await ref.read(authRepositoryProvider).signOut();
                    } else {
                      setState(() => _step = _step == 2 ? 0 : 2);
                    }
                  },
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AuthPageStyle.green,
            ),
            icon: const Icon(Icons.arrow_back, size: 20),
          ),
        ),
        const SizedBox(height: 16),
        Text(title, style: authTitleStyle),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AuthPageStyle.green,
          ),
        ),
        if (_step == 4) ...[
          const SizedBox(height: 8),
          const Text(
            'Review the details read from your documents and fill in anything missing.',
            style: authBodyStyle,
          ),
        ],
        const SizedBox(height: 24),
        Form(key: _formKeys[_step], child: content),
        _errorBanner(),
        const SizedBox(height: 24),
      ],
    );
  }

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
              ? _role == UserRole.vet
                    ? 'Verify your email, then sign in and complete your veterinary application. You will need to select your documents again.'
                    : 'Use the verification link in your inbox, then return here to sign in.'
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
    if (vet && _step >= 2) return _documentStage(loading);
    final screen = _personalDetails();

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
              LinearProgressIndicator(value: 1 / 3, color: green),
              const SizedBox(height: 6),
              Text('Step 1 of 3', style: const TextStyle(fontSize: 11)),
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
                !vet ? 'Create owner account' : 'Next • Supporting documents',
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
