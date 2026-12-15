import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';








class PlatformSupport {
  PlatformSupport._();

  
  
  
  static bool get isDesktop {
    if (kIsWeb) return false;
    return Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  }

  
  
  
  
  static bool get supportsWindowManager => isDesktop;

  
  static bool get isWindows => !kIsWeb && Platform.isWindows;

  
  
  
  
  
  
  
  
  static bool get isLinux {
    if (kIsWeb) return false;
    return Platform.isLinux;
  }

  
  
  
  
  
  
  
  
  static Future<bool> openExternalUrl(String url) async {
    if (!kIsWeb) {
      try {
        if (isWindows) {
          
          await Process.run('cmd', <String>['/c', 'start', '', url]);
          return true;
        }
        if (isLinux) {
          await Process.run('xdg-open', <String>[url]);
          return true;
        }
        if (Platform.isMacOS) {
          await Process.run('open', <String>[url]);
          return true;
        }
      } catch (e) {
        debugPrint('[PlatformSupport] 打开链接失败，改为复制到剪贴板: $e');
      }
    }

    
    try {
      await Clipboard.setData(ClipboardData(text: url));
    } catch (_) {
      
    }
    return false;
  }
}
