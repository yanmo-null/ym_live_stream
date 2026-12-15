
import 'dart:convert';
import 'dart:io';

class AppConfigManager {
  final File _file;

  AppConfigManager(String path) : _file = File(path);

  
  Future<Map<String, dynamic>> read() async {
    if (!await _file.exists()) return <String, dynamic>{};
    final content = await _file.readAsString();
    if (content.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(content);
    if (decoded is! Map) {
      throw const FormatException('配置文件根节点必须是 JSON 对象');
    }
    return Map<String, dynamic>.from(decoded);
  }

  
  Future<void> write(Map<String, dynamic> config) async {
    const encoder = JsonEncoder.withIndent('  ');
    await _file.writeAsString(encoder.convert(config));
  }

  
  
  
  
  
  
  
  
  
  
  
  
  
  

  
  
  
  
  
  
  
  static const Set<String> _kLoginOnlyCookieKeys = {
    
    'SESSDATA',
    'bili_jct',
    'DedeUserID',
    'DedeUserID__ckMd5',
    'sid',
    
    'bili_ticket',
    'bili_ticket_expires',
    
    'CURRENT_QUALITY',
    'LIVE_BUVID',
    'CURRENT_FNVAL',
    'home_feed_column',
    'browser_resolution',
    'theme-tip-show',
    'theme-avatar-tip-show',
    'hit-dyn-v2',
    'bili-header-lang-switch-bubble-tips',
  };

  
  
  
  
  
  static bool _isLoginOnlyKey(String key) {
    if (_kLoginOnlyCookieKeys.contains(key)) return true;
    if (key.startsWith('bp_t_offset_')) return true;
    return false;
  }

  
  Future<Map<String, String>> getBilibiliCookie() async {
    final config = await read();
    final cookie = _getNestedMap(config, ['bilibili', 'cookie']);
    if (cookie == null) return <String, String>{};

    final result = <String, String>{};
    cookie.forEach((k, v) {
      final key = k.toString();
      
      
      if (key == _kLoginCookieNode) return;
      if (v is Map) return;
      if (_isLoginOnlyKey(key)) return;
      result[key] = v?.toString() ?? '';
    });
    return result;
  }

  
  Future<Map<String, String>> getBilibiliLoginCookie() async {
    final config = await read();
    final login = _getNestedMap(config, ['bilibili', 'cookie', _kLoginCookieNode]);
    if (login == null) return <String, String>{};
    return login.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
  }

  
  
  
  
  Future<Map<String, String>> getBilibiliFullCookie() async {
    final device = await getBilibiliCookie();
    final login = await getBilibiliLoginCookie();
    return <String, String>{...device, ...login};
  }

  
  static const String _kLoginCookieNode = 'login_cookie';

  
  
  
  
  
  
  Future<void> updateBilibiliCookie(Map<String, String> fields, {List<String> removeKeys = const []}) async {
    final config = await read();

    
    final bili = _ensureNestedMap(config, 'bilibili');

    
    final cookie = _ensureNestedMap(bili, 'cookie');

    
    Map<String, dynamic>? loginNode;

    fields.forEach((k, v) {
      if (v.isEmpty) return;
      if (_isLoginOnlyKey(k)) {
        
        
        loginNode ??= _ensureNestedMap(cookie, _kLoginCookieNode);
        loginNode![k] = v;
      } else {
        cookie[k] = v;
      }
    });

    
    for (final k in removeKeys) {
      cookie.remove(k);
      final login = cookie[_kLoginCookieNode];
      if (login is Map) login.remove(k);
    }

    await write(config);
  }

  
  Future<void> clearBilibiliLoginCookie() async {
    final config = await read();
    final cookie = _getNestedMap(config, ['bilibili', 'cookie']);
    if (cookie == null) return;

    
    final bili = _ensureNestedMap(config, 'bilibili');
    final realCookie = _ensureNestedMap(bili, 'cookie');
    realCookie.remove(_kLoginCookieNode);

    await write(config);
  }

  
  
  
  
  
  
  
  
  
  
  

  static const String _kLoginStateNode = 'login_state';

  
  Future<({bool loggedIn, String mid, int verifiedAt})?> getBilibiliLoginState() async {
    final config = await read();
    final node = _getNestedMap(config, ['bilibili', _kLoginStateNode]);
    if (node == null) return null;

    return (
      loggedIn: node['logged_in'] == true,
      mid: (node['mid'] ?? '').toString(),
      verifiedAt: (node['verified_at'] as num?)?.toInt() ?? 0,
    );
  }

  
  Future<void> setBilibiliLoginState({required bool loggedIn, String mid = '', int verifiedAt = 0}) async {
    final config = await read();
    final bili = _ensureNestedMap(config, 'bilibili');
    final node = _ensureNestedMap(bili, _kLoginStateNode);

    node['logged_in'] = loggedIn;
    if (mid.isNotEmpty) node['mid'] = mid;
    if (verifiedAt > 0) node['verified_at'] = verifiedAt;

    await write(config);
  }

  
  Future<void> clearBilibiliLoginState() async {
    final config = await read();
    final bili = _ensureNestedMap(config, 'bilibili');
    bili.remove(_kLoginStateNode);
    await write(config);
  }

  

  
  Map<String, dynamic>? _getNestedMap(Map<String, dynamic> root, List<String> path) {
    dynamic cur = root;
    for (final key in path) {
      if (cur is! Map) return null;
      cur = cur[key];
    }
    if (cur is! Map) return null;
    return Map<String, dynamic>.from(cur);
  }

  
  Map<String, dynamic> _ensureNestedMap(Map<String, dynamic> parent, String key) {
    final existing = parent[key];
    if (existing is Map) {
      
      final m = Map<String, dynamic>.from(existing);
      parent[key] = m;
      return m;
    }
    final fresh = <String, dynamic>{};
    parent[key] = fresh;
    return fresh;
  }
}
