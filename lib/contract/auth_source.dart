







library;

import 'live_models.dart';


class QrPollResult {
  
  final int code;

  
  final bool isScanned;

  
  final bool isSuccess;

  
  final bool isExpired;

  
  final bool isPending;

  const QrPollResult({
    required this.code,
    this.isScanned = false,
    this.isSuccess = false,
    this.isExpired = false,
    this.isPending = false,
  });
}




class LoginResult {
  
  final String? nickname;

  
  final String? userId;

  const LoginResult({this.nickname, this.userId});
}


class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}


abstract class AuthSource {
  
  LIVE_SITE_E get site;

  
  bool get supported;

  
  
  
  
  
  
  Future<LoginResult> login({
    required void Function(String qrContent) onQrcodeReady,
    void Function(QrPollResult result)? onPollUpdate,
  });

  
  
  void stop();

  
  Future<bool> isLoggedIn();

  
  Future<LoginResult?> currentAccount();

  
  Future<void> logout();
}





class AuthSourceRegistry {
  AuthSourceRegistry._();

  static final Map<LIVE_SITE_E, AuthSource> _sources = {};

  
  static void register(AuthSource source) {
    _sources[source.site] = source;
  }

  
  static AuthSource? find(LIVE_SITE_E site) => _sources[site];

  
  static bool supports(LIVE_SITE_E site) => _sources[site]?.supported ?? false;

  static int get registeredCount => _sources.length;

  
  static void clear() => _sources.clear();
}
