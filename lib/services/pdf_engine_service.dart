import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart' show PdfColor;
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

  /// Supports quoted commas, escaped quotes, CRLF, and newlines in quoted cells.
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
