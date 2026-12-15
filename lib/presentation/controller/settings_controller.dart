import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'package:ym_live_stream/contract/auth_source.dart';
import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/core/app_paths.dart';
import 'package:ym_live_stream/features/favorite_store.dart';





















class SettingsController extends ChangeNotifier {
  

  
  int _section = 0;
  int get section => _section;

  set section(int value) {
    if (value == _section) return;
    _section = value;
    notifyListeners();
  }

  

  
  bool _isExporting = false;
  bool get isExporting => _isExporting;

  bool _isImporting = false;
  bool get isImporting => _isImporting;

  
  bool get isFileBusy => _isExporting || _isImporting;

  

  
  bool _isLoggingIn = false;
  bool get isLoggingIn => _isLoggingIn;

  set isLoggingIn(bool value) {
    if (value == _isLoggingIn) return;
    _isLoggingIn = value;
    notifyListeners();
  }

  
  String _loginLabel = '';
  String get loginLabel => _loginLabel;

  bool get isLoggedIn => _loginLabel.isNotEmpty;

  

  
  
  
  
  
  void init() {
    unawaited(loadBilibiliLoginStateOnStartup());
  }

  
  
  
  
  
  
  Future<void> refreshBilibiliLoginState() async {
    final auth = AuthSourceRegistry.find(LIVE_SITE_E.LIVE_SITE_BILIBILI);

    
    if (auth == null) {
      _setLoginLabel('');
      return;
    }

    try {
      final account = await auth.currentAccount();
      if (account == null) {
        _setLoginLabel('');
        return;
      }

      final uid = account.userId ?? '';
      final nickname = account.nickname ?? '';
      
      if (nickname.isNotEmpty) {
        _setLoginLabel('已登录 ($nickname)');
      } else if (uid.isNotEmpty) {
        _setLoginLabel('已登录 (UID $uid)');
      } else {
        _setLoginLabel('已登录');
      }
    } catch (_) {
      _setLoginLabel('');
    }
  }

  void _setLoginLabel(String value) {
    if (value == _loginLabel) return;
    _loginLabel = value;
    notifyListeners();
  }

  
  
  
  
  
  Future<void> loadBilibiliLoginStateOnStartup() async {
    await refreshBilibiliLoginState();
  }

  

  
  
  
  Future<({bool ok, String message})> importFollows() async {
    if (_isImporting) return (ok: false, message: '正在导入中');
    _isImporting = true;
    notifyListeners();
    try {
      
      
      final picked = await FilePicker.pickFile(
        dialogTitle: '选择关注列表文件',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      
      if (picked == null) {
        return (ok: false, message: '');
      }

      
      
      final text = await _readPickedFile(picked);
      if (text == null) {
        return (ok: false, message: '无法读取文件内容');
      }

      final result = await FavoriteStore.instance.importFromJson(text);

      final parts = <String>[];
      if (result.added > 0) parts.add('新增 ${result.added}');
      if (result.updated > 0) parts.add('更新 ${result.updated}');
      if (result.skipped > 0) parts.add('跳过 ${result.skipped}');
      return (ok: true, message: parts.isEmpty ? '没有可导入的数据' : '导入完成：${parts.join('，')}');
    } on FormatException catch (e) {
      return (ok: false, message: '文件格式不正确：${e.message}');
    } catch (e) {
      return (ok: false, message: '导入失败：$e');
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  
  
  
  
  
  
  Future<String?> _readPickedFile(PlatformFile file) async {
    final path = file.path;
    if (path != null && path.isNotEmpty) {
      final f = File(path);
      if (await f.exists()) {
        return f.readAsString();
      }
    }

    
    try {
      final bytes = await file.readAsBytes();
      return utf8.decode(bytes);
    } catch (_) {
      return null;
    }
  }

  

  
  Future<({bool ok, String message})> exportFollows() async {
    if (_isExporting) return (ok: false, message: '正在导出中');
    _isExporting = true;
    notifyListeners();
    try {
      final rooms = FavoriteStore.instance.all();
      if (rooms.isEmpty) {
        return (ok: false, message: '还没有关注任何直播间');
      }

      final json = FavoriteStore.instance.exportToJson();

      
      
      final saved = await FilePicker.saveFile(
        dialogTitle: '导出关注列表',
        fileName: 'ym_live_stream_follows.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(json),
      );
      if (saved == null) {
        return (ok: false, message: ''); 
      }

      
      final path = saved.scheme == 'file' ? saved.toFilePath() : saved.toString();

      return (ok: true, message: '已导出 ${rooms.length} 条关注到 $path');
    } catch (e) {
      return (ok: false, message: '导出失败：$e');
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  

  
  String? _hiveDirPath;
  String? get hiveDirPath => _hiveDirPath;

  
  Future<void> loadHiveDir() async {
    try {
      final dir = await AppPaths.hiveDirectory();
      _hiveDirPath = dir.path;
    } catch (_) {
      _hiveDirPath = null;
    }
    notifyListeners();
  }

  
  
  
  Future<String> pickAndSaveHiveDir() async {
    try {
      final picked = await FilePicker.getDirectoryPath(dialogTitle: '选择 Hive 数据库存储目录');
      if (picked == null || picked.trim().isEmpty) {
        return ''; 
      }
      await AppPaths.setCustomHiveDirectory(picked);
      _hiveDirPath = picked;
      notifyListeners();
      return '已设置存储目录，重启应用后生效：$picked';
    } catch (e) {
      return '设置存储目录失败：$e';
    }
  }

  
  Future<String> resetHiveDir() async {
    try {
      await AppPaths.setCustomHiveDirectory(null);
      final dir = await AppPaths.dataDirectory();
      _hiveDirPath = dir.path;
      notifyListeners();
      return '已恢复默认存储目录，重启应用后生效';
    } catch (e) {
      return '恢复默认目录失败：$e';
    }
  }
}
