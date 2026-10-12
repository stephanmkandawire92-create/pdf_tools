import 'dart:typed_data';

enum PdfOperationCategory {
  conversion,
  editing,
  organization,
  security,
  scanning,
}

enum PlatformCapabilityStatus {
  implemented,
  implementedWithLimitations,
  requiresLocalComponent,
  notImplemented,
}

class PlatformCapability {
  final bool android;
  final bool ios;
  final bool windows;
  final bool macos;
  final bool linux;
  final PlatformCapabilityStatus status;
  final String note;

  const PlatformCapability({
    this.android = true,
    this.ios = true,
    this.windows = true,
    this.macos = true,
    this.linux = true,
    this.status = PlatformCapabilityStatus.implemented,
    this.note = 'Fully supported offline',
  });
}

class PdfFeature {
  final String id;
  final String title;
  final String description;
  final String? subtitle;
  final String? badgeText;
  final PdfOperationCategory category;
  final List<String> inputFormats;
  final List<String> outputFormats;
  final PlatformCapability capability;
  final IconDataKey iconKey;

  const PdfFeature({
    required this.id,
    required this.title,
    required this.description,
    this.subtitle,
    this.badgeText,
    required this.category,
    required this.inputFormats,
    required this.outputFormats,
    required this.capability,
    required this.iconKey,
  });
}

enum IconDataKey {
  compress,
  convert,
  ocr,
  powerpoint,
  image,
  excel,
  word,
  pdfa,
  text,
  rtf,
  odt,
  odp,
  ods,
  hwp,
  html,
  epub,
  zip,
  csv,
  edit,
  annotate,
  form,
  read,
  scan,
  crop,
  redact,
  watermark,
  numberPages,
  deletePages,
  extractPages,
  rotate,
  merge,
  organize,
  split,
  sign,
  unlock,
  protect,
  flatten,
}

class PdfOperationRequest {
  final String featureId;
  final String inputPath;
  final Uint8List? inputBytes;
  final String? inputName;
  final Map<String, dynamic> parameters;

  const PdfOperationRequest({
    required this.featureId,
    required this.inputPath,
    this.inputBytes,
    this.inputName,
    this.parameters = const {},
  });
}

class PdfOperationResult {
  final bool success;
  final String message;
  final String? outputPath;
  final Uint8List? outputBytes;
  final String? outputName;
  final int? originalSize;
  final int? compressedSize;
  final Map<String, dynamic> metadata;

  const PdfOperationResult({
    required this.success,
    required this.message,
    this.outputPath,
    this.outputBytes,
    this.outputName,
    this.originalSize,
    this.compressedSize,
    this.metadata = const {},
  });
}
