
















library;

import 'live_models.dart';






abstract class DanmakuConnection {
  
  void dispose();
}




abstract class LiveSource {
  
  LIVE_SITE_E get site;

  
  
  
  
  
  
  Future<int?> resolveRoomIdFromShareText(String text);

  
  
  
  
  
  
  
  Future<String?> resolveRoomIdFromAlias(String alias) => Future.value(null);

  
  
  
  
  
  String? extractUrlFromText(String text);

  
  
  
  
  Future<LiveRoomInfo?> fetchRoomBrief(String roomId);

  
  
  
  
  
  Future<LiveRoomDetail?> fetchRoom(String roomId);

  
  
  
  
  Future<LiveStreamInfo?> fetchStream(String roomId, LIVE_VIDEO_QUALITY quality);

  
  
  
  
  
  
  
  
  
  DanmakuConnection? connectDanmaku(
    String roomId, {
    required void Function(String nickname, String content) onMessage,
    void Function(Object error)? onError,
    LiveRoomInfo? roomInfo,
  });
}






class LiveSourceRegistry {
  LiveSourceRegistry._();

  static final Map<LIVE_SITE_E, LiveSource> _sources = {};

  
  static void register(LiveSource source) {
    _sources[source.site] = source;
  }

  
  static LiveSource? find(LIVE_SITE_E site) => _sources[site];

  
  static bool has(LIVE_SITE_E site) => _sources.containsKey(site);

  
  static int get registeredCount => _sources.length;

  
  static void clear() => _sources.clear();
}
