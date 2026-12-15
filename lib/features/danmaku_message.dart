import 'package:ym_live_stream/contract/live_models.dart';





class DanmakuMessage {
  
  final String nickname;

  
  final String content;

  
  final LIVE_SITE_E? site;

  
  final DateTime receivedAt;

  DanmakuMessage({required this.nickname, required this.content, this.site, DateTime? receivedAt}) : receivedAt = receivedAt ?? DateTime.now();

  @override
  String toString() => '[$nickname] $content';
}
