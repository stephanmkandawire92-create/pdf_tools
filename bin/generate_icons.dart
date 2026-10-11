import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  final outDir = Directory('assets/icons');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  final filenames = [
    'compress_pdf.png',
    'pdf_converter.png',
    'pdf_ocr.png',
    'pdf_to_pdf_a.png',
    'pdf_to_image.png',
    'pdf_to_jpg.png',
    'pdf_to_png.png',
    'image_to_pdf.png',
    'jpg_to_pdf.png',
    'pdf_to_office.png',
    'pdf_to_word.png',
    'pdf_to_excel.png',
    'pdf_to_ppt.png',
    'office_to_pdf.png',
    'word_to_pdf.png',
    'excel_to_pdf.png',
    'ppt_to_pdf.png',
    'openoffice_to_pdf.png',
    'odt_to_pdf.png',
    'ods_to_pdf.png',
    'odp_to_pdf.png',
    'convert_to_pdf.png',
    'txt_to_pdf.png',
    'rtf_to_pdf.png',
    'hwp_to_pdf.png',
    'html_to_pdf.png',
    'epub_to_pdf.png',
    'zip_to_pdf.png',
    'csv_to_pdf.png',
    'iwork_to_pdf.png',
    'pages_to_pdf.png',
    'merge_pdf.png',
    'split_pdf.png',
    'rotate_pdf.png',
    'delete_pdf_pages.png',
    'extract_pdf_pages.png',
    'organize_pdf.png',
    'edit_pdf.png',
    'pdf_annotator.png',
    'pdf_reader.png',
    'number_pages.png',
    'crop_pdf.png',
    'redact_pdf.png',
    'watermark_pdf.png',
    'pdf_form_filler.png',
    'share_pdf.png',
    'sign_pdf.png',
    'request_signatures_sign_com.png',
    'unlock_pdf.png',
    'protect_pdf.png',
    'flatten_pdf.png',
  ];

  for (final filename in filenames) {
    final image = img.Image(width: 128, height: 128);
    img.fill(image, color: img.ColorRgb8(33, 150, 243)); // Blue base
    img.fillRect(image, x1: 16, y1: 16, x2: 112, y2: 112, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(image, x1: 16, y1: 16, x2: 112, y2: 44, color: img.ColorRgb8(229, 57, 53)); // Red header band

    final pngBytes = img.encodePng(image);
    final file = File('assets/icons/$filename');
    file.writeAsBytesSync(pngBytes);
    print('Generated assets/icons/$filename');
  }
}
