import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:pdfx/pdfx.dart';

/// Reads text from a photo or PDF using on-device Google ML Kit.
class VetDocumentOcrService {
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  Future<String> readText({
    required Uint8List bytes,
    required String extension,
  }) async {
    if (extension == 'pdf') {
      return _readPdf(bytes);
    }

    return _readImage(bytes, extension);
  }

  Future<String> _readImage(Uint8List bytes, String extension) async {
    final imageFile = await _saveTemporaryFile(bytes, extension);

    try {
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final result = await _recognizer.processImage(inputImage);
      return result.text;
    } finally {
      await imageFile.delete();
    }
  }

  Future<String> _readPdf(Uint8List bytes) async {
    final document = await PdfDocument.openData(bytes);
    final pageTexts = <String>[];

    try {
      // Limit processing to 10 pages to keep registration fast and predictable.
      final pageCount = document.pagesCount > 10 ? 10 : document.pagesCount;

      for (var pageNumber = 1; pageNumber <= pageCount; pageNumber++) {
        final page = await document.getPage(pageNumber);

        try {
          final longest = page.width > page.height ? page.width : page.height;
          final scale = longest > 1024 ? 2048.0 / longest : 2.0;
          final renderedPage = await page.render(
            width: page.width * scale,
            height: page.height * scale,
            format: PdfPageImageFormat.png,
          );

          if (renderedPage == null) continue;

          final imageFile = await _saveTemporaryFile(
            renderedPage.bytes,
            'png',
          );

          try {
            final inputImage = InputImage.fromFilePath(imageFile.path);
            final result = await _recognizer.processImage(inputImage);

            if (result.text.trim().isNotEmpty) {
              pageTexts.add(result.text);
            }
          } finally {
            await imageFile.delete();
          }
        } finally {
          await page.close();
        }
      }
    } finally {
      await document.close();
    }

    return pageTexts.join('\n');
  }

  Future<File> _saveTemporaryFile(Uint8List bytes, String extension) async {
    final fileName = 'pawsage_ocr_${DateTime.now().microsecondsSinceEpoch}.$extension';
    final file = File('${Directory.systemTemp.path}/$fileName');
    return file.writeAsBytes(bytes, flush: true);
  }

  Future<void> close() => _recognizer.close();
}
