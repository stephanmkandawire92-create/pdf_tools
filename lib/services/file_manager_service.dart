import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart' show PdfColor;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_manipulator/pdf_manipulator.dart' as pm;

import '../domain/models/pdf_operation.dart';

/// Offline processing currently supports only the operations implemented below.
/// Unsupported operations deliberately fail rather than returning fake output.
class PdfEngineService {
  static const int _maxInputBytes = 100 * 1024 * 1024;

  static bool isFeatureSupported(String featureId) => {
        'compress_pdf',
        'merge_pdf',
        'rotate_pdf',
        'pdf_to_pdfa',
        'flatten_pdf',
        'watermark_pdf',
        'protect_pdf',
        'unlock_pdf',
        'jpg_to_pdf',
        'txt_to_pdf',
        'csv_to_pdf',
      }.contains(featureId);

  static Future<PdfOperationResult> executeOperation(
    PdfOperationRequest request,
  ) async {
    try {
      if (!isFeatureSupported(request.featureId)) {
        return _failure(
          'The "${request.featureId}" operation is not available in this build. '
          'Only the supported offline tools are enabled.',
        );
      }

      if (request.featureId == 'merge_pdf') {
        return await _mergePdfs(request);
      }

      Uint8List? inputBytes = request.inputBytes;

      // Reject oversized path-backed files before allocating their contents.
      if (inputBytes == null && request.inputPath.isNotEmpty) {
        final file = File(request.inputPath);
        final length = await file.length();
        if (length > _maxInputBytes) {
          return _failure('Input file exceeds the 100 MB processing limit.');
        }
        inputBytes = await file.readAsBytes();
      }

      if (inputBytes == null || inputBytes.isEmpty) {
        return _failure('Choose a non-empty input file first.');
      }
      if (inputBytes.length > _maxInputBytes) {
        return _failure('Input file exceeds the 100 MB processing limit.');
      }

      switch (request.featureId) {
        case 'compress_pdf':
          return await _compressPdf(inputBytes, request.parameters);
        case 'rotate_pdf':
          return await _rotatePdf(inputBytes, request.parameters);
        case 'pdf_to_pdfa':
          return await _convertToPdfA(inputBytes);
        case 'flatten_pdf':
          return await _flattenPdfForms(inputBytes);
        case 'watermark_pdf':
          return await _watermarkPdf(inputBytes, request.parameters);
        case 'protect_pdf':
          return await _protectPdf(inputBytes, request.parameters);
        case 'unlock_pdf':
          return await _unlockPdf(inputBytes, request.parameters);
        case 'jpg_to_pdf':
          return await _imageToPdf(inputBytes);
        case 'txt_to_pdf':
          return await _textToPdf(inputBytes);
        case 'csv_to_pdf':
          return await _csvToPdf(inputBytes);
        default:
          return _failure(
            'The "${request.featureId}" operation is not implemented yet. '
            'No output was created and the input file was not changed.',
          );
      }
    } on FormatException {
      return _failure(
        'The input file is not valid UTF-8 text or is in an unsupported format.',
      );
    } on FileSystemException {
      return _failure(
        'The input file could not be read. Check that it still exists and is accessible.',
      );
    } catch (_) {
      return _failure(
        'Processing failed. Check that the file is valid and try again.',
      );
    }
  }

  static Future<PdfOperationResult> _imageToPdf(Uint8List bytes) async {
    if (!_hasJpegSignature(bytes)) {
      return _failure(
        'JPG to PDF accepts JPEG images only. The selected file is not a valid JPEG.',
      );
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
      'image_to_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
      bytes.length,
    );
  }

  static Future<PdfOperationResult> _textToPdf(Uint8List bytes) async {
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
    return _success(
      output,
      'Text converted to PDF.',
      'text_to_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
      bytes.length,
    );
  }

  static Future<PdfOperationResult> _csvToPdf(Uint8List bytes) async {
    final rows = _parseCsv(utf8.decode(bytes));
    if (rows.isEmpty ||
        rows.every((row) => row.every((cell) => cell.trim().isEmpty))) {
      return _failure('The CSV file does not contain any data.');
    }

    final columnCount = rows.fold<int>(
      0,
      (maximum, row) => row.length > maximum ? row.length : maximum,
    );
    final normalizedRows = rows
        .map(
          (row) => List<String>.generate(
            columnCount,
            (index) => index < row.length ? row[index] : '',
          ),
        )
        .toList(growable: false);

    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            'CSV Export',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Table.fromTextArray(
            context: context,
            data: normalizedRows,
            headerCount: 1,
            cellAlignment: pw.Alignment.centerLeft,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8,
            ),
            cellStyle: const pw.TextStyle(fontSize: 7),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColor(0.91, 0.93, 0.96),
            ),
            border: pw.TableBorder.all(
              color: const PdfColor(0.72, 0.75, 0.79),
              width: 0.5,
            ),
            cellPadding: const pw.EdgeInsets.all(4),
          ),
        ],
      ),
    );

    final output = await document.save();
    return _success(
      output,
      'CSV converted to a PDF table.',
      'csv_to_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
      bytes.length,
    );
  }

  static List<List<String>> _parseCsv(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var quoted = false;
    var endedWithRowBreak = false;

    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      endedWithRowBreak = false;

      if (quoted) {
        if (char == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          field.write(char);
        }
        continue;
      }

      if (char == '"' && field.isEmpty) {
        quoted = true;
      } else if (char == ',') {
        row.add(field.toString());
        field.clear();
      } else if (char == '\n' || char == '\r') {
        if (char == '\r' && i + 1 < input.length && input[i + 1] == '\n') {
          i++;
        }
        row.add(field.toString());
        field.clear();
        rows.add(row);
        row = <String>[];
        endedWithRowBreak = true;
      } else {
        field.write(char);
      }
    }

    if (quoted) {
      throw const FormatException('Unclosed quoted CSV field.');
    }
    if (!endedWithRowBreak || row.isNotEmpty || field.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows;
  }

  static Future<PdfOperationResult> _mergePdfs(
    PdfOperationRequest request,
  ) async {
    final rawPaths = request.parameters['paths'];
    final paths = rawPaths is List
        ? rawPaths.whereType<String>().where((path) => path.isNotEmpty).toList()
        : <String>[];
    if (paths.length < 2) {
      return _failure('Select at least two PDF files to merge.');
    }

    final sources = <pm.DataSource>[];
    var totalBytes = 0;
    for (final path in paths) {
      final file = File(path);
      final size = await file.length();
      totalBytes += size;
      if (totalBytes > _maxInputBytes) {
        return _failure('The combined input files exceed the 100 MB processing limit.');
      }
      final bytes = await file.readAsBytes();
      if (!_hasPdfSignature(bytes)) {
        return _failure('One of the selected files is not a valid PDF.');
      }
      sources.add(pm.MemorySource(bytes));
    }

    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.merge(sources, output);
      final bytes = output.takeBytes();
      if (!_hasPdfSignature(bytes)) {
        return _failure('The PDF engine did not produce a valid PDF.');
      }
      return _success(
        bytes,
        'PDF files merged successfully.',
        'merged_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
        totalBytes,
      );
    } finally {
      await engine.dispose();
    }
  }

  static Future<PdfOperationResult> _compressPdf(
    Uint8List bytes,
    Map<String, dynamic> parameters,
  ) async {
    if (!_hasPdfSignature(bytes)) {
      return _failure('The selected file is not a valid PDF.');
    }
    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.compress(
        pm.MemorySource(bytes),
        output,
        images: parameters['mode'] == 'strong'
            ? pm.PdfImagePolicy.screen
            : pm.PdfImagePolicy.ebook,
      );
      final compressed = output.takeBytes();
      if (!_hasPdfSignature(compressed)) {
        return _failure('The PDF engine did not produce a valid PDF.');
      }
      return _success(
        compressed,
        compressed.length < bytes.length
            ? 'PDF compressed successfully.'
            : 'PDF optimized successfully. This file was already compact, so its size did not decrease.',
        'compressed_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
        bytes.length,
      );
    } finally {
      await engine.dispose();
    }
  }

  static Future<PdfOperationResult> _convertToPdfA(Uint8List bytes) async {
    if (!_hasPdfSignature(bytes)) {
      return _failure('The selected file is not a valid PDF.');
    }
    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.convertToPdfA(pm.MemorySource(bytes), output, level: 1);
      final converted = output.takeBytes();
      if (!_hasPdfSignature(converted)) {
        return _failure('The PDF engine did not produce a valid PDF/A file.');
      }
      return _success(
        converted,
        'PDF converted to PDF/A format.',
        'pdfa_${DateTime.now().millisecondsSinceEpoch}.pdf',
        bytes.length,
      );
    } finally {
      await engine.dispose();
    }
  }

  static Future<PdfOperationResult> _flattenPdfForms(Uint8List bytes) async {
    if (!_hasPdfSignature(bytes)) {
      return _failure('The selected file is not a valid PDF.');
    }
    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.flattenForms(pm.MemorySource(bytes), output);
      final flattened = output.takeBytes();
      if (!_hasPdfSignature(flattened)) {
        return _failure('The PDF engine did not produce a valid PDF.');
      }
      return _success(
        flattened,
        'PDF form fields flattened successfully.',
        'flattened_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
        bytes.length,
      );
    } finally {
      await engine.dispose();
    }
  }

  static Future<PdfOperationResult> _rotatePdf(
    Uint8List bytes,
    Map<String, dynamic> parameters,
  ) async {
    if (!_hasPdfSignature(bytes)) {
      return _failure('The selected file is not a valid PDF.');
    }
    final degrees = parameters['angle'] is int ? parameters['angle'] as int : 90;
    if (![90, 180, 270].contains(degrees)) {
      return _failure('Choose a rotation angle of 90, 180, or 270 degrees.');
    }
    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.rotateAllPages(
        pm.MemorySource(bytes),
        output,
        degrees: degrees,
      );
      final rotated = output.takeBytes();
      if (!_hasPdfSignature(rotated)) {
        return _failure('The PDF engine did not produce a valid PDF.');
      }
      return _success(
        rotated,
        'All PDF pages rotated by $degrees degrees.',
        'rotated_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
        bytes.length,
      );
    } finally {
      await engine.dispose();
    }
  }

  static Future<PdfOperationResult> _protectPdf(
    Uint8List bytes,
    Map<String, dynamic> parameters,
  ) async {
    if (!_hasPdfSignature(bytes)) {
      return _failure('The selected file is not a valid PDF.');
    }
    final password = (parameters['password'] as String? ?? '').trim();
    if (password.isEmpty) {
      return _failure('Enter a password to protect the PDF.');
    }
    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.encrypt(
        pm.MemorySource(bytes),
        output,
        encryption: pm.PdfEncryptionConfig(
          ownerPassword: password,
          userPassword: password,
          algorithm: pm.PdfEncryptionAlgorithm.aes256,
        ),
      );
      final protected = output.takeBytes();
      if (!_hasPdfSignature(protected)) {
        return _failure('The PDF engine did not produce a valid PDF.');
      }
      return _success(
        protected,
        'PDF protected with password encryption.',
        'protected_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
        bytes.length,
      );
    } finally {
      await engine.dispose();
    }
  }

  static Future<PdfOperationResult> _unlockPdf(
    Uint8List bytes,
    Map<String, dynamic> parameters,
  ) async {
    if (!_hasPdfSignature(bytes)) {
      return _failure('The selected file is not a valid PDF.');
    }
    final password = (parameters['password'] as String? ?? '').trim();
    if (password.isEmpty) {
      return _failure('Enter the current PDF password to unlock the file.');
    }
    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.decrypt(
        pm.MemorySource(bytes),
        output,
        password: password,
      );
      final unlocked = output.takeBytes();
      if (!_hasPdfSignature(unlocked)) {
        return _failure('The PDF engine did not produce a valid PDF.');
      }
      return _success(
        unlocked,
        'PDF password protection removed successfully.',
        'unlocked_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
        bytes.length,
      );
    } finally {
      await engine.dispose();
    }
  }

  static Future<PdfOperationResult> _watermarkPdf(
    Uint8List bytes,
    Map<String, dynamic> parameters,
  ) async {
    if (!_hasPdfSignature(bytes)) {
      return _failure('The selected file is not a valid PDF.');
    }
    final text = (parameters['text'] as String? ?? '').trim();
    if (text.isEmpty) {
      return _failure('Enter watermark text before processing the PDF.');
    }
    final engine = pm.Pdf();
    final output = pm.MemorySink();
    try {
      await engine.watermark(
        pm.MemorySource(bytes),
        output,
        text: text,
        style: pm.PdfWatermarkStyle(opacity: 0.2, fontSize: 60),
      );
      final watermarked = output.takeBytes();
      if (!_hasPdfSignature(watermarked)) {
        return _failure('The PDF engine did not produce a valid PDF.');
      }
      return _success(
        watermarked,
        'Watermark added successfully.',
        'watermarked_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf',
        bytes.length,
      );
    } finally {
      await engine.dispose();
    }
  }

  static bool _hasPdfSignature(Uint8List bytes) =>
      bytes.length >= 5 &&
      bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46 &&
      bytes[4] == 0x2D;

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

