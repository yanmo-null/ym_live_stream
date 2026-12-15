







library;


enum LIVE_PROTOCOL_E {
  
  LIVE_PROTOCOL_HTTP_FLV,

  
  LIVE_PROTOCOL_HLS_TS,

  
  LIVE_PROTOCOL_HLS_FMP4,
}


enum LIVE_CODEC_E { LIVE_CODEC_AVC_H264, LIVE_PROTOCOL_HEVC_H265, LIVE_PROTOCOL_AV1 }


enum LIVE_SITE_E { LIVE_SITE_DOUYU, LIVE_SITE_BILIBILI, LIVE_SITE_DOUYIN, LIVE_SITE_HUYA, LIVE_SITE_KUAISHOU, LIVE_SITE_TWITCH }





enum LIVE_SHOW_STATUS_E { LIVE_SHOW_STATUS_LIVE, LIVE_SHOW_STATUS_OFFLINE, LIVE_SHOW_STATUS_BAN, LIVE_SHOW_STATUS_UNKNOWN }




enum LIVE_VIDEO_QUALITY {
  
  BILIBILI_DUBI,
  BILIBILI_4K,
  BILIBILI_2K,
  BILIBILI_YUANHUA,
  BILIBILI_LANGUANG,
  BILIBILI_CHAOQING,
  BILIBILI_GAOQING,

  
  DOUYU_YUANHUA,
  DOUYU_LANGUANG,
  DOUYU_CHAOQING,
  DOUYU_GAOQING,

  
  DOUYIN_YUANHUA,
  DOUYIN_LANGUANG,
  DOUYIN_CHAOQING,
  DOUYIN_GAOQING,
  DOUYIN_BIAOQING,

  
  HUYA_LANGUANG_50M,
  HUYA_LANGUANG_20M,
  HUYA_LANGUANG_8M,
  HUYA_LANGUANG_4M,
  HUYA_CHAOQING,
  HUYA_LIUCHANG,

  
  KUAISHOU_GAOQING,
  KUAISHOU_CHAOQING,
  KUAISHOU_LANGUANG,

  UNKNOWN,
}


class LiveStreamInfo {
  
  final String name;

  
  final int rate;

  
  final int bit;

  
  
  
  
  int expire_at;

  
  LIVE_SITE_E? live_site;

  
  
  
  
  late List<(LIVE_PROTOCOL_E?, LIVE_CODEC_E?, String)> stream_url;

  LiveStreamInfo({required this.rate, required this.name, required this.bit, required this.expire_at, required this.stream_url});
}

class LiveVideoInfo {
  final String name;
  final int bit_quality;
  
  String video_codec = '';

  
  
  final List<String> video_url = [];

  LiveVideoInfo({required this.name, required this.bit_quality});
}

class LiveAudioInfo {
  final int audio_id;
  final int band_width;
  final String codecs;

  final List<String> audio_url;
  LiveAudioInfo({required this.audio_id, required this.band_width, required this.codecs, required this.audio_url});
}

class BilibiliPageInfor {
  final int cid;
  final int page_id; 
  final String part_title;
  final String cover_pic_url;

  BilibiliPageInfor({required this.cid, required this.page_id, required this.part_title, required this.cover_pic_url});
}

class LiveRecordVideoDetail {
  final String title;
  final int public_date;

  final String auth_name;
  final int auth_mid;
  final String auth_profile_pic;

  final int aid;
  final int bvid;

  late Map<int, LiveVideoInfo> video_list;
  late Map<int, LiveAudioInfo> audio_list;

  late Map<int, BilibiliPageInfor>? p_video_list;

  late List<BilibiliVideoDanmaku> danaku_list;

  LiveRecordVideoDetail({
    required this.title,
    required this.public_date,
    required this.auth_name,
    required this.auth_mid,
    required this.auth_profile_pic,
    required this.aid,
    required this.bvid,
    Map<int, BilibiliPageInfor>? page_video_list,
  }) : p_video_list = page_video_list;
}


class BilibiliVideoDanmaku {
  final int id; 
  final int progress; 
  final int mode; 
  final int ctime; 
  final String content; 
  BilibiliVideoDanmaku({
    required this.id,
    required this.progress,
    required this.mode,
    required this.ctime,
    required this.content,
  });
  DateTime get time => DateTime.fromMillisecondsSinceEpoch(ctime * 1000);
}


class LiveRecordVideoInfo {
  final String aid;
  final String bvid;
  final int create_time;
  final String video_cover_pci;
  final String video_title;

  
  final String? uid;

  
  final String? seriesId;

  LiveRecordVideoInfo({
    required this.aid,
    required this.bvid,
    required this.create_time,
    required this.video_cover_pci,
    required this.video_title,
    this.uid,
    this.seriesId,
  });
}

class LiveRecordSeriesInfo {
  final String video_series_name;
  final String video_series_description;
  final String uid;
  final String video_series_id;

  final int video_series_num;
  final List<LiveRecordVideoInfo> video_series_list;

  LiveRecordSeriesInfo({
    required this.video_series_name,
    required this.video_series_description,
    required this.uid,
    required this.video_series_id,
    required this.video_series_num,
    List<LiveRecordVideoInfo>? video_series_list,
  }) : video_series_list = video_series_list ?? [];
}


class LiveRoomInfo {
  
  
  
  late String? fake_room_id;

  
  final String room_id;

  
  String? uid;

  final String? room_name;
  final String? owner_name;
  final String? owner_profile_url;

  late LIVE_SITE_E? live_site;
  late LIVE_SHOW_STATUS_E? show_status;

  
  late Map<String, String> http_header;

  
  final Map<LIVE_VIDEO_QUALITY, LiveStreamInfo> video_set;

  
  
  
  Map<String, int>? danmakuIds;

  
  
  String? live_stream_id;

  LiveRoomInfo({
    required this.room_id,
    required this.room_name,
    required this.owner_name,
    required this.owner_profile_url,
    required this.show_status,
    required this.live_site,
    Map<LIVE_VIDEO_QUALITY, LiveStreamInfo>? video_set,
    int? uid,
  }) : video_set = video_set ?? <LIVE_VIDEO_QUALITY, LiveStreamInfo>{};
}


class LiveRoomArgs {
  
  final String roomId;
  final LIVE_SITE_E site;
  final LIVE_VIDEO_QUALITY quality;

  const LiveRoomArgs({required this.roomId, required this.site, this.quality = LIVE_VIDEO_QUALITY.UNKNOWN});

  
  static bool isValidRoomId(String? id) => id != null && id.trim().isNotEmpty;

  
  factory LiveRoomArgs.fromDynamic(Object? args) {
    if (args is LiveRoomArgs) {
      if (!isValidRoomId(args.roomId)) throw ArgumentError('非法房间号: ${args.roomId}');
      return args;
    }
    
    if (args is int) {
      if (args <= 0) throw ArgumentError('非法房间号: $args');
      return LiveRoomArgs(roomId: '$args', site: LIVE_SITE_E.LIVE_SITE_DOUYU);
    }
    if (args is Map) {
      final raw = args['roomId'] ?? args['room_id'];
      final roomId = raw?.toString().trim();
      if (!isValidRoomId(roomId)) throw ArgumentError('非法房间号: $raw');
      return LiveRoomArgs(
        roomId: roomId!,
        site: args['site'] is LIVE_SITE_E ? args['site'] as LIVE_SITE_E : _parseSite(args['site']?.toString()),
        quality: args['quality'] is LIVE_VIDEO_QUALITY ? args['quality'] as LIVE_VIDEO_QUALITY : LIVE_VIDEO_QUALITY.UNKNOWN,
      );
    }
    throw ArgumentError('打开直播间缺少参数(LiveRoomArgs)，实际收到: $args');
  }

  
  factory LiveRoomArgs.fromParameters(Map<String, String?> params) {
    final raw = params['roomId'] ?? params['room_id'];
    final roomId = raw?.trim();
    if (!isValidRoomId(roomId)) {
      throw ArgumentError('URL 中缺少合法 roomId: $raw');
    }
    return LiveRoomArgs(roomId: roomId!, site: _parseSite(params['site']));
  }

  static LIVE_SITE_E _parseSite(String? name) => LIVE_SITE_E.values.firstWhere((e) => e.name == name, orElse: () => LIVE_SITE_E.LIVE_SITE_DOUYU);

  @override
  String toString() => 'LiveRoomArgs(roomId: $roomId, site: $site, quality: $quality)';
}


class LiveRoomDetail {
  final LiveRoomInfo roomInfo;

  
  final LiveStreamInfo? defaultStream;

  const LiveRoomDetail({required this.roomInfo, this.defaultStream});

  
  LiveStreamInfo? streamOf(LIVE_VIDEO_QUALITY quality) {
    final stream = roomInfo.video_set[quality];
    if (stream != null && stream.stream_url.isNotEmpty) return stream;
    return stream ?? defaultStream;
  }

  @override
  String toString() =>
      'LiveRoomDetail(room: ${roomInfo.room_name}, site: ${roomInfo.live_site}, '
      'qualities: ${roomInfo.video_set.length}, hasDefault: ${defaultStream != null})';
}
