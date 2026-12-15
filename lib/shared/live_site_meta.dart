import 'package:ym_live_stream/contract/live_models.dart';




class LiveSiteMeta {
  final LIVE_SITE_E site;

  
  final String displayName;

  
  final String iconAsset;

  
  
  
  
  final int minRoomIdLen;
  final int maxRoomIdLen;

  
  final List<String> domainKeywords;

  
  
  
  
  
  
  
  
  
  final bool allowAlphaRoomId;

  const LiveSiteMeta({
    required this.site,
    required this.displayName,
    required this.iconAsset,
    required this.minRoomIdLen,
    required this.maxRoomIdLen,
    required this.domainKeywords,
    this.allowAlphaRoomId = false,
  });

  
  
  
  
  bool isValidRoomId(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return false;

    
    if (RegExp(r'^\d+$').hasMatch(text)) {
      return text.length >= minRoomIdLen && text.length <= maxRoomIdLen;
    }

    
    
    
    
    
    
    
    if (!allowAlphaRoomId) return false;
    return RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{2,31}$').hasMatch(text);
  }

  String get roomIdRuleHint => allowAlphaRoomId
      ? '$displayName 房间号为数字，或平台给出的字母数字 id'
      : '$displayName 房间号为 $minRoomIdLen~$maxRoomIdLen 位数字';
}


class LiveSites {
  LiveSites._();

  static const LiveSiteMeta bilibili = LiveSiteMeta(
    site: LIVE_SITE_E.LIVE_SITE_BILIBILI,
    displayName: '哔哩哔哩',
    iconAsset: 'assets/icon/bilibili_logo.png',
    minRoomIdLen: 3,
    maxRoomIdLen: 12,
    domainKeywords: ['bilibili.com', 'b23.tv'],
  );

  static const LiveSiteMeta douyu = LiveSiteMeta(
    site: LIVE_SITE_E.LIVE_SITE_DOUYU,
    displayName: '斗鱼',
    iconAsset: 'assets/icon/douyu_logo.png',
    minRoomIdLen: 3,
    maxRoomIdLen: 12,
    domainKeywords: ['douyu.com', 'douyu.tv'],
  );

  static const LiveSiteMeta douyin = LiveSiteMeta(
    site: LIVE_SITE_E.LIVE_SITE_DOUYIN,
    displayName: '抖音',
    iconAsset: 'assets/icon/douyin_logo.png',
    minRoomIdLen: 6,
    maxRoomIdLen: 20,
    
    domainKeywords: ['douyin.com', 'iesdouyin.com', 'amemv.com'],
  );

  static const LiveSiteMeta huya = LiveSiteMeta(
    site: LIVE_SITE_E.LIVE_SITE_HUYA,
    displayName: '虎牙',
    iconAsset: 'assets/icon/huya_logo.png',
    minRoomIdLen: 3,
    maxRoomIdLen: 12,
    domainKeywords: ['huya.com'],
    
    allowAlphaRoomId: true,
  );

  static const LiveSiteMeta kuaishou = LiveSiteMeta(
    site: LIVE_SITE_E.LIVE_SITE_KUAISHOU,
    displayName: '快手',
    iconAsset: 'assets/icon/kuaishou_logo.png',
    
    minRoomIdLen: 3,
    maxRoomIdLen: 32,
    domainKeywords: ['kuaishou.com', 'gifshow.com', 'chenzhongtech.com'],
    
    allowAlphaRoomId: true,
  );

  
  static const List<LiveSiteMeta> all = [bilibili, douyu, douyin, huya, kuaishou];

  static const LiveSiteMeta defaultSite = bilibili;

  static LiveSiteMeta of(LIVE_SITE_E site) => all.firstWhere((e) => e.site == site, orElse: () => defaultSite);

  
  static LiveSiteMeta? detectByUrl(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase();
    if (host == null || host.isEmpty) return null;
    for (final meta in all) {
      for (final keyword in meta.domainKeywords) {
        if (host == keyword || host.endsWith('.$keyword')) return meta;
      }
    }
    return null;
  }
}
