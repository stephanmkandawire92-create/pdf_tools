
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RecentFileItem {
  final String path;
  final String name;
  final DateTime timestamp;
  final int size;

  const RecentFileItem({
    required this.path,
    required this.name,
    required this.timestamp,
    required this.size,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'name': name,
        'timestamp': timestamp.toIso8601String(),
        'size': size,
      };

  factory RecentFileItem.fromJson(Map<String, dynamic> json) => RecentFileItem(
        path: json['path'] as String,
        name: json['name'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        size: json['size'] as int,
      );
}

class FileManagerService {
  static const String recentFilesKey = 'recent_files_list';
  static const String favoritesKey = 'favorite_tools_list';

  static Future<String?> pickFile({List<String>? allowedExtensions}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: allowedExtensions != null && allowedExtensions.isNotEmpty
            ? FileType.custom
            : FileType.any,
        allowedExtensions: allowedExtensions,
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return null;
      }

      final file = result.files.first;
      if (file.path != null && file.path!.isNotEmpty) {
        await addRecentFile(file.path!);
        return file.path!;
      }

      if (file.bytes != null) {
        final tempDir = await getTemporaryDirectory();
        final targetPath = p.join(tempDir.path, file.name);
        final output = File(targetPath);
        await output.writeAsBytes(file.bytes!);
        await addRecentFile(targetPath);
        return targetPath;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static Future<List<String>> pickFiles({List<String>? allowedExtensions}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: allowedExtensions != null && allowedExtensions.isNotEmpty
            ? FileType.custom
            : FileType.any,
        allowedExtensions: allowedExtensions,
        allowMultiple: true,
      );

      if (result == null) return const [];

      final paths = <String>[];
      for (final file in result.files) {
        final path = file.path;
        if (path != null && path.isNotEmpty) {
          paths.add(path);
          await addRecentFile(path);
          continue;
        }

        if (file.bytes != null) {
          final tempDir = await getTemporaryDirectory();
          final targetPath = p.join(tempDir.path, file.name);
          await File(targetPath).writeAsBytes(file.bytes!);
          await addRecentFile(targetPath);
          paths.add(targetPath);
        }
      }
      return paths;
    } catch (_) {
      return const [];
    }
  }

  static Future<List<RecentFileItem>> getRecentFiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(recentFilesKey) ?? const [];
      return raw.map((item) {
        try {
          final decoded = jsonDecode(item);
          if (decoded is Map<String, dynamic>) {
            return RecentFileItem.fromJson(decoded);
          }
        } catch (_) {}
        return null;
      }).whereType<RecentFileItem>().toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> addRecentFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return;

      final recent = await getRecentFiles();
      final nextItem = RecentFileItem(
        path: filePath,
        name: p.basename(filePath),
        timestamp: DateTime.now(),
        size: await file.length(),
      );

      final items = recent.where((item) => item.path != filePath).toList();
      items.insert(0, nextItem);
      final serialized = items
          .take(20)
          .map((item) => jsonEncode(item.toJson()))
          .toList();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(recentFilesKey, serialized);
    } catch (_) {}
  }

  static Future<List<String>> getFavoriteTools() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(favoritesKey) ?? const ['compress_pdf'];
    } catch (_) {
      return const ['compress_pdf'];
    }
  }

  static Future<void> toggleFavoriteTool(String featureId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favorites = await getFavoriteTools();
      if (favorites.contains(featureId)) {
        favorites.remove(featureId);
      } else {
        favorites.add(featureId);
      }
      await prefs.setStringList(favoritesKey, favorites);
    } catch (_) {}
  }

  static Future<String> createSampleTestPdf() async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'sample_${DateTime.now().millisecondsSinceEpoch}.pdf'));
    await file.writeAsBytes([0x25, 0x50, 0x44, 0x46]);
    await addRecentFile(file.path);
    return file.path;
  }

  static Future<File?> saveOutputBytes(Uint8List bytes, String defaultName) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final sanitized = defaultName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final output = File(p.join(dir.path, 'PdfStudio_${DateTime.now().millisecondsSinceEpoch}_$sanitized'));
      await output.writeAsBytes(bytes);
      await addRecentFile(output.path);
      return output;
    } catch (_) {
      return null;
    }
  }
}
