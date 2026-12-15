import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class AppPaths {
  AppPaths._();

  
  static Directory? _dataDir;

  
  static Future<Directory> dataDirectory() async {
    final cached = _dataDir;
    if (cached != null) return cached;

    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _dataDir = dir;
    return dir;
  }

  static Future<String> configPath() async {
    final dir = await dataDirectory();
    return '${dir.path}${Platform.pathSeparator}ym_live_stream_config.json';
  }

  
  
  
  
  
  
  
  static const String _kHiveDirKey = 'hive_dir';

  
  static Future<String?> customHiveDirectory() async {
    try {
      final path = await configPath();
      final file = File(path);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      if (content.trim().isEmpty) return null;
      final decoded = jsonDecode(content);
      if (decoded is! Map) return null;
      final dir = decoded[_kHiveDirKey];
      if (dir is String && dir.trim().isNotEmpty) return dir.trim();
      return null;
    } catch (_) {
      return null;
    }
  }

  
  static Future<void> setCustomHiveDirectory(String? dir) async {
    final path = await configPath();
    final file = File(path);
    Map<String, dynamic> config = <String, dynamic>{};
    if (await file.exists()) {
      try {
        final content = await file.readAsString();
        if (content.trim().isNotEmpty) {
          final decoded = jsonDecode(content);
          if (decoded is Map) config = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    if (dir == null || dir.trim().isEmpty) {
      config.remove(_kHiveDirKey);
    } else {
      config[_kHiveDirKey] = dir.trim();
    }
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(config));
  }

  
  
  static Future<Directory> hiveDirectory() async {
    final custom = await customHiveDirectory();
    Directory dir;
    if (custom != null) {
      dir = Directory(custom);
    } else {
      dir = await dataDirectory();
    }
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
