import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/contract/live_source.dart';
import 'package:ym_live_stream/core/route_path.dart';
import 'package:ym_live_stream/shared/live_site_meta.dart';
import 'package:ym_live_stream/presentation/app_router.dart';
import 'package:ym_live_stream/presentation/widgets/room_not_live_card.dart';

import 'favorites_controller.dart';
import 'live_source_locator.dart';









export 'favorites_controller.dart' show LiveStatus, CardItemData;





enum HomeTab { home, collection, settings, about }




class SearchParseResult {
  final bool ok;

  
  final String? roomId;
  final LiveSiteMeta? site;
  final String? error;

  
  
  final bool siteDetectedFromUrl;

  const SearchParseResult._({required this.ok, this.roomId, this.site, this.error, this.siteDetectedFromUrl = false});

  factory SearchParseResult.success(String roomId, LiveSiteMeta site, {bool siteDetectedFromUrl = false}) =>
      SearchParseResult._(ok: true, roomId: roomId, site: site, siteDetectedFromUrl: siteDetectedFromUrl);

  factory SearchParseResult.fail(String error) => SearchParseResult._(ok: false, error: error);
}


class _RoomProbe {
  final LIVE_SHOW_STATUS_E showStatus;
  final String roomName;
  final String ownerName;
  final String ownerProfileUrl;

  const _RoomProbe({required this.showStatus, required this.roomName, required this.ownerName, required this.ownerProfileUrl});
}






class BlockedRoomInfo {
  
  final bool isNotLive;

  final LIVE_SITE_E site;
  final String roomId;

  
  final String message;

  
  final LIVE_SHOW_STATUS_E showStatus;

  final String roomName;
  final String ownerName;
  final String ownerProfileUrl;

  const BlockedRoomInfo._({
    required this.isNotLive,
    required this.site,
    required this.roomId,
    this.message = '',
    this.showStatus = LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_UNKNOWN,
    this.roomName = '',
    this.ownerName = '',
    this.ownerProfileUrl = '',
  });

  factory BlockedRoomInfo.notLive({
    required LIVE_SITE_E site,
    required String roomId,
    required LIVE_SHOW_STATUS_E showStatus,
    required String roomName,
    required String ownerName,
    required String ownerProfileUrl,
  }) => BlockedRoomInfo._(
    isNotLive: true,
    site: site,
    roomId: roomId,
    showStatus: showStatus,
    roomName: roomName,
    ownerName: ownerName,
    ownerProfileUrl: ownerProfileUrl,
  );

  factory BlockedRoomInfo.error({required LIVE_SITE_E site, required String roomId, required String message}) =>
      BlockedRoomInfo._(isNotLive: false, site: site, roomId: roomId, message: message);
}

class HomeController extends ChangeNotifier {
  
  HomeTab _selectedTab = HomeTab.home;
  HomeTab get selectedTab => _selectedTab;
  set selectedTab(HomeTab v) {
    _selectedTab = v;
    notifyListeners();
  }

  final List<NavigationItem> navItems = const [
    NavigationItem(icon: Remix.home_line, activeIcon: Remix.home_fill, title: '主页'),
    
    NavigationItem(icon: Remix.heart_line, activeIcon: Remix.heart_fill, title: '关注'),
    NavigationItem(icon: Remix.settings_line, activeIcon: Remix.settings_fill, title: '设置'),
    
    NavigationItem(icon: Remix.information_line, activeIcon: Remix.information_fill, title: '关于'),
  ];

  
  
  
  
  
  static const int primaryNavCount = 3;

  
  
  
  
  
  
  
  
  
  FavoritesController? favorites;

  
  
  
  
  
  LiveSource _sourceOf(LIVE_SITE_E site) => LiveSourceLocator.of(site);

  
  final searchTextController = TextEditingController();

  
  LiveSiteMeta _selectedSite = LiveSites.defaultSite;
  LiveSiteMeta get selectedSite => _selectedSite;
  set selectedSite(LiveSiteMeta v) {
    _selectedSite = v;
    notifyListeners();
  }

  
  String? _searchError;
  String? get searchError => _searchError;
  set searchError(String? v) {
    _searchError = v;
    notifyListeners();
  }

  bool _isSearching = false;
  bool get isSearching => _isSearching;
  set isSearching(bool v) {
    _isSearching = v;
    notifyListeners();
  }

  void switchTab(HomeTab tab) {
    selectedTab = tab;
    
    
  }

  void selectSite(LiveSiteMeta meta) {
    selectedSite = meta;
    searchError = null;
  }

  @override
  void dispose() {
    searchTextController.dispose();
    super.dispose();
  }

  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  Future<SearchParseResult> parseSearchInput(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return SearchParseResult.fail('请输入房间号或直播间链接');
    }

    
    if (RegExp(r'^\d+$').hasMatch(trimmed)) {
      final site = selectedSite;
      if (!site.isValidRoomId(trimmed)) {
        return SearchParseResult.fail(site.roomIdRuleHint);
      }
      
      return SearchParseResult.success(trimmed, site);
    }

    
    
    
    
    
    
    
    
    if (selectedSite.allowAlphaRoomId && selectedSite.isValidRoomId(trimmed)) {
      final site = selectedSite;
      final resolved = (await _sourceOf(site.site).resolveRoomIdFromAlias(trimmed))?.trim();
      if (LiveRoomArgs.isValidRoomId(resolved)) {
        return SearchParseResult.success(resolved!, site);
      }
      return SearchParseResult.fail('${site.displayName} 找不到主播「$trimmed」，请检查房间号是否正确');
    }

    
    if (_looksLikeUrl(trimmed)) {
      final normalized = _normalizeUrl(trimmed);
      final uri = Uri.tryParse(normalized);
      if (uri == null || uri.host.isEmpty) {
        return SearchParseResult.fail('链接格式不正确');
      }

      
      final detected = LiveSites.detectByUrl(normalized);
      if (detected == null) {
        return SearchParseResult.fail('无法识别链接所属平台：${uri.host}');
      }

      var roomId = _extractRoomIdFromUri(uri, allowAlpha: detected.allowAlphaRoomId);

      
      
      
      
      
      
      
      roomId = (await _sourceOf(detected.site).resolveRoomIdFromShareText(normalized))?.toString() ?? roomId;

      if (roomId == null) {
        return SearchParseResult.fail('链接中没有找到房间号');
      }
      if (!detected.isValidRoomId(roomId)) {
        return SearchParseResult.fail('${detected.roomIdRuleHint}，链接中解析到的是 $roomId');
      }

      final fromUrl = detected.site != selectedSite.site;

      
      
      if (!RegExp(r'^\d+$').hasMatch(roomId)) {
        if (!detected.allowAlphaRoomId) {
          return SearchParseResult.fail('${detected.roomIdRuleHint}，链接中解析到的是 $roomId');
        }
        final resolved = await _sourceOf(detected.site).resolveRoomIdFromAlias(roomId);
        if (!LiveRoomArgs.isValidRoomId(resolved)) {
          return SearchParseResult.fail('${detected.displayName} 找不到主播「$roomId」，请检查链接是否正确');
        }
        roomId = resolved!.trim();
      }

      return SearchParseResult.success(roomId, detected, siteDetectedFromUrl: fromUrl);
    }

    
    
    
    
    
    
    
    
    
    for (final meta in LiveSites.all) {
      final source = _sourceOf(meta.site);
      final shareUrl = source.extractUrlFromText(trimmed);
      if (shareUrl == null) continue;

      final rid = await source.resolveRoomIdFromShareText(shareUrl);
      if (rid == null) {
        return SearchParseResult.fail('没能从这段分享内容里解析出${meta.displayName}房间号');
      }
      final roomId = rid.toString();
      if (!meta.isValidRoomId(roomId)) {
        return SearchParseResult.fail('${meta.roomIdRuleHint}，解析到的是 $roomId');
      }
      return SearchParseResult.success(roomId, meta, siteDetectedFromUrl: meta.site != selectedSite.site);
    }

    
    
    if (selectedSite.allowAlphaRoomId) {
      return SearchParseResult.fail('请输入房间号、主播别名或直播间链接');
    }
    return SearchParseResult.fail('请输入纯数字房间号或直播间链接');
  }

  
  
  Future<bool> submitSearch() async {
    final result = await parseSearchInput(searchTextController.text);
    if (!result.ok) {
      searchError = result.error;
      return false;
    }

    searchError = null;

    
    if (result.siteDetectedFromUrl && result.site != null) {
      selectedSite = result.site!;
    }

    final site = result.site!;
    final roomId = result.roomId!;

    isSearching = true;
    try {
      await openLiveRoom(site.site, roomId);
      return true;
    } finally {
      isSearching = false;
    }
  }

  
  
  
  
  
  
  
  
  Future<void> openLiveRoom(LIVE_SITE_E site, String roomId) async {
    
    if (isOpeningRoom) return;
    isOpeningRoom = true;

    try {
      final probe = await _probeRoom(site, roomId);

      if (probe == null) {
        
        await _showBlockedDialog(BlockedRoomInfo.error(site: site, roomId: roomId, message: '获取直播间信息失败，请检查网络或房间号是否正确'));
        return;
      }

      final status = probe.showStatus;
      if (status == LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_LIVE) {
        
        await _enterRoomPage(site, roomId);
        return;
      }

      
      await _showBlockedDialog(
        BlockedRoomInfo.notLive(
          site: site,
          roomId: roomId,
          showStatus: status,
          roomName: probe.roomName,
          ownerName: probe.ownerName,
          ownerProfileUrl: probe.ownerProfileUrl,
        ),
      );
    } finally {
      isOpeningRoom = false;
    }
  }

  
  bool _isOpeningRoom = false;
  bool get isOpeningRoom => _isOpeningRoom;
  set isOpeningRoom(bool v) {
    _isOpeningRoom = v;
    notifyListeners();
  }

  
  
  
  
  
  
  
  
  
  Future<void> _showBlockedDialog(BlockedRoomInfo data) async {
    
    final context = AppRouter.rootNavigatorKey.currentContext;
    if (context == null) return;

    if (data.isNotLive) {
      await showDialog<void>(
        context: context,
        
        barrierDismissible: false,
        builder: (dialogContext) => RoomNotLiveCard(
          data: data,
          
          onClose: () => Navigator.of(dialogContext).pop(),
        ),
      );
      
      favorites?.reloadFromStore();
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('无法进入直播间', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text(data.message, style: const TextStyle(fontSize: 14)),
        actions: [TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('知道了'))],
      ),
    );
  }

  
  
  
  
  
  
  
  Future<void> _enterRoomPage(LIVE_SITE_E site, String roomId) async {
    await AppRouter.router.push(
      RoutePath.p_liveroom,
      extra: LiveRoomArgs(roomId: roomId, site: site),
    );
    
    
    
    
    
    favorites?.reloadFromStore();
  }

  
  Future<_RoomProbe?> _probeRoom(LIVE_SITE_E site, String roomId) async {
    try {
      
      
      final info = await _sourceOf(site).fetchRoomBrief(roomId).timeout(_kProbeTimeout);
      if (info == null) return null;
      return _RoomProbe(
        showStatus: info.show_status ?? LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_UNKNOWN,
        roomName: info.room_name ?? '',
        ownerName: info.owner_name ?? '',
        ownerProfileUrl: info.owner_profile_url ?? '',
      );
    } catch (e) {
      debugPrint('[HomeController] 查询直播间 $site/$roomId 失败: $e');
      return null;
    }
  }

  
  
  static const _kProbeTimeout = Duration(seconds: 10);

  

  bool _looksLikeUrl(String text) {
    if (text.startsWith('http://') || text.startsWith('https://')) return true;
    
    return RegExp(r'^[\w-]+(\.[\w-]+)+([/?#].*)?$').hasMatch(text);
  }

  String _normalizeUrl(String text) => text.startsWith('http://') || text.startsWith('https://') ? text : 'https://$text';

  
  
  
  
  
  
  
  
  
  
  
  String? _extractRoomIdFromUri(Uri uri, {bool allowAlpha = false}) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    for (final segment in segments.reversed) {
      if (RegExp(r'^\d+$').hasMatch(segment)) return segment;
    }
    
    for (final key in ['room_id', 'roomId', 'rid']) {
      final value = uri.queryParameters[key];
      if (value != null && RegExp(r'^\d+$').hasMatch(value)) return value;
    }
    
    
    if (allowAlpha) {
      for (final segment in segments.reversed) {
        if (RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{2,31}$').hasMatch(segment) && !RegExp(r'^\d+$').hasMatch(segment)) {
          return segment;
        }
      }
    }
    return null;
  }

  
  
  
  
  
  
}


class NavigationItem {
  final IconData icon;
  final IconData activeIcon;
  final String title;

  const NavigationItem({required this.icon, required this.activeIcon, required this.title});
}
