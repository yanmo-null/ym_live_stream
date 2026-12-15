import 'dart:math';
import "package:http/http.dart" as http;

import 'package:ym_live_stream/core/utils/utils.dart';



String get kDesktopUserAgent => UtilTools.default_user_agent;



Map<String, String> browser_headers({
  String? referer,
  bool navigation = true, 
}) {
  return <String, String>{
    'User-Agent': kDesktopUserAgent,
    'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
    'Accept-Encoding': 'gzip, deflate, br',
    if (navigation) 'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8' else 'Accept': '*/*',
    'sec-fetch-site': navigation ? 'none' : 'same-origin',
    'sec-fetch-mode': navigation ? 'navigate' : 'cors',
    'sec-fetch-dest': navigation ? 'document' : 'empty',
    if (referer != null) 'referer': referer,
  };
}



final Map<String, DateTime> _lastRequestAt = {};
final Random _random = Random();


const int _kMaxAttempts = 3;
const int _kBackoffBaseMs = 300;



const Duration _kRequestTimeout = Duration(seconds: 15);

Future<void> _throttle(Uri uri) async {
  const minGapMs = 200;
  const jitterMs = 600;
  final last = _lastRequestAt[uri.host];
  if (last != null) {
    final target = Duration(milliseconds: minGapMs + _random.nextInt(jitterMs));
    final elapsed = DateTime.now().difference(last);
    if (elapsed < target) await Future.delayed(target - elapsed);
  }
  _lastRequestAt[uri.host] = DateTime.now();
}

class HttpException implements Exception {
  final int statusCode;
  final String body;
  HttpException(this.statusCode, this.body);

  
  bool get isFatal => statusCode >= 400 && statusCode < 500 && statusCode != 429;

  @override
  String toString() => 'HttpException: $statusCode, body: $body';
}


bool _isSuccess(http.Response response) => response.statusCode >= 200 && response.statusCode < 300;


Future<void> _backoff(int attempt) async {
  final backoffMs = _kBackoffBaseMs * (1 << (attempt - 1)) + _random.nextInt(200);
  await Future.delayed(Duration(milliseconds: backoffMs));
}














Future<String> http_get_url_content(String url, {Map<String, String>? headers}) async {
  
  
  final response = await http_get_response(url, headers: headers);
  return response.body;
}

Future<String> http_post_url_content(String url, {Map<String, String>? headers, String? body}) async {
  final uri = Uri.parse(url);
  await _throttle(uri);

  Object? lastError;
  for (int attempt = 1; attempt <= _kMaxAttempts; attempt++) {
    try {
      final response = await http.post(uri, headers: headers, body: body).timeout(_kRequestTimeout);
      if (_isSuccess(response)) return response.body;

      final err = HttpException(response.statusCode, response.body);
      if (err.isFatal) throw err; 
      lastError = err;
    } catch (e) {
      if (e is HttpException && e.isFatal) rethrow;
      lastError = e;
    }
    if (attempt == _kMaxAttempts) break;
    await _backoff(attempt);
  }
  throw Exception('Request failed after $_kMaxAttempts attempts: $lastError');
}


Future<http.Response> http_get_response(String url, {Map<String, String>? headers}) async {
  final uri = Uri.parse(url);
  await _throttle(uri);

  Object? lastError;
  for (int attempt = 1; attempt <= _kMaxAttempts; attempt++) {
    try {
      final response = await http.get(uri, headers: headers).timeout(_kRequestTimeout);
      if (_isSuccess(response)) return response;

      final err = HttpException(response.statusCode, response.body);
      if (err.isFatal) throw err;
      lastError = err;
    } catch (e) {
      if (e is HttpException && e.isFatal) rethrow;
      lastError = e;
    }
    if (attempt == _kMaxAttempts) break;
    await _backoff(attempt);
  }
  throw Exception('Request failed after $_kMaxAttempts attempts: $lastError');
}











Future<http.Response> http_get_no_redirect(String url, {Map<String, String>? headers}) async {
  final uri = Uri.parse(url);
  await _throttle(uri);

  Object? lastError;
  for (int attempt = 1; attempt <= _kMaxAttempts; attempt++) {
    http.Client? client;
    try {
      client = http.Client();
      final request = http.Request('GET', uri);
      if (headers != null) request.headers.addAll(headers);
      
      request.followRedirects = false;
      final streamed = await client.send(request).timeout(_kRequestTimeout);
      
      
      return await http.Response.fromStream(streamed);
    } catch (e) {
      lastError = e;
    } finally {
      
      client?.close();
    }
    if (attempt == _kMaxAttempts) break;
    await _backoff(attempt);
  }
  throw Exception('Request failed after $_kMaxAttempts attempts: $lastError');
}
