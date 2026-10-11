import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import '../domain/models/pdf_operation.dart';

/// Offline processing currently supports only the operations implemented below.
/// Unsupported operations deliberately fail rather than returning fake output.
class PdfEngineService {
  static const int _maxInputBytes = 100 * 1024 * 1024;

  static Future<PdfOperationResult> executeOperation(
    PdfOperationRequest request,
  ) async {
    try {
      final inputBytes = request.inputBytes ??
          (request.inputPath.isNotEmpty
              ? await File(request.inputPath).readAsBytes()
              : null);

      if (inputBytes == null || inputBytes.isEmpty) {
        return _failure('Choose a non-empty input file first.');
      }
      if (inputBytes.length > _maxInputBytes) {
        return _failure('Input file exceeds the 100 MB processing limit.');
      }

      switch (request.featureId) {
        case 'jpg_to_pdf':
          return await _imageToPdf(inputBytes);
        case 'txt_to_pdf':
        case 'csv_to_pdf':
          return await _textToPdf(inputBytes, request.featureId);
        default:
          return _failure(
            'The "\${request.featureId}" operation is not implemented yet. '
            'No output was created and the input file was not changed.',
          );
      }
    } on FormatException {
      return _failure('The input file is not valid UTF-8 text or is in an unsupported format.');
    } on FileSystemException {
      return _failure('The input file could not be read. Check that it still exists and is accessible.');
    } catch (_) {
      return _failure('Processing failed. Check that the file is valid and try again.');
    }
  }

  static Future<PdfOperationResult> _imageToPdf(Uint8List bytes) async {
    if (!_hasJpegSignature(bytes)) {
      return _failure('JPG to PDF accepts JPEG images only. The selected file is not a valid JPEG.');
    }

    final document = pw.Document();
    document.addPage(
      pw.Page(
        build: (_) => pw.Center(
          child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain),
        ),
      ),
    );
    final output = await document.save();
    return _success(
      output,
      'Image converted to PDF.',
      'image_to_pdf_\${DateTime.now().millisecondsSinceEpoch}.pdf',
      bytes.length,
    );
  }

  static Future<PdfOperationResult> _textToPdf(
    Uint8List bytes,
    String featureId,
  ) async {
    final text = utf8.decode(bytes);
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(36),
        build: (_) => [
          pw.Paragraph(text: text.isEmpty ? ' ' : text),
        ],
      ),
    );

    final output = await document.save();
    final prefix = featureId == 'csv_to_pdf' ? 'csv' : 'text';
    return _success(
      output,
      featureId == 'csv_to_pdf'
          ? 'CSV text exported to PDF. Table formatting is not currently supported.'
          : 'Text converted to PDF.',
      '\${prefix}_to_pdf_\${DateTime.now().millisecondsSinceEpoch}.pdf',
      bytes.length,
    );
  }

  static bool _hasJpegSignature(Uint8List bytes) =>
      bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF;

  static PdfOperationResult _success(
    Uint8List output,
    String message,
    String name,
    int originalSize,
  ) =>
      PdfOperationResult(
        success: true,
        message: message,
        outputBytes: output,
        outputName: name,
        originalSize: originalSize,
        compressedSize: output.length,
      );

  static PdfOperationResult _failure(String message) =>
      PdfOperationResult(success: false, message: message);
}
