import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:ym_live_stream/core/platform_support.dart';









class UrlOpener {
  UrlOpener._();

  
  static Future<bool> open(String url) async {
    if (!kIsWeb) {
      try {
        if (PlatformSupport.isWindows) {
          
          await Process.run('cmd', <String>['/c', 'start', '', url]);
          return true;
        }
        if (PlatformSupport.isLinux) {
          await Process.run('xdg-open', <String>[url]);
          return true;
        }
        if (Platform.isMacOS) {
          await Process.run('open', <String>[url]);
          return true;
        }
      } catch (e) {
        
        debugPrint('[UrlOpener] 打开链接失败，改为复制到剪贴板: $e');
      }
    }

    
    try {
      await Clipboard.setData(ClipboardData(text: url));
    } catch (_) {
      
    }
    return false;
  }
}
