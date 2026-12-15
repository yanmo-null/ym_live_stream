import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ym_live_stream/core/route_path.dart';
import 'package:ym_live_stream/contract/live_models.dart';

import 'package:ym_live_stream/presentation/home_page.dart';
import 'package:ym_live_stream/presentation/live_room_page.dart';
import 'package:ym_live_stream/presentation/record_playback_page.dart';
import 'package:ym_live_stream/presentation/record_play_page.dart';
import 'package:ym_live_stream/presentation/record_series_page.dart';
import 'package:ym_live_stream/features/favorite_store.dart';















class AppRouter {
  AppRouter._();

  
  
  
  
  
  
  
  
  static final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

  
  
  
  
  
  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    
    initialLocation: RoutePath.p_home,
    routes: [
      GoRoute(
        path: RoutePath.p_home,
        builder: (context, state) => HomePage(),
      ),

      
      
      
      GoRoute(
        path: RoutePath.p_liveroom,
        builder: (context, state) {
          final args = _liveRoomArgsFromExtra(state.extra);
          if (args == null) {
            
            return HomePage();
          }
          return LiveStreamPage(args: args);
        },
      ),
      GoRoute(
        path: RoutePath.p_liveroom_deep,
        builder: (context, state) {
          final args = _liveRoomArgsFromDeepLink(state);
          if (args == null) {
            return HomePage();
          }
          return LiveStreamPage(args: args);
        },
      ),

      
      
      GoRoute(
        path: RoutePath.p_record_playback,
        builder: (context, state) {
          final users = state.extra;
          final biliUsers = users is List<FavoriteRoom> ? users : const <FavoriteRoom>[];
          return RecordPlaybackPage(biliUsers: biliUsers);
        },
      ),

      
      GoRoute(
        path: RoutePath.p_record_play,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! LiveRecordVideoInfo) {
            
            return RecordPlaybackPage(biliUsers: const <FavoriteRoom>[]);
          }
          return RecordPlayPage(record: extra);
        },
      ),

      
      GoRoute(
        path: RoutePath.p_record_series,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! RecordSeriesArgs) {
            return RecordPlaybackPage(biliUsers: const <FavoriteRoom>[]);
          }
          return RecordSeriesPage(args: extra);
        },
      ),
    ],
  );

  
  
  
  
  static LiveRoomArgs? _liveRoomArgsFromExtra(Object? extra) {
    if (extra is LiveRoomArgs) {
      return LiveRoomArgs.isValidRoomId(extra.roomId) ? extra : null;
    }
    return null;
  }

  
  
  
  
  static LiveRoomArgs? _liveRoomArgsFromDeepLink(GoRouterState state) {
    final roomId = state.pathParameters['roomId'];
    if (!LiveRoomArgs.isValidRoomId(roomId)) return null;
    final siteName = state.uri.queryParameters['site'];
    final site = LIVE_SITE_E.values.firstWhere(
      (e) => e.name == siteName,
      orElse: () => LIVE_SITE_E.LIVE_SITE_DOUYU,
    );
    return LiveRoomArgs(roomId: roomId!.trim(), site: site);
  }
}





extension LiveRoomNavigation on BuildContext {
  
  void openLiveRoom(LiveRoomArgs args) => go(RoutePath.p_liveroom, extra: args);

  
  void openLiveRoomDeep(LIVE_SITE_E site, String roomId) =>
      go('${RoutePath.p_liveroom_deep.replaceFirst(':roomId', roomId)}?site=${site.name}');
}
