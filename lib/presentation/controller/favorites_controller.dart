import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/features/favorite_store.dart';
import 'package:ym_live_stream/shared/live_site_meta.dart';

import 'live_source_locator.dart';



enum LiveStatus { live, offline, unknown, banned }


class CardItemData {
  final String avatarUrl;
  final String userName;
  final LiveStatus status;
  final String roomTitle;

  
  final String? roomId;
  final LIVE_SITE_E? site;

  CardItemData({
    required this.avatarUrl,
    required this.userName,
    required this.roomTitle,
    this.status = LiveStatus.unknown,
    this.roomId,
    this.site,
  });
}




class _RoomStatusProbe {
  final LiveStatus status;
  final String roomName;
  final String ownerName;
  final String ownerProfileUrl;

  
  
  final String uid;

  const _RoomStatusProbe({
    required this.status,
    this.roomName = '',
    this.ownerName = '',
    this.ownerProfileUrl = '',
    this.uid = '',
  });
}


















class FavoritesController extends ChangeNotifier {
  

  
  List<CardItemData> _specialCards = const [];
  List<CardItemData> get specialCards => _specialCards;

  
  
  
  
  List<CardItemData> _followedCards = const [];
  List<CardItemData> get followedCards => _followedCards;

  
  bool _isRefreshing = false;
  bool get isRefreshing => _isRefreshing;

  
  bool _refreshBusy = false;

  
  
  
  
  
  List<({LIVE_SITE_E site, String title, List<CardItemData> cards})> get followedGroups {
    final result = <({LIVE_SITE_E site, String title, List<CardItemData> cards})>[];
    for (final meta in LiveSites.all) {
      final cards = _followedCards.where((c) => c.site == meta.site).toList();
      if (cards.isEmpty) continue;
      result.add((site: meta.site, title: meta.displayName, cards: cards));
    }
    return result;
  }

  

  
  
  
  
  
  
  
  
  
  
  
  
  bool _didInit = false;
  void init() {
    if (_didInit) return;
    _didInit = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _loadFromStore();
      unawaited(refreshLiveStatus());
    });
  }

  

  
  void _loadFromStore() {
    final all = FavoriteStore.instance.all();
    _specialCards = all.where((f) => f.specialFollowed).map(_toCard).toList();
    _followedCards = all.map(_toCard).toList();
    _sortByStatus();
    notifyListeners();
  }

  
  static CardItemData _toCard(FavoriteRoom f, {LiveStatus status = LiveStatus.unknown}) => CardItemData(
        avatarUrl: f.ownerProfileUrl,
        userName: f.ownerName,
        roomTitle: f.roomName,
        status: status,
        roomId: f.roomId,
        site: f.site,
      );

  
  
  
  
  void reloadFromStore() => _rebuildFromStore();

  void _rebuildFromStore() {
    
    
    final known = <String, LiveStatus>{};
    for (final card in [..._followedCards, ..._specialCards]) {
      final roomId = card.roomId;
      final site = card.site;
      if (roomId == null || site == null) continue;
      known['${site.name}_$roomId'] = card.status;
    }

    final all = FavoriteStore.instance.all();
    _specialCards = all
        .where((f) => f.specialFollowed)
        .map((f) => _toCard(f, status: known[f.key] ?? LiveStatus.unknown))
        .toList();
    _followedCards = all.map((f) => _toCard(f, status: known[f.key] ?? LiveStatus.unknown)).toList();
    _sortByStatus();
    notifyListeners();
  }

  

  
  
  
  
  
  
  
  
  
  
  
  Future<void> refreshLiveStatus() async {
    if (_refreshBusy) return;

    
    final favorites = FavoriteStore.instance.all();
    if (favorites.isEmpty) {
      _specialCards = const [];
      _followedCards = const [];
      notifyListeners();
      return;
    }

    _refreshBusy = true;
    _isRefreshing = true;
    notifyListeners();
    try {
      
      final probeMap = <String, _RoomStatusProbe>{};
      await Future.wait(
        favorites.map((f) async {
          probeMap[f.key] = await _queryStatusAndMeta(f);
        }),
      );

      
      for (final f in favorites) {
        final probe = probeMap[f.key];
        if (probe == null) continue;
        
        final merged = f.copyWithMeta(
          roomName: probe.roomName,
          ownerName: probe.ownerName,
          ownerProfileUrl: probe.ownerProfileUrl,
          uid: probe.uid,
        );
        if (merged != null) await FavoriteStore.instance.add(merged);
      }

      
      CardItemData toCardWithProbe(FavoriteRoom f) {
        final probe = probeMap[f.key];
        return CardItemData(
          avatarUrl: (probe?.ownerProfileUrl.isNotEmpty ?? false) ? probe!.ownerProfileUrl : f.ownerProfileUrl,
          userName: (probe != null && probe.ownerName.isNotEmpty) ? probe.ownerName : f.ownerName,
          roomTitle: (probe != null && probe.roomName.isNotEmpty) ? probe.roomName : f.roomName,
          status: probe?.status ?? LiveStatus.unknown,
          roomId: f.roomId,
          site: f.site,
        );
      }

      
      _specialCards = favorites.where((f) => f.specialFollowed).map(toCardWithProbe).toList();
      _followedCards = favorites.map(toCardWithProbe).toList();
      
      _sortByStatus();
    } finally {
      _isRefreshing = false;
      _refreshBusy = false;
      notifyListeners();
    }
  }

  Future<_RoomStatusProbe> _queryStatusAndMeta(FavoriteRoom f) async {
    try {
      
      
      final info = await LiveSourceLocator.of(f.site).fetchRoomBrief(f.roomId);
      if (info == null) return const _RoomStatusProbe(status: LiveStatus.unknown);

      return _RoomStatusProbe(
        status: _mapStatus(info.show_status),
        roomName: info.room_name ?? '',
        ownerName: info.owner_name ?? '',
        ownerProfileUrl: info.owner_profile_url ?? '',
        
        uid: info.uid ?? '',
      );
    } catch (_) {
      return const _RoomStatusProbe(status: LiveStatus.unknown);
    }
  }

  static LiveStatus _mapStatus(LIVE_SHOW_STATUS_E? status) {
    switch (status) {
      case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_LIVE:
        return LiveStatus.live;
      case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_OFFLINE:
        return LiveStatus.offline;
      case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_BAN:
        return LiveStatus.banned;
      case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_UNKNOWN:
      case null:
        return LiveStatus.unknown;
    }
  }

  

  
  
  
  
  
  void _sortByStatus() {
    _specialCards = _sorted(_specialCards);
    _followedCards = _sorted(_followedCards);
  }

  
  static List<CardItemData> _sorted(List<CardItemData> source) {
    final sorted = source.toList();
    
    final indexOf = <CardItemData, int>{};
    for (var i = 0; i < sorted.length; i++) {
      indexOf[sorted[i]] = i;
    }
    sorted.sort((a, b) {
      final byStatus = _statusRank(a.status).compareTo(_statusRank(b.status));
      if (byStatus != 0) return byStatus;
      return (indexOf[a] ?? 0).compareTo(indexOf[b] ?? 0);
    });
    return sorted;
  }

  
  
  
  static int _statusRank(LiveStatus status) {
    switch (status) {
      case LiveStatus.live:
        return 0;
      case LiveStatus.unknown:
        return 1;
      case LiveStatus.offline:
        return 2;
      case LiveStatus.banned:
        return 3;
    }
  }
}
