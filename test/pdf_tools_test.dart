import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf_tools/domain/models/feature_registry.dart';
import 'package:pdf_tools/domain/models/pdf_operation.dart';
import 'package:pdf_tools/services/pdf_engine_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('FeatureRegistry contains exactly 43 tools', () {
    expect(FeatureRegistry.features.length, 43);
  });

  test('Feature lookup works correctly for compress_pdf', () {
    final feature = FeatureRegistry.getFeature('compress_pdf');
    expect(feature, isNotNull);
    expect(feature?.title, 'Compress PDF');
    expect(feature?.category, PdfOperationCategory.conversion);
  });

  test('PdfEngineService executes compress operation successfully', () async {
    SharedPreferences.setMockInitialValues({});
    final request = PdfOperationRequest(
      featureId: 'compress_pdf',
      inputPath: 'dummy.pdf',
      inputBytes: Uint8List.fromList([1, 2, 3, 4, 5]),
    );

    final result = await PdfEngineService.executeOperation(request);
    expect(result.success, true);
    expect(result.outputBytes, isNotNull);
  });
}
