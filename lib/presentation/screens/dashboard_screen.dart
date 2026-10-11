import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;

class RecentFileItem {
  final String path;
  final String name;
  final DateTime timestamp;
  final int size;

  RecentFileItem({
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
  static const String _recentFilesKey = 'recent_files_list';
  static const String _favoritesKey = 'favorite_tools_list';

  static Future<String?> pickFile({List<String>? allowedExtensions}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: allowedExtensions != null && allowedExtensions.isNotEmpty ? FileType.custom : FileType.any,
        allowedExtensions: allowedExtensions,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          final filePath = file.path!;
          await addRecentFile(filePath);
          return filePath;
        } else if (file.bytes != null) {
          final tempDir = await getTemporaryDirectory();
          final fileName = file.name;
          final filePath = p.join(tempDir.path, fileName);
          final output = File(filePath);
          await output.writeAsBytes(file.bytes!);
          await addRecentFile(filePath);
          return filePath;
        }
      }
    } catch (_) {
      // Safe fallback when the native picker is unavailable.
    }
    return null;
  }

  static Future<List<String>> pickFiles({List<String>? allowedExtensions}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: allowedExtensions != null && allowedExtensions.isNotEmpty ? FileType.custom : FileType.any,
        allowedExtensions: allowedExtensions,
        allowMultiple: true,
        withData: false,
      );

      if (result == null) return const [];

      final paths = <String>[];
      for (final file in result.files) {
        final pth = file.path;
        if (pth != null && pth.isNotEmpty) {
          paths.add(pth);
          await addRecentFile(pth);
          continue;
        }

        if (file.bytes != null) {
          final tempDir = await getTemporaryDirectory();
          final filePath = p.join(tempDir.path, file.name);
          final output = File(filePath);
          await output.writeAsBytes(file.bytes!);
          await addRecentFile(filePath);
          paths.add(filePath);
        }
      }
      return paths;
    } catch (_) {
      return const [];
    }
  }

  static Future<String> createSampleTestPdf() async {
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, 'SampleDocument_${DateTime.now().millisecondsSinceEpoch}.pdf');
    final file = File(path);
    await file.writeAsBytes([
      0x25, 0x50, 0x44, 0x46, 0x2d, 0x31, 0x2e, 0x34, 0x0a,
      0x31, 0x20, 0x30, 0x20, 0x6f, 0x62, 0x6a, 0x0a,
      0x3c, 0x3c, 0x2f, 0x54, 0x79, 0x70, 0x65, 0x2f, 0x43, 0x61, 0x74, 0x61, 0x6c, 0x6f, 0x67, 0x2f, 0x50, 0x61, 0x67, 0x65, 0x73, 0x20, 0x32, 0x20, 0x30, 0x20, 0x52, 0x3e, 0x3e, 0x0a,
      0x65, 0x6e, 0x64, 0x6f, 0x62, 0x6a, 0x0a,
      0x78, 0x72, 0x65, 0x66, 0x0a, 0x30, 0x20, 0x33, 0x0a,
      0x74, 0x72, 0x61, 0x69, 0x6c, 0x65, 0x72, 0x0a,
      0x3c, 0x3c, 0x2f, 0x52, 0x6f, 0x6f, 0x74, 0x20, 0x31, 0x20, 0x30, 0x20, 0x52, 0x3e, 0x3e, 0x0a,
      0x73, 0x74, 0x61, 0x6e, 0x75, 0x81, 0x0a, 0x25, 0x45, 0x4f, 0x46
    ]);
    await addRecentFile(path);
    return path;
  }

  static Future<File?> saveOutputBytes(Uint8List bytes, String defaultName) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final sanitized = defaultName.replaceAll(RegExp(r'[^\w\.\-]'), '_');
      final targetPath = p.join(dir.path, 'PdfStudio_${DateTime.now().millisecondsSinceEpoch}_$sanitized');
      final file = File(targetPath);
      await file.writeAsBytes(bytes);
      await addRecentFile(targetPath);
      return file;
    } catch (_) {
      return null;
    }
  }

  static Future<List<RecentFileItem>> getRecentFiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_recentFilesKey) ?? [];
      return list.map((item) {
        try {
          if (item.trimLeft().startsWith('{')) {
            return RecentFileItem.fromJson(
              Map<String, dynamic>.from(jsonDecode(item) as Map),
            );
          }
          final parts = item.split('|');
          if (parts.length >= 4) {
            return RecentFileItem(
              path: parts[0],
              name: parts[1],
              timestamp: DateTime.tryParse(parts[2]) ?? DateTime.now(),
              size: int.tryParse(parts[3]) ?? 0,
            );
          }
        } catch (_) {
          // Ignore a corrupted recent-file entry without losing the other entries.
        }
        return null;
      }).whereType<RecentFileItem>().toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> addRecentFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return;
      final name = p.basename(filePath);
      final size = await file.length();
      final timestamp = DateTime.now();

      final recents = await getRecentFiles();
      recents.removeWhere((r) => r.path == filePath);
      recents.insert(0, RecentFileItem(path: filePath, name: name, timestamp: timestamp, size: size));

      if (recents.length > 20) {
        recents.removeRange(20, recents.length);
      }

      final prefs = await SharedPreferences.getInstance();
      final serialized = recents.map((r) => jsonEncode(r.toJson())).toList();
      await prefs.setStringList(_recentFilesKey, serialized);
    } catch (_) {}
  }

  static Future<List<String>> getFavoriteTools() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_favoritesKey) ?? ['compress_pdf', 'merge_pdf', 'split_pdf', 'pdf_reader'];
    } catch (_) {
      return ['compress_pdf', 'merge_pdf', 'split_pdf', 'pdf_reader'];
    }
  }

  static Future<void> toggleFavoriteTool(String featureId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favs = await getFavoriteTools();
      if (favs.contains(featureId)) {
        favs.remove(featureId);
      } else {
        favs.add(featureId);
      }
      await prefs.setStringList(_favoritesKey, favs);
    } catch (_) {}
  }

  static Future<void> clearTempFiles() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (var entity in tempDir.list()) {
          if (entity is File && p.basename(entity.path).startsWith('PdfStudio')) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
  }
}

