import 'dart:io';
import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:device_info_plus/device_info_plus.dart';

class UtilTools {
  static final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();

  

  
  
  
  static const List<String> _desktopUserAgents = [
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36',
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
  ];

  static final Random _random = Random();

  
  
  
  
  static String? _sessionUserAgent;

  static String get default_user_agent => _sessionUserAgent ??= _desktopUserAgents[_random.nextInt(_desktopUserAgents.length)];

  
  static void reset_session_user_agent() => _sessionUserAgent = null;
  
  
  
  
  
  
  
  
  
  

  
  
  
  
  
  
  
  
  
  
  
  
  
  
  

  
  
  
  
  
  
  
  
  
  
  
  static String extra_json_by_marker(String text, String marker, {bool isRegex = false}) {
    
    int braceSearchFrom;

    if (isRegex) {
      final match = RegExp(marker).firstMatch(text);
      if (match == null) {
        return '';
      }
      braceSearchFrom = match.end;
    } else {
      
      final startIdx = text.indexOf(marker);
      if (startIdx != -1) {
        braceSearchFrom = startIdx + marker.length;
      } else {
        
        
        if (!_looksLikeAssignmentMarker(marker)) {
          return '';
        }
        final loose = _looseMarkerMatch(text, marker);
        if (loose == null) {
          return '';
        }
        braceSearchFrom = loose;
      }
    }

    
    final braceStart = text.indexOf('{', braceSearchFrom);
    if (braceStart == -1) {
      
      return '';
    }

    int depth = 0;
    bool inString = false;
    bool escape = false;
    int braceEnd = -1;

    for (int i = braceStart; i < text.length; i++) {
      final char = text[i];

      
      if (escape) {
        escape = false;
        continue;
      }
      if (char == '\\') {
        escape = true;
        continue;
      }

      
      if (char == '"') {
        inString = !inString;
        continue;
      }

      if (!inString) {
        if (char == '{') {
          depth++;
        } else if (char == '}') {
          depth--;
          if (depth == 0) {
            braceEnd = i;
            break;
          }
        }
      }
    }

    if (braceEnd == -1) return '';

    
    String json_content = text.substring(braceStart, braceEnd + 1);

    return json_content;
  }

  
  
  
  
  static bool _looksLikeAssignmentMarker(String marker) {
    return marker.contains('__') || marker.contains('window.') || marker.contains('globalThis') || marker.contains('global.') || marker.contains('=');
  }

  
  
  
  
  
  
  
  static int? _looseMarkerMatch(String text, String marker) {
    
    final eqIdx = marker.indexOf('=');
    final namePart = eqIdx >= 0 ? marker.substring(0, eqIdx) : marker;

    
    
    final nameChars = namePart.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (nameChars.isEmpty) return null;

    
    
    final pattern = StringBuffer();
    for (var i = 0; i < nameChars.length; i++) {
      if (i > 0) pattern.write(r'[\s_.]*');
      pattern.write(RegExp.escape(nameChars[i]));
    }
    
    
    pattern.write(r'[\s_]*=?[\s_]*');

    final m = RegExp(pattern.toString(), caseSensitive: false).firstMatch(text);
    if (m == null) return null;
    return m.end;
  }

  static int get_local_timestamp() {
    int currentTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return currentTimestamp;
  }
}
