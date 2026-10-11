import 'dart:convert';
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

  test('CSV to PDF creates a PDF and reports its formatting limitation', () async {
    final result = await PdfEngineService.executeOperation(
      PdfOperationRequest(
        featureId: 'csv_to_pdf',
        inputPath: '',
        inputBytes: Uint8List.fromList(utf8.encode('name,amount\\nAlice,10')),
      ),
    );

    expect(result.success, isTrue, reason: result.message);
    expect(result.outputBytes, isNotNull);
    expect(utf8.decode(result.outputBytes!.take(5).toList()), '%PDF-');
    expect(result.message, contains('Table formatting is not currently supported'));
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
