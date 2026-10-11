import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_tools/domain/models/feature_registry.dart';
import 'package:pdf_tools/domain/models/pdf_operation.dart';
import 'package:pdf_tools/services/pdf_engine_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('FeatureRegistry contains 43 catalog entries', () {
    expect(FeatureRegistry.features.length, 43);
  });

  test('Feature lookup works correctly for compress_pdf', () {
    final feature = FeatureRegistry.getFeature('compress_pdf');
    expect(feature, isNotNull);
    expect(feature?.title, 'Compress PDF');
    expect(feature?.category, PdfOperationCategory.conversion);
  });

  test('unimplemented compression fails rather than discarding input', () async {
    final input = Uint8List.fromList(utf8.encode('%PDF-1.4\noriginal document'));
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'compress_pdf',
        inputPath: '',
        inputBytes: input,
      ),
    );

    expect(result.success, isFalse);
    expect(result.outputBytes, isNull);
    expect(result.message, contains('not implemented'));
  });

  test('TXT to PDF creates a PDF output', () async {
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('Hello PDF')),
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(result.outputBytes, isNotNull);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
  });

  test('CSV to PDF creates a formatted table PDF', () async {
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'csv_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('name,amount\nAlice,10')),
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(result.outputBytes, isNotNull);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
    expect(result.message, 'CSV converted to a PDF table.');
  });

  test('CSV with quoted commas and escaped quotes converts successfully', () async {
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'csv_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(
          utf8.encode('name,description\nAlice,"Hello, ""world"""'),
        ),
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
    expect(result.message, 'CSV converted to a PDF table.');
  });

  test('malformed quoted CSV is rejected', () async {
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'csv_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('name,description\nAlice,"unfinished')),
      ),
    );

    expect(result.success, isFalse);
    expect(result.outputBytes, isNull);
  });


  test('PDF compression returns a valid PDF', () async {
    final source = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('A sample document to optimize.')),
      ),
    );
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'compress_pdf',
        inputPath: '',
        inputBytes: source.outputBytes,
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
  });

  test('text watermark returns a valid PDF', () async {
    final source = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('A sample document to watermark.')),
      ),
    );
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'watermark_pdf',
        inputPath: '',
        inputBytes: source.outputBytes,
        parameters: {'text': 'CONFIDENTIAL'},
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
  });

  test('merge combines two PDF files into a valid PDF', () async {
    final source = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('A sample page.')),
      ),
    );
    final tempDir = await Directory.systemTemp.createTemp('pdf-tools-merge-test');
    try {
      final first = File('${tempDir.path}/first.pdf');
      final second = File('${tempDir.path}/second.pdf');
      await first.writeAsBytes(source.outputBytes!);
      await second.writeAsBytes(source.outputBytes!);

      final result = await PdfEngineService.executeOperation(
        PdfOperationRequest(
          featureId: 'merge_pdf',
          inputPath: first.path,
          parameters: {'paths': [first.path, second.path]},
        ),
      );

      expect(result.success, isTrue, reason: result.message);
      expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
    } finally {
      await tempDir.delete(recursive: true);
    }
  });


  test('PDF rotation returns a valid PDF', () async {
    final source = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('Rotate this page.')),
      ),
    );
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'rotate_pdf',
        inputPath: '',
        inputBytes: source.outputBytes,
        parameters: {'angle': 90},
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
  });

  test('PDF protection and unlocking work as a round trip', () async {
    final source = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('Protect this page.')),
      ),
    );
    final protected = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'protect_pdf',
        inputPath: '',
        inputBytes: source.outputBytes,
        parameters: {'password': 'test-password'},
      ),
    );
    expect(protected.success, isTrue, reason: protected.message);

    final unlocked = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'unlock_pdf',
        inputPath: '',
        inputBytes: protected.outputBytes,
        parameters: {'password': 'test-password'},
      ),
    );
    expect(unlocked.success, isTrue, reason: unlocked.message);
    expect(utf8.decode(unlocked.outputBytes!.take(5).toList()), '%PDF-');
  });


  test('PDF/A conversion returns a valid PDF', () async {
    final source = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('PDF/A conversion test.')),
      ),
    );
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'pdf_to_pdfa',
        inputPath: '',
        inputBytes: source.outputBytes,
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
  });

  test('flatten forms returns a valid PDF', () async {
    final source = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('Flattening test.')),
      ),
    );
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'flatten_pdf',
        inputPath: '',
        inputBytes: source.outputBytes,
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
  });

  test('empty input is rejected', () async {
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'txt_to_pdf',
        inputPath: '',
        inputBytes: Uint8List(0),
      ),
    );

    expect(result.success, isFalse);
    expect(result.outputBytes, isNull);
  });

  test('invalid JPEG input is rejected', () async {
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'jpg_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('not a jpeg')),
      ),
    );

    expect(result.success, isFalse);
    expect(result.outputBytes, isNull);
  });
}
