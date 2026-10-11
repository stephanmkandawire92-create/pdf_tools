import 'package:flutter/material.dart';

class AppToolIcon extends StatelessWidget {
  final String? featureId;
  final String? badgeText;
  final IconData defaultIcon;
  final double size;

  const AppToolIcon({
    super.key,
    this.featureId,
    this.badgeText,
    required this.defaultIcon,
    this.size = 40,
  });

  List<Color> _getGradientColors() {
    if (featureId == null) return [const Color(0xFFEF4444), const Color(0xFFDC2626)]; // Red
    final fid = featureId!.toLowerCase();

    if (fid.contains('word') || fid.contains('txt') || fid.contains('rtf')) {
      return [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)]; // Blue gradient
    }
    if (fid.contains('excel') || fid.contains('csv') || fid.contains('merge') || fid.contains('split') || fid.contains('organize') || fid.contains('rotate') || fid.contains('delete') || fid.contains('extract')) {
      return [const Color(0xFF10B981), const Color(0xFF059669)]; // Green gradient
    }
    if (fid.contains('powerpoint') || fid.contains('ppt')) {
      return [const Color(0xFFF97316), const Color(0xFFEA580C)]; // Orange gradient
    }
    if (fid.contains('ocr') || fid.contains('scan') || fid.contains('image') || fid.contains('jpg') || fid.contains('png')) {
      return [const Color(0xFF8B5CF6), const Color(0xFF7C3AED) ]; // Purple gradient
    }
    if (fid.contains('compress') || fid.contains('zip')) {
      return [const Color(0xFF14B8A6), const Color(0xFF0D9488)]; // Teal gradient
    }
    if (fid.contains('protect') || fid.contains('unlock') || fid.contains('lock')) {
      return [const Color(0xFFF59E0B), const Color(0xFFD97706)]; // Amber gradient
    }
    if (fid.contains('sign')) {
      return [const Color(0xFFEC4899), const Color(0xFFDB2777)]; // Pink gradient
    }

    return [const Color(0xFFEF4444), const Color(0xFFDC2626)]; // Default Red gradient
  }

  IconData _getVectorIcon() {
    if (featureId == null) return defaultIcon;
    final fid = featureId!.toLowerCase();

    if (fid.contains('word')) return Icons.description;
    if (fid.contains('excel') || fid.contains('csv')) return Icons.table_chart;
    if (fid.contains('powerpoint') || fid.contains('ppt')) return Icons.slideshow;
    if (fid.contains('jpg') || fid.contains('png') || fid.contains('image')) return Icons.image;
    if (fid.contains('compress')) return Icons.compress;
    if (fid.contains('merge')) return Icons.call_merge;
    if (fid.contains('split')) return Icons.call_split;
    if (fid.contains('rotate')) return Icons.rotate_right;
    if (fid.contains('delete')) return Icons.delete_sweep;
    if (fid.contains('extract')) return Icons.file_open;
    if (fid.contains('organize')) return Icons.grid_view;
    if (fid.contains('ocr') || fid.contains('scan')) return Icons.document_scanner;
    if (fid.contains('unlock')) return Icons.lock_open;
    if (fid.contains('protect') || fid.contains('lock')) return Icons.lock;
    if (fid.contains('sign') || fid.contains('signature')) return Icons.draw;
    if (fid.contains('txt') || fid.contains('rtf')) return Icons.text_snippet;
    if (fid.contains('html')) return Icons.code;
    if (fid.contains('zip')) return Icons.folder_zip;
    if (fid.contains('edit')) return Icons.edit_note;
    if (fid.contains('annotat')) return Icons.rate_review;
    if (fid.contains('form')) return Icons.input;
    if (fid.contains('reader')) return Icons.chrome_reader_mode;
    if (fid.contains('crop')) return Icons.crop;
    if (fid.contains('redact')) return Icons.cleaning_services;
    if (fid.contains('watermark')) return Icons.branding_watermark;
    if (fid.contains('number')) return Icons.format_list_numbered;

    return defaultIcon;
  }

  @override
  Widget build(BuildContext context) {
    final gradientColors = _getGradientColors();
    final vectorIcon = _getVectorIcon();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          vectorIcon,
          color: Colors.white,
          size: size * 0.52,
        ),
      ),
    );
  }
}
