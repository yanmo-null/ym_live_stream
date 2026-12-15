import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:ym_live_stream/core/app_paths.dart';
import 'package:ym_live_stream/core/network/http.dart';
import 'package:ym_live_stream/features/app_config_manager.dart';















class AppInfo {
  AppInfo._();

  static const String appName = 'YM Live Stream';

  
  
  
  
  static const String version = '0.3.0-beta';

  static const String author = 'YanMo';
  static const String copyrightYear = '2026';

  
  static const String githubOwner = 'yanmo-null';
  static const String githubRepo = 'ym_live_stream';

  static const String homepageUrl = 'https://github.com/yanmo-null/ym_live_stream';
  static const String homepageText = 'github.com/yanmo-null/ym_live_stream';
  static const String githubUrl = 'https://github.com/yanmo-null/ym_live_stream';
  static const String githubText = 'github.com/yanmo-null/ym_live_stream';
  static const String telegramUrl = 'https://t.me/+OWI9FPLB2CcwMzI1';
  static const String telegramText = 't.me/+OWI9FPLB2CcwMzI1';

  
  
  
  
  
  static String get releasesApiUrl => 'https://api.github.com/repos/$githubOwner/$githubRepo/releases';

  
  static String get releasesPageUrl => '$githubUrl/releases';
}


class AppRelease {
  
  final String version;

  
  final String title;

  
  final String notes;

  
  final String pageUrl;

  
  final DateTime? publishedAt;

  const AppRelease({required this.version, required this.title, required this.notes, required this.pageUrl, this.publishedAt});

  String get displayTitle => title.trim().isNotEmpty ? title.trim() : version;
}


class UpdateCheckResult {
  
  final bool hasUpdate;

  
  final String currentVersion;

  
  final AppRelease? latest;

  
  final Object? error;

  
  
  
  final bool isSkipped;

  const UpdateCheckResult({required this.hasUpdate, required this.currentVersion, this.latest, this.error, this.isSkipped = false});

  bool get failed => error != null;

  factory UpdateCheckResult.available(String current, AppRelease latest, {bool isSkipped = false}) =>
      UpdateCheckResult(hasUpdate: true, currentVersion: current, latest: latest, isSkipped: isSkipped);

  factory UpdateCheckResult.upToDate(String current, AppRelease latest) => UpdateCheckResult(hasUpdate: false, currentVersion: current, latest: latest);

  factory UpdateCheckResult.failure(String current, Object error) => UpdateCheckResult(hasUpdate: false, currentVersion: current, error: error);
}






class UpdateService {
  UpdateService._();

  
  static const String _kSkippedVersionKey = 'skipped_update_version';

  static Future<UpdateCheckResult> checkForUpdate() async {
    final current = AppInfo.version;

    try {
      
      
      final body = await http_get_url_content(
        AppInfo.releasesApiUrl,
        headers: <String, String>{'Accept': 'application/vnd.github+json', 'User-Agent': kDesktopUserAgent, 'X-GitHub-Api-Version': '2022-11-28'},
      );

      final decoded = jsonDecode(body);
      if (decoded is! List || decoded.isEmpty) {
        throw const FormatException('GitHub 未返回任何 Release');
      }

      
      Map<dynamic, dynamic>? entry;
      for (final item in decoded) {
        if (item is Map && item['draft'] != true) {
          entry = item;
          break;
        }
      }
      if (entry == null) {
        throw const FormatException('GitHub 上没有可用的 Release');
      }

      final rawTag = (entry['tag_name'] ?? '').toString().trim();
      if (rawTag.isEmpty) {
        throw const FormatException('GitHub 未返回 tag_name');
      }

      final release = AppRelease(
        version: _normalizeVersion(rawTag),
        title: (entry['name'] ?? '').toString(),
        notes: (entry['body'] ?? '').toString(),
        pageUrl: _nonEmpty(entry['html_url']) ?? AppInfo.releasesPageUrl,
        publishedAt: DateTime.tryParse((entry['published_at'] ?? '').toString()),
      );

      if (!_isNewer(release.version, current)) {
        return UpdateCheckResult.upToDate(current, release);
      }

      
      final skipped = await readSkippedVersion();
      final skippedNow = skipped != null && _isAtMost(release.version, skipped);
      return UpdateCheckResult.available(current, release, isSkipped: skippedNow);
    } catch (e) {
      debugPrint('[UpdateService] 检查更新失败: $e');
      return UpdateCheckResult.failure(current, e);
    }
  }

  

  
  static Future<String?> readSkippedVersion() async {
    try {
      final cfg = AppConfigManager(await AppPaths.configPath());
      final data = await cfg.read();
      final v = data[_kSkippedVersionKey];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      return null;
    } catch (e) {
      debugPrint('[UpdateService] 读取忽略版本失败: $e');
      return null;
    }
  }

  
  static Future<void> skipVersion(String version) async {
    final v = version.trim();
    if (v.isEmpty) return;
    try {
      final cfg = AppConfigManager(await AppPaths.configPath());
      final data = await cfg.read();
      data[_kSkippedVersionKey] = v;
      await cfg.write(data);
    } catch (e) {
      debugPrint('[UpdateService] 保存忽略版本失败: $e');
    }
  }

  
  static Future<void> clearSkippedVersion() async {
    try {
      final cfg = AppConfigManager(await AppPaths.configPath());
      final data = await cfg.read();
      if (data.remove(_kSkippedVersionKey) != null) {
        await cfg.write(data);
      }
    } catch (e) {
      debugPrint('[UpdateService] 清除忽略版本失败: $e');
    }
  }

  

  static String? _nonEmpty(Object? value) {
    final s = value?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  
  static String _normalizeVersion(String tag) {
    var v = tag.trim();
    if (v.isNotEmpty && (v[0] == 'v' || v[0] == 'V')) {
      v = v.substring(1);
    }
    return v.trim();
  }

  static bool _isNewer(String latest, String current) {
    final l = _ParsedVersion.tryParse(latest);
    final c = _ParsedVersion.tryParse(current);
    if (l == null || c == null) return latest.trim() != current.trim();
    return l.compareTo(c) > 0;
  }

  static bool _isAtMost(String a, String b) {
    final pa = _ParsedVersion.tryParse(a);
    final pb = _ParsedVersion.tryParse(b);
    if (pa == null || pb == null) return a.trim() == b.trim();
    return pa.compareTo(pb) <= 0;
  }
}






class _ParsedVersion implements Comparable<_ParsedVersion> {
  final List<int> core;
  final List<String> pre;

  const _ParsedVersion(this.core, this.pre);

  static _ParsedVersion? tryParse(String input) {
    var s = input.trim();
    if (s.isEmpty) return null;

    
    final plus = s.indexOf('+');
    if (plus >= 0) s = s.substring(0, plus);

    
    var pre = <String>[];
    final dash = s.indexOf('-');
    if (dash >= 0) {
      final prePart = s.substring(dash + 1).trim();
      if (prePart.isNotEmpty) {
        pre = prePart.split('.').where((e) => e.isNotEmpty).toList(growable: false);
      }
      s = s.substring(0, dash);
    }

    final segments = s.split('.');
    final core = <int>[];
    for (final seg in segments) {
      final n = int.tryParse(seg.trim());
      if (n == null) return null;
      core.add(n);
    }
    if (core.isEmpty) return null;
    return _ParsedVersion(core, pre);
  }

  @override
  int compareTo(_ParsedVersion other) {
    
    final len = core.length > other.core.length ? core.length : other.core.length;
    for (var i = 0; i < len; i++) {
      final a = i < core.length ? core[i] : 0;
      final b = i < other.core.length ? other.core[i] : 0;
      if (a != b) return a.compareTo(b);
    }

    
    if (pre.isEmpty && other.pre.isEmpty) return 0;
    if (pre.isEmpty) return 1;
    if (other.pre.isEmpty) return -1;

    
    final n = pre.length > other.pre.length ? pre.length : other.pre.length;
    for (var i = 0; i < n; i++) {
      if (i >= pre.length) return -1; 
      if (i >= other.pre.length) return 1;
      final a = pre[i];
      final b = other.pre[i];
      final an = int.tryParse(a);
      final bn = int.tryParse(b);
      if (an != null && bn != null) {
        if (an != bn) return an.compareTo(bn);
      } else if (an != null) {
        return -1; 
      } else if (bn != null) {
        return 1;
      } else {
        final cmp = a.compareTo(b);
        if (cmp != 0) return cmp;
      }
    }
    return 0;
  }
}
