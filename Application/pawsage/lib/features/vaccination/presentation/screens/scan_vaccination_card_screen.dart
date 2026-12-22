import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';

/// Reads a printed vaccination card and returns editable details to the
/// manual vaccination form. OCR suggestions must be checked by the owner.
class ScanVaccinationCardScreen extends StatefulWidget {
  const ScanVaccinationCardScreen({super.key});

  @override
  State<ScanVaccinationCardScreen> createState() =>
      _ScanVaccinationCardScreenState();
}

class _ScanVaccinationCardScreenState
    extends State<ScanVaccinationCardScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _recognizer =
      TextRecognizer(script: TextRecognitionScript.latin);
  final TextEditingController _vaccineController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  File? _image;
  DateTime? _doseDate;
  String _recognizedText = '';
  bool _isProcessing = false;
  String? _error;

  @override
  void dispose() {
    _recognizer.close();
    _vaccineController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _chooseImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2400,
      );
      if (picked == null || !mounted) return;

      setState(() {
        _image = File(picked.path);
        _recognizedText = '';
        _vaccineController.clear();
        _dateController.clear();
        _doseDate = null;
        _error = null;
        _isProcessing = true;
      });

      final result = await _recognizer.processImage(
        InputImage.fromFilePath(picked.path),
      );
      if (!mounted) return;

      final text = result.text.trim();
      final extractedName = _extractVaccineName(text);
      final extractedDate = _extractDate(text);

      setState(() {
        _recognizedText = text;
        _vaccineController.text = extractedName ?? '';
        _doseDate = extractedDate;
        _dateController.text = _formatDate(extractedDate);
        _isProcessing = false;
        if (text.isEmpty) {
          _error = 'No readable text found. Try a clearer photo.';
        } else if (extractedName == null && extractedDate == null) {
          _error = 'Text was read, but vaccine name/date could not be identified. Enter them manually.';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _error = 'Could not read this image. Please try another clear photo.';
      });
      debugPrint('Vaccination card OCR failed: $error');
    }
  }

  String? _extractVaccineName(String text) {
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.length >= 2)
        .toList();

    const vaccineTerms = [
      'vaccine', 'vaccination', 'rabies', 'fvrcp', 'dhpp', 'dapp',
      'distemper', 'parvo', 'bordetella', 'leptospirosis',
      'hepatitis', 'feline', 'canine', 'booster',
    ];

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (vaccineTerms.any(lower.contains) &&
          !_looksLikeDateLine(line)) {
        return line.replaceAll(RegExp(r'\s+'), ' ');
      }
    }

    final candidates = lines.where((line) {
      final lower = line.toLowerCase();
      return !_looksLikeDateLine(line) &&
          !lower.contains('owner') &&
          !lower.contains('patient') &&
          !lower.contains('clinic') &&
          !lower.contains('hospital') &&
          !lower.contains('date') &&
          !lower.contains('phone') &&
          !lower.contains('address');
    }).toList();

    return candidates.isEmpty ? null : candidates.first;
  }

  bool _looksLikeDateLine(String value) =>
      RegExp(r'\b\d{1,4}[-/.]\d{1,2}[-/.]\d{1,4}\b')
          .hasMatch(value);

  DateTime? _extractDate(String text) {
    final numericPatterns = [
      RegExp(r'\b(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})\b'),
      RegExp(r'\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})\b'),
    ];

    for (var i = 0; i < numericPatterns.length; i++) {
      final match = numericPatterns[i].firstMatch(text);
      if (match == null) continue;
      final first = int.parse(match.group(1)!);
      final second = int.parse(match.group(2)!);
      final third = int.parse(match.group(3)!);
      final year = i == 0 ? first : third;
      final month = second;
      final day = i == 0 ? third : first;
      final date = _validDate(year, month, day);
      if (date != null) return date;
    }

    // Printed cards often use dates such as "12 Dec 2026" or "Dec 12, 2026".
    const monthNumbers = {
      'jan': 1, 'january': 1, 'feb': 2, 'february': 2,
      'mar': 3, 'march': 3, 'apr': 4, 'april': 4,
      'may': 5, 'jun': 6, 'june': 6, 'jul': 7, 'july': 7,
      'aug': 8, 'august': 8, 'sep': 9, 'sept': 9, 'september': 9,
      'oct': 10, 'october': 10, 'nov': 11, 'november': 11,
      'dec': 12, 'december': 12,
    };
    final monthPattern = RegExp(
      r'\b(\d{1,2})\s+([A-Za-z]{3,9})\.?[,]?\s+(\d{4})\b'
      r'|\b([A-Za-z]{3,9})\.?\s+(\d{1,2})[,]?\s+(\d{4})\b',
      caseSensitive: false,
    );
    for (final match in monthPattern.allMatches(text)) {
      final day = int.tryParse(match.group(1) ?? match.group(5) ?? '');
      final monthName = (match.group(2) ?? match.group(4) ?? '').toLowerCase();
      final year = int.tryParse(match.group(3) ?? match.group(6) ?? '');
      final month = monthNumbers[monthName];
      if (day == null || month == null || year == null) continue;
      final date = _validDate(year, month, day);
      if (date != null) return date;
    }
    return null;
  }

  DateTime? _validDate(int year, int month, int day) {
    if (year < 2000 || year > DateTime.now().year ||
        month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final date = DateTime(year, month, day);
    return date.year == year && date.month == month && date.day == day
        ? date
        : null;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _useScannedDetails() {
    final name = _vaccineController.text.trim();
    if (name.isEmpty && _doseDate == null) {
      setState(() => _error = 'No vaccine details to use. Enter at least a vaccine name or dose date.');
      return;
    }
    Navigator.of(context).pop({
      'vaccineName': name,
      'doseDate': _doseDate,
      'imagePath': _image?.path,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Scan Vaccination Card',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Take a photo or choose a printed vaccination card. We will read the text on your device.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isProcessing
                          ? null
                          : () => _chooseImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Take photo'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isProcessing
                          ? null
                          : () => _chooseImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Choose image'),
                    ),
                  ),
                ],
              ),
              if (_image != null) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    _image!,
                    width: double.infinity,
                    height: 190,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
              if (_isProcessing) ...[
                const SizedBox(height: 24),
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 8),
                const Center(
                  child: Text('Reading card text…',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 12)),
              ],
              if (_recognizedText.isNotEmpty && !_isProcessing) ...[
                const SizedBox(height: 20),
                const Text(
                  'Review detected details',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _vaccineController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Vaccine name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _dateController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Dose date',
                    hintText: 'Not detected',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_month_outlined),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _doseDate ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (picked == null || !mounted) return;
                        setState(() {
                          _doseDate = DateUtils.dateOnly(picked);
                          _dateController.text = _formatDate(_doseDate);
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('View all recognized text'),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SelectableText(
                        _recognizedText,
                        style: const TextStyle(fontSize: 12, height: 1.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _useScannedDetails,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    child: const Text('Use detected details'),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please verify the detected information against the original card before saving.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
