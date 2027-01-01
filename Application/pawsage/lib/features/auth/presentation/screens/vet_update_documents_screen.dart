import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/snackbar.dart';
import '../providers/auth_controller.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_page_layout.dart';

class VetUpdateDocumentsScreen extends ConsumerStatefulWidget {
  const VetUpdateDocumentsScreen({super.key});

  @override
  ConsumerState<VetUpdateDocumentsScreen> createState() =>
      _VetUpdateDocumentsScreenState();
}

class _VetUpdateDocumentsScreenState
    extends ConsumerState<VetUpdateDocumentsScreen> {
  final Map<String, PlatformFile> _files = {};
  bool _uploading = false;

  Future<void> _pick(String type) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (!mounted || result == null) return;
    final file = result.files.single;
    if (file.bytes == null || file.size == 0 || file.size > 5 * 1024 * 1024) {
      showAppSnackBar(context, 'Choose a readable file up to 5 MB.');
      return;
    }
    setState(() => _files[type] = file);
  }

  Future<void> _submit() async {
    final user = ref.read(currentUserProvider).value;
    if (user == null || _files.isEmpty) return;
    setState(() => _uploading = true);
    try {
      final controller = ref.read(authControllerProvider.notifier);
      for (final entry in _files.entries.toList()) {
        final file = entry.value;
        final extension = file.extension?.toLowerCase();
        await controller.uploadVetDocument(
          userId: user.id,
          fileName: file.name,
          bytes: file.bytes!,
          contentType: extension == 'pdf'
              ? 'application/pdf'
              : extension == 'png'
              ? 'image/png'
              : 'image/jpeg',
          docType: entry.key,
        );
        _files.remove(entry.key);
      }
      if (!mounted) return;
      showAppSnackBar(context, 'Updated documents sent for review.');
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) showAppSnackBar(context, 'Upload failed. Please try again.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthPageLayout(
    footer: [
      AuthPrimaryButton(
        label: _uploading ? 'Uploading...' : 'Submit updated documents',
        onPressed: _uploading || _files.isEmpty ? null : _submit,
      ),
      const SizedBox(height: 24),
    ],
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: IconButton.filledTonal(
          tooltip: 'Back',
          onPressed: _uploading ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      const SizedBox(height: 18),
      const Text('Update documents', style: authTitleStyle),
      const SizedBox(height: 10),
      const Text(
        'Choose clear copies of the documents requested by your reviewer.',
        style: authBodyStyle,
      ),
      const SizedBox(height: 22),
      for (final type in ['degree', 'license'])
        Card(
          elevation: 0,
          child: ListTile(
            leading: const Icon(
              Icons.upload_outlined,
              color: AuthPageStyle.green,
            ),
            title: Text(
              type == 'degree'
                  ? 'Veterinary degree'
                  : 'Professional registration',
            ),
            subtitle: Text(
              _files[type]?.name ?? 'PDF, JPG or PNG · Up to 5 MB',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _uploading ? null : () => _pick(type),
          ),
        ),
      const SizedBox(height: 24),
    ],
  );
}
