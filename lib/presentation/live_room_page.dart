import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:ym_live_stream/core/route_path.dart';

import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/features/live_site_meta.dart';
import 'package:ym_live_stream/presentation/app_router.dart';

import 'controller/live_room_controller.dart';
import 'widgets/app_snackbar.dart';
import 'widgets/danmaku_overlay.dart';












class LiveStreamPage extends StatefulWidget {
  
  final LiveRoomArgs args;

  const LiveStreamPage({super.key, required this.args});

  @override
  State<LiveStreamPage> createState() => _LiveStreamPageHost();
}

class _LiveStreamPageHost extends State<LiveStreamPage> {
  late final LiveStreamController _controller;
  late final Widget _videoSurface = _LiveVideoSurface(controller: _controller);

  
  OverlayEntry? _danmakuPanelEntry;

  @override
  void initState() {
    super.initState();
    _controller = LiveStreamController(args: widget.args);
    _controller.init();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.onReady();
    });
  }

  @override
  void dispose() {
    
    _danmakuPanelEntry?.remove();
    _danmakuPanelEntry = null;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    
    
    return _LiveStreamPageView(
      key: ValueKey<String>('live_room_${widget.args.site.name}_${widget.args.roomId}'),
      args: widget.args,
      controller: _controller,
      videoSurface: _videoSurface,
      danmakuPanelEntryRef: () => _danmakuPanelEntry,
      setDanmakuPanelEntry: (entry) => _danmakuPanelEntry = entry,
    );
  }
}


class _LiveStreamPageView extends StatelessWidget {
  
  final LiveRoomArgs args;

  
  final LiveStreamController controller;
  final Widget videoSurface;

  
  final OverlayEntry? Function() danmakuPanelEntryRef;
  final void Function(OverlayEntry? entry) setDanmakuPanelEntry;

  const _LiveStreamPageView({super.key, required this.args, required this.controller, required this.videoSurface, required this.danmakuPanelEntryRef, required this.setDanmakuPanelEntry});

  static final Listenable _inactiveDanmakuUpdates = Listenable.merge(const <Listenable>[]);

  
  
  
  
  
  
  static const Key _videoAreaKey = ValueKey<String>('live-video-area');

  
  
  
  
  
  
  
  static const Key _kVideoWidgetKey = ValueKey<String>('live-video-widget');

  
  static const double _kTopBarHeight = 48;

  
  static const double _kBottomToolbarHeight = 50;

  
  static const double _kSidebarWidth = 320;

  
  static const double _kDanmakuFontSize = 15;

  
  static const double _kDanmakuRowHeight = 27;

  
  
  
  
  
  static const double _kCompactVideoAspect = 16 / 9;

  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  static bool get _isCompactWidth {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    if (view == null) return false; 
    return view.physicalSize.width / view.devicePixelRatio < 600;
  }

  
  
  
  
  
  
  
  static bool get isMobilePlatform {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  
  Widget _buildCompactBody(LiveRoomInfo info) {
    return Column(
      children: [
        
        
        LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(height: constraints.maxWidth / _kCompactVideoAspect, width: constraints.maxWidth);
          },
        ),
        
        _buildVideoBottomToolbar(),
        
        Expanded(child: _buildRightSidebar(info, fillWidth: true)),
      ],
    );
  }

  
  Widget _buildWideBody(LiveRoomInfo info) {
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              
              const Expanded(child: SizedBox.expand()),
              _buildVideoBottomToolbar(),
            ],
          ),
        ),
        _buildRightSidebar(info),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    
    
    
    
    
    
    
    return _buildScaffold(context);
  }

  Widget _buildScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      
      
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          
          
          final fs = controller.isFullscreen;
          return SafeArea(top: !fs, bottom: !fs, left: true, right: true, child: _buildBody(context));
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        
        final loading = controller.isLoading;
        final info = controller.roomInfo;
        final err = controller.loadError;

        
        

        
        
        
        
        
        
        
        
        
        
        if (info == null && (loading || err == null)) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.blueAccent),
                SizedBox(height: 16),
                Text("正在连接直播间...", style: TextStyle(color: Colors.black54)),
              ],
            ),
          );
        }

        
        
        
        
        if (info == null) {
          return Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: IconButton(icon: const Icon(Icons.arrow_back, size: 20), tooltip: '返回', onPressed: _handleBack),
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      err ?? '直播间信息获取失败',
                      style: const TextStyle(color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(onPressed: controller.reload, child: const Text('重试')),
                  ],
                ),
              ),
            ],
          );
        }

        
        
        
        
        
        final videoArea = _buildVideoPlayerArea(context, controller, info);

        
        
        
        
        
        
        
        
        
        
        
        
        
        
        final fullscreen = controller.isFullscreen || controller.isFitWindow;

        
        
        
        
        final compact = constraints.maxWidth < 600;

        return Stack(
          children: [
            
            Positioned.fill(
              child: TickerMode(
                enabled: !fullscreen,
                child: Offstage(
                  offstage: fullscreen,
                  child: Column(
                    children: [
                      _buildTopNavigationBar(info),
                      Expanded(child: compact ? _buildCompactBody(info) : _buildWideBody(info)),
                    ],
                  ),
                ),
              ),
            ),

            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            
            Positioned(
              top: fullscreen ? 0 : _kTopBarHeight,
              bottom: fullscreen ? 0 : (compact ? null : _kBottomToolbarHeight),
              height: compact && !fullscreen ? constraints.maxWidth / _kCompactVideoAspect : null,
              left: 0,
              right: fullscreen ? 0 : (compact ? 0 : _kSidebarWidth),
              child: KeyedSubtree(
                key: _videoAreaKey,
                child: videoArea,
              ),
            ),
          ],
        );
      },
    );
  }

  
  Widget _buildTopNavigationBar(LiveRoomInfo roomInfo) {
    return Container(
      
      height: _kTopBarHeight,
      
      
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.arrow_back, size: 20), tooltip: '返回', onPressed: _handleBack),
          const SizedBox(width: 8),

          
          _buildPlatformIcon(roomInfo.live_site),

          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${roomInfo.room_name ?? "未知直播间"} - ${roomInfo.owner_name ?? "未知主播"}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  
  
  
  
  
  
  void _handleBack() {
    final router = AppRouter.router;
    if (router.canPop()) {
      router.pop();
      return;
    }
    router.go(RoutePath.p_home);
  }

  
  Widget _buildPlatformIcon(LIVE_SITE_E? liveSite, {double size = 20}) {
    if (liveSite == null) {
      return Icon(Icons.live_tv, color: Colors.blueAccent, size: size);
    }

    return Image.asset(
      LiveSites.of(liveSite).iconAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      
      errorBuilder: (context, error, stackTrace) {
        return Icon(Icons.live_tv, color: Colors.blueAccent, size: size);
      },
    );
  }

  

  Widget _buildVideoPlayerArea(BuildContext context, LiveStreamController controller, LiveRoomInfo roomInfo) {
    
    
    
    
    
    
    
    
    
    return CallbackShortcuts(
      bindings: {
        
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (controller.isFullscreen) {
            controller.toggleFullscreen();
          } else if (controller.isFitWindow) {
            controller.toggleFitWindow();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: MouseRegion(
          onHover: (event) => controller.setShowControls(true),
          onExit: (event) => controller.setShowControls(false),
          
          
          
          
          
          
          
          
          
          
          
          
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: controller.onVideoTap,
            onDoubleTap: controller.onVideoDoubleTap,
            child: _buildVideoStack(context, controller),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoStack(BuildContext context, LiveStreamController controller) {
    
    
    
    
    
    return LayoutBuilder(builder: (context, constraints) => _buildVideoStackBody(context, controller));
  }

  Widget _buildVideoStackBody(BuildContext context, LiveStreamController controller) {
    return Stack(
      fit: StackFit.expand,
      children: [
        
        
        
        
        
        
        
        const SizedBox.expand(),

        
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            child: LayoutBuilder(
              builder: (context, constraints) {
                
                
                
                
                if (!controller.videoSurfaceLaidOutNotified && constraints.maxWidth > 0 && constraints.maxHeight > 0) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    controller.notifyVideoSurfaceLaidOut();
                  });
                }

                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                return videoSurface;
              },
            ),
          ),
        ),

        
        
        
        
        
        
        
        
        
        
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return ListenableBuilder(
                listenable: Listenable.merge([controller, controller.danmakuUpdates]),
                builder: (context, _) {
                  
                  
                  final visible = controller.danmakuVisible;

                  
                  final areaHeight = constraints.maxHeight * controller.danmakuAreaRatio;

                  return Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: areaHeight,
                      child: Offstage(
                        offstage: !visible,
                        child: RepaintBoundary(
                          
                          child: DanmakuOverlay(
                            active: visible,
                            messages: controller.danmakuList,
                            fontSize: controller.danmakuFontSize.toDouble(),
                            maxOnScreen: controller.danmakuMaxOnScreen,
                            flightDuration: Duration(seconds: controller.danmakuFlightSeconds),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),

        
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final buffering = controller.isBuffering;
            final playing = controller.isPlaying;
            
            
            
            
            
            final playError = playing ? null : controller.playError;
            if (!buffering && playError == null) return const SizedBox.shrink();

            return Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (buffering) const SizedBox(width: 36, height: 36, child: CircularProgressIndicator(color: Colors.white70, strokeWidth: 3)),
                      if (playError != null) ...[
                        const Icon(Icons.error_outline, color: Colors.white70, size: 36),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            playError,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            if (!controller.showControls) return const SizedBox.shrink();

            return Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: _buildControlBarContent(context, controller),
              ),
            );
          },
        ),

        
        
        
        
        
        
        
        
        
        
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            
            if (!(controller.isFullscreen || controller.isFitWindow)) {
              return const SizedBox.shrink();
            }
            if (!controller.showControls) return const SizedBox.shrink();

            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                
                
                child: SafeArea(
                  bottom: false,
                  left: true,
                  top: true,
                  child: Row(
                    children: [
                      
                      
                      
                      
                      Tooltip(
                        message: controller.isFullscreen ? '退出全屏' : '退出适配窗口',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: controller.exitImmersiveMode,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Icons.close_fullscreen, size: 22, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  Widget _buildControlBarContent(BuildContext context, LiveStreamController controller) {
    
    
    
    
    
    
    return LayoutBuilder(
      builder: (context, constraints) {
        
        
        final available = constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            
            constraints: BoxConstraints(minWidth: available),
            child: Row(
              
              
              
              
              
              
              
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => IconButton(icon: Icon(controller.isPlaying ? Icons.pause : Icons.play_arrow), onPressed: controller.togglePlay),
                    ),

                    
                    
                    
                    
                    
                    Builder(
                      builder: (buttonContext) => IconButton(
                        icon: Icon(controller.isDanmakuOn ? Icons.subtitles : Icons.subtitles_off),
                        tooltip: '弹幕设置',
                        onPressed: () => _showDanmakuSettings(buttonContext, controller),
                      ),
                    ),
                  ],
                ),

                
                const SizedBox(width: 16),

                
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    
                    _buildVolumeControl(context, controller),

                    const SizedBox(width: 8),

                    
                    _buildQualityButton(controller),

                    
                    _buildLineButton(controller),

                    
                    
                    
                    
                    
                    
                    
                    
                    
                    if (!isMobilePlatform)
                      ListenableBuilder(
                        listenable: controller,
                        builder: (context, _) => IconButton(
                          icon: Icon(controller.isFitWindow ? Icons.zoom_in_map : Icons.fit_screen),
                          tooltip: controller.isFitWindow ? '退出适配窗口' : '适配窗口',
                          onPressed: controller.toggleFitWindow,
                        ),
                      ),
                    
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => IconButton(
                        icon: Icon(controller.isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
                        tooltip: controller.isFullscreen ? '退出全屏' : '全屏',
                        onPressed: controller.toggleFullscreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  
  
  
  
  
  
  
  
  
  Widget _buildVolumeControl(BuildContext context, LiveStreamController controller) {
    final compact = _isCompactWidth;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final volume = controller.volume;
        final icon = volume <= 0
            ? Icons.volume_off
            : volume < 50
            ? Icons.volume_down
            : Icons.volume_up;

        if (compact) {
          
          return Builder(
            builder: (btnContext) =>
                IconButton(iconSize: 20, icon: Icon(icon), tooltip: '音量 ${volume.round()}', onPressed: () => _showVolumePopup(btnContext, controller)),
          );
        }

        
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(iconSize: 20, icon: Icon(icon), tooltip: volume <= 0 ? '取消静音' : '静音', onPressed: controller.toggleMute),
            SizedBox(
              width: 100,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                ),
                child: Slider(min: 0, max: 100, value: volume.clamp(0.0, 100.0), onChanged: controller.setVolume),
              ),
            ),
            SizedBox(
              width: 32,
              child: Text(
                '${volume.round()}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ],
        );
      },
    );
  }

  
  
  
  
  
  
  void _showDanmakuSettings(BuildContext buttonContext, LiveStreamController controller) {
    final buttonBox = buttonContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(buttonContext, rootOverlay: true);
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    if (buttonBox == null || !buttonBox.hasSize || overlayBox == null) return;

    
    
    final scale = _panelScale;
    final panelWidth = _kDanmakuPanelWidth > overlayBox.size.width * 0.9 ? overlayBox.size.width * 0.9 : _kDanmakuPanelWidth;
    final panelHeight = _kDanmakuPanelHeight * scale;

    final size = buttonBox.size;
    final topLeft = buttonBox.localToGlobal(Offset.zero, ancestor: overlayBox);

    var left = topLeft.dx + (size.width - panelWidth) / 2;
    if (left < 0) left = 0;
    if (left + panelWidth > overlayBox.size.width) {
      left = overlayBox.size.width - panelWidth;
    }

    
    var top = topLeft.dy - panelHeight - 6;
    if (top < 0) top = topLeft.dy + size.height + 6;
    if (top + panelHeight > overlayBox.size.height) {
      top = overlayBox.size.height - panelHeight;
    }
    if (top < 0) top = 0;

    final entry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          
          Positioned.fill(
            child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: () => _closeDanmakuPanel()),
          ),
          Positioned(
            left: left,
            top: top,
            width: panelWidth,
            height: panelHeight,
            child: _buildDanmakuSettingsBody(controller, scale: scale),
          ),
        ],
      ),
    );

    setDanmakuPanelEntry(entry);
    
    controller.setQualityMenuOpen(true);
    overlay.insert(entry);
  }

  
  void _closeDanmakuPanel() {
    final entry = danmakuPanelEntryRef();
    if (entry == null) return;
    setDanmakuPanelEntry(null);
    entry.remove();
    controller.setQualityMenuOpen(false);
  }

  
  
  
  static const double _kDanmakuPanelWidth = 268;
  static const double _kDanmakuPanelHeight = 380;

  
  
  static double get _panelScale => _isCompactWidth ? 0.8 : 1.0;

  
  Widget _buildDanmakuSettingsBody(LiveStreamController controller, {double scale = 1.0}) {
    return Material(
      
      
      color: Colors.black.withValues(alpha: 0.82),
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final on = controller.isDanmakuOn;
          
          final dim = on ? Colors.white : Colors.white38;

          return Padding(
            padding: EdgeInsets.fromLTRB(14 * scale, 10 * scale, 14 * scale, 12 * scale),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                SizedBox(
                  height: 36 * scale,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '滚动弹幕',
                          style: TextStyle(fontSize: 13 * scale, color: dim),
                        ),
                      ),
                      SizedBox(
                        height: 28 * scale,
                        child: Transform.scale(
                          scale: _isCompactWidth ? 0.66 : 0.75,
                          child: Switch(value: on, onChanged: (_) => controller.toggleDanmaku(), activeTrackColor: const Color(0xFF3D7EFF)),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, color: Colors.white24),

                
                _buildDanmakuSliderRow(
                  label: '显示范围',
                  valueText: LiveStreamController.danmakuAreaLabel(controller.danmakuAreaRatio),
                  enabled: on,
                  scale: scale,
                  
                  min: 0,
                  max: (LiveStreamController.kDanmakuAreaOptions.length - 1).toDouble(),
                  divisions: LiveStreamController.kDanmakuAreaOptions.length - 1,
                  value: LiveStreamController.kDanmakuAreaOptions
                      .indexWhere((r) => (r - controller.danmakuAreaRatio).abs() < 0.01)
                      .clamp(0, LiveStreamController.kDanmakuAreaOptions.length - 1)
                      .toDouble(),
                  ticks: [for (final r in LiveStreamController.kDanmakuAreaOptions) LiveStreamController.danmakuAreaLabel(r)],
                  onChanged: (v) {
                    final idx = v.round().clamp(0, LiveStreamController.kDanmakuAreaOptions.length - 1);
                    controller.danmakuAreaRatio = LiveStreamController.kDanmakuAreaOptions[idx];
                  },
                ),

                
                _buildDanmakuSliderRow(
                  label: '字体大小',
                  valueText: controller.danmakuFontSize.toString(),
                  enabled: on,
                  scale: scale,
                  min: LiveStreamController.kDanmakuFontSizeMin.toDouble(),
                  max: LiveStreamController.kDanmakuFontSizeMax.toDouble(),
                  
                  divisions: LiveStreamController.kDanmakuFontSizeMax - LiveStreamController.kDanmakuFontSizeMin,
                  value: controller.danmakuFontSize.toDouble(),
                  ticks: ['${LiveStreamController.kDanmakuFontSizeMin}', '${LiveStreamController.kDanmakuFontSizeMax}'],
                  onChanged: (v) {
                    controller.danmakuFontSize = v.round().clamp(LiveStreamController.kDanmakuFontSizeMin, LiveStreamController.kDanmakuFontSizeMax);
                  },
                ),

                
                _buildDanmakuSliderRow(
                  label: '同屏条数',
                  valueText: controller.danmakuMaxOnScreen.toString(),
                  enabled: on,
                  scale: scale,
                  min: LiveStreamController.kDanmakuMaxOnScreenMin.toDouble(),
                  max: LiveStreamController.kDanmakuMaxOnScreenMax.toDouble(),
                  divisions: LiveStreamController.kDanmakuMaxOnScreenMax - LiveStreamController.kDanmakuMaxOnScreenMin,
                  value: controller.danmakuMaxOnScreen.toDouble(),
                  ticks: ['${LiveStreamController.kDanmakuMaxOnScreenMin}', '${LiveStreamController.kDanmakuMaxOnScreenMax}'],
                  onChanged: (v) {
                    controller.danmakuMaxOnScreen = v.round().clamp(LiveStreamController.kDanmakuMaxOnScreenMin, LiveStreamController.kDanmakuMaxOnScreenMax);
                  },
                ),

                
                _buildDanmakuSliderRow(
                  label: '滚动速度',
                  
                  valueText: '${controller.danmakuFlightSeconds}s',
                  enabled: on,
                  scale: scale,
                  min: LiveStreamController.kDanmakuFlightSecondsMin.toDouble(),
                  max: LiveStreamController.kDanmakuFlightSecondsMax.toDouble(),
                  divisions: LiveStreamController.kDanmakuFlightSecondsMax - LiveStreamController.kDanmakuFlightSecondsMin,
                  value: controller.danmakuFlightSeconds.toDouble(),
                  
                  ticks: ['快', '慢'],
                  onChanged: (v) {
                    controller.danmakuFlightSeconds = v.round().clamp(
                      LiveStreamController.kDanmakuFlightSecondsMin,
                      LiveStreamController.kDanmakuFlightSecondsMax,
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  
  
  
  
  
  Widget _buildDanmakuSliderRow({
    required String label,
    required String valueText,
    required bool enabled,
    required double min,
    required double max,
    required int divisions,
    required double value,
    required List<String> ticks,
    required ValueChanged<double> onChanged,
    double scale = 1.0,
  }) {
    final labelColor = enabled ? Colors.white : Colors.white38;

    return SizedBox(
      height: 78 * scale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 20 * scale,
            child: Row(
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12 * scale, color: labelColor),
                ),
                const Spacer(),
                Text(
                  valueText,
                  style: TextStyle(fontSize: 12 * scale, color: enabled ? const Color(0xFF8FC0FF) : Colors.white38, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40 * scale,
            child: SliderTheme(
              
              
              data: SliderThemeData(
                trackHeight: 3,
                activeTrackColor: enabled ? const Color(0xFF3D7EFF) : Colors.white24,
                inactiveTrackColor: Colors.white24,
                thumbColor: enabled ? const Color(0xFF3D7EFF) : Colors.white38,
                thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7 * scale),
                overlayShape: RoundSliderOverlayShape(overlayRadius: 14 * scale),
                activeTickMarkColor: Colors.transparent,
                inactiveTickMarkColor: Colors.transparent,
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                divisions: divisions,
                
                onChanged: enabled ? onChanged : null,
              ),
            ),
          ),
          SizedBox(
            height: 16 * scale,
            
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final t in ticks)
                  Text(
                    t,
                    style: TextStyle(fontSize: 10 * scale, color: enabled ? Colors.white54 : Colors.white24),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  
  
  
  
  
  
  Future<void> _showVolumePopup(BuildContext buttonContext, LiveStreamController controller) async {
    final buttonBox = buttonContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(buttonContext, rootOverlay: true).context.findRenderObject() as RenderBox?;
    if (buttonBox == null || !buttonBox.hasSize || overlay == null) return;

    const popupWidth = 64.0;
    const popupHeight = 200.0;
    const gap = 6.0;

    final size = buttonBox.size;
    final topLeft = buttonBox.localToGlobal(Offset.zero, ancestor: overlay);

    
    var left = topLeft.dx + (size.width - popupWidth) / 2;
    
    if (left < 0) left = 0;
    if (left + popupWidth > overlay.size.width) left = overlay.size.width - popupWidth;

    var bottom = topLeft.dy - gap;
    
    if (bottom - popupHeight < 0) {
      bottom = topLeft.dy + size.height + gap + popupHeight;
    }
    if (bottom > overlay.size.height) bottom = overlay.size.height - gap;

    
    controller.setQualityMenuOpen(true);
    try {
      await showMenu<void>(
        context: buttonContext,
        position: RelativeRect.fromLTRB(left, bottom - popupHeight, overlay.size.width - left - popupWidth, overlay.size.height - bottom),
        constraints: BoxConstraints.tightFor(width: popupWidth, height: popupHeight),
        color: Colors.white,
        items: [
          PopupMenuItem<void>(
            
            enabled: false,
            height: popupHeight,
            padding: EdgeInsets.zero,
            child: _buildVolumePopupBody(controller),
          ),
        ],
      );
    } finally {
      controller.setQualityMenuOpen(false);
    }
  }

  
  
  
  
  
  
  
  
  
  
  Widget _buildVolumePopupBody(LiveStreamController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final volume = controller.volume;

        
        
        const textHeight = 16.0;
        const sliderHeight = 140.0;
        const buttonHeight = 32.0;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: textHeight,
              child: Center(
                child: Text('${volume.round()}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
              ),
            ),
            const SizedBox(height: 4),

            
            
            
            SizedBox(
              height: sliderHeight,
              child: RotatedBox(
                quarterTurns: -1,
                child: SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                    activeTrackColor: const Color(0xFF3D7EFF),
                    inactiveTrackColor: const Color(0xFFDDDDDD),
                  ),
                  child: Slider(min: 0, max: 100, value: volume.clamp(0.0, 100.0), onChanged: controller.setVolume),
                ),
              ),
            ),

            const SizedBox(height: 4),

            
            SizedBox(
              height: buttonHeight,
              child: IconButton(
                iconSize: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(volume <= 0 ? Icons.volume_off : Icons.volume_up, color: const Color(0xFF666666)),
                onPressed: controller.toggleMute,
              ),
            ),
          ],
        );
      },
    );
  }

  
  
  
  
  static const double _kQualityItemHeight = 26;

  
  static const double _kQualityMenuGap = 2;

  
  Widget _buildQualityButton(LiveStreamController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final qualities = controller.availableQualities;
        final current = controller.currentQuality;
        final switching = controller.isSwitchingQuality;

        final label = current == null ? '画质' : controller.qualityName(current);

        
        if (qualities.isEmpty) {
          return TextButton(
            onPressed: null,
            child: Text(label, style: const TextStyle(color: Colors.white54)),
          );
        }

        
        return Builder(
          builder: (buttonContext) => InkWell(
            onTap: switching
                ? null
                : () => _showAnchoredMenu<LIVE_VIDEO_QUALITY>(
                    buttonContext: buttonContext,
                    controller: controller,
                    options: qualities,
                    current: current,
                    labelOf: controller.qualityName,
                    onSelected: controller.switchQuality,
                  ),
            child: _buildControlBarButton(icon: switching ? null : Icons.high_quality, label: label, busy: switching),
          ),
        );
      },
    );
  }

  
  Widget _buildLineButton(LiveStreamController controller) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final lines = controller.availableLines;
        final current = controller.currentLine;
        final switching = controller.isSwitchingQuality;

        final label = lines.isEmpty ? '线路' : controller.lineName(current);

        
        if (lines.length <= 1) {
          return TextButton(
            onPressed: null,
            child: Text(label, style: const TextStyle(color: Colors.white54)),
          );
        }

        
        
        
        return Builder(
          builder: (buttonContext) => InkWell(
            onTap: switching
                ? null
                : () => _showAnchoredMenu<int>(
                    buttonContext: buttonContext,
                    controller: controller,
                    options: List<int>.generate(lines.length, (i) => i),
                    current: current,
                    labelOf: controller.lineName,
                    onSelected: controller.switchLine,
                  ),
            child: _buildControlBarButton(icon: switching ? null : Icons.swap_horiz, label: label, busy: switching),
          ),
        );
      },
    );
  }

  
  Widget _buildControlBarButton({required IconData? icon, required String label, required bool busy}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          else if (icon != null)
            Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  
  
  
  
  
  
  Future<void> _showAnchoredMenu<T>({
    required BuildContext buttonContext,
    required LiveStreamController controller,
    required List<T> options,
    required T? current,
    required String Function(T option) labelOf,
    required Future<void> Function(T option) onSelected,
  }) async {
    final buttonBox = buttonContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(buttonContext, rootOverlay: true).context.findRenderObject() as RenderBox?;
    if (buttonBox == null || !buttonBox.hasSize || overlay == null) return;

    final size = buttonBox.size;
    final topLeft = buttonBox.localToGlobal(Offset.zero, ancestor: overlay);

    
    final menuHeight = options.length * _kQualityItemHeight;
    
    var menuBottom = topLeft.dy - _kQualityMenuGap;
    if (menuBottom - menuHeight < 0) {
      menuBottom = topLeft.dy + size.height + _kQualityMenuGap + menuHeight;
    }
    
    if (menuBottom > overlay.size.height) {
      menuBottom = overlay.size.height - _kQualityMenuGap;
    }

    
    
    controller.setQualityMenuOpen(true);
    T? selected;
    try {
      selected = await showMenu<T>(
        context: buttonContext,
        position: RelativeRect.fromLTRB(topLeft.dx, menuBottom - menuHeight, overlay.size.width - topLeft.dx - size.width, overlay.size.height - menuBottom),
        
        constraints: BoxConstraints.tightFor(width: size.width),
        
        color: Colors.black.withValues(alpha: 0.82),
        
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        
        items: options
            .map(
              (option) => PopupMenuItem<T>(
                value: option,
                height: _kQualityItemHeight,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  height: _kQualityItemHeight,
                  child: Center(
                    child: Text(
                      labelOf(option),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        
                        color: option == current ? const Color(0xFF6FA8FF) : Colors.white,
                        fontWeight: option == current ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      );
    } finally {
      
      controller.setQualityMenuOpen(false);
    }

    if (selected != null) {
      await onSelected(selected);
    }
  }

  
  Widget _buildVideoBottomToolbar() {
    final compact = _isCompactWidth;
    
    final barHeight = compact ? 48.0 : _kBottomToolbarHeight;
    final gap = compact ? 20.0 : 16.0;

    return Container(
      height: barHeight,
      
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      
      padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
      
      
      
      
      
      
      
      
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: available),
              child: Row(
                
                crossAxisAlignment: CrossAxisAlignment.center,
                
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildFavoriteAction(),
                      SizedBox(width: gap),
                      
                      _buildSpecialFollowAction(),
                      SizedBox(width: gap),
                      _buildBottomActionItem(Icons.refresh, '刷新', () => controller.refreshStream()),
                    ],
                  ),
                  
                  const SizedBox(width: 16),
                  _buildBottomActionItem(Icons.link, '直链', () => _handleCopyStreamUrl()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  
  
  Widget _buildFavoriteAction() {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final favorited = controller.isFavorited;
        return _buildBottomActionItem(
          favorited ? Icons.favorite : Icons.favorite_border,
          favorited ? '已关注' : '关注',
          () => controller.toggleFavorite(),
          color: favorited ? const Color(0xFFE53935) : null,
        );
      },
    );
  }

  
  
  
  
  Widget _buildSpecialFollowAction() {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final special = controller.isSpecialFollowed;
        return _buildBottomActionItem(
          special ? Icons.star : Icons.star_border,
          special ? '已特别关注' : '特别关注',
          () => controller.toggleSpecialFollow(),
          color: special ? const Color(0xFFFFA000) : null,
        );
      },
    );
  }

  Widget _buildBottomActionItem(IconData icon, String label, VoidCallback onTap, {Color? color}) {
    final compact = _isCompactWidth;
    
    
    final iconSize = compact ? 18.0 : 14.0;
    final fontSize = compact ? 13.0 : 12.0;

    return InkWell(
      onTap: onTap,
      
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 0, vertical: compact ? 6 : 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            
            Icon(icon, size: iconSize, color: color ?? Colors.black87),
            SizedBox(width: compact ? 6 : 4),
            Text(
              label,
              style: TextStyle(fontSize: fontSize, color: color ?? Colors.black87),
            ),
          ],
        ),
      ),
    );
  }

  
  
  
  
  
  Future<void> _handleCopyStreamUrl() async {
    final url = controller.get_clarity_vido_play_url();

    if (url.isEmpty) {
      AppSnackbar.show('直链', '暂时取不到播放地址（可能还在加载，或当前清晰度没有可用线路）');
      return;
    }

    try {
      await Clipboard.setData(ClipboardData(text: url));
      AppSnackbar.show('已复制', url.length > 44 ? '${url.substring(0, 44)}…' : url);
    } catch (_) {
      
      AppSnackbar.show('复制链接失败', '系统剪贴板不可用，请稍后重试');
    }
  }

  
  
  
  
  Widget _buildRightSidebar(LiveRoomInfo roomInfo, {bool fillWidth = false}) {
    return Container(
      
      width: fillWidth ? double.infinity : _kSidebarWidth,
      
      
      
      
      
      
      
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/background/danmaku_background.jpg'),
          
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.82)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.pinkAccent,
                    backgroundImage: roomInfo.owner_profile_url != null ? NetworkImage(roomInfo.owner_profile_url!) : null,
                    child: roomInfo.owner_profile_url == null ? const Icon(Icons.person, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        
                        Text(
                          roomInfo.owner_name ?? '未知主播',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 4),

                        
                        Row(
                          children: [
                            _buildPlatformIcon(roomInfo.live_site, size: 14),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                roomInfo.live_site == null ? '未知平台' : LiveSites.of(roomInfo.live_site!).displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.black45),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.local_fire_department, size: 12, color: Colors.orange),
                            const Text('1', style: TextStyle(fontSize: 12, color: Colors.black45)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            
            Container(
              decoration: const BoxDecoration(
                
                border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
              ),
              child: Row(children: [_buildTabItem('互动', true), _buildTabItem('醒目留言(3)', false), _buildTabItem('设置与屏蔽', false)]),
            ),

            
            Expanded(child: _buildDanmakuList()),
          ],
        ),
      ),
    );
  }

  
  
  
  
  Widget _buildDanmakuList() {
    final active = !controller.isFullscreen && !controller.isFitWindow;
    return ListenableBuilder(
      listenable: active ? controller.danmakuUpdates : _inactiveDanmakuUpdates,
      builder: (context, _) {
        final list = controller.danmakuList;
        final status = controller.danmakuStatus;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            
            
            if (status.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: Row(
                  children: [
                    Icon(
                      controller.danmakuConnected ? Icons.cloud_done : Icons.cloud_queue,
                      size: 13,
                      color: controller.danmakuConnected ? Colors.greenAccent : Colors.amber,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        status,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: Colors.black45),
                      ),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: list.isEmpty
                  ? const Center(
                      
                      child: Text('暂无弹幕', style: TextStyle(fontSize: 12, color: Colors.black38)),
                    )
                  
                  
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      itemCount: list.length,
                      
                      itemExtent: _kDanmakuRowHeight,
                      itemBuilder: (context, index) {
                        final msg = list[list.length - 1 - index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: RichText(
                            
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              
                              style: const TextStyle(fontSize: _kDanmakuFontSize, color: Colors.black87),
                              children: [
                                TextSpan(
                                  text: '${msg.nickname}: ',
                                  style: TextStyle(color: Colors.blue[700]),
                                ),
                                TextSpan(text: msg.content),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabItem(String title, bool isActive) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: isActive ? Colors.blueAccent : Colors.transparent, width: 2)),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            
            color: isActive ? Colors.blueAccent : Colors.black87,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}



class _LiveVideoSurface extends StatelessWidget {
  const _LiveVideoSurface({required this.controller});

  final LiveStreamController controller;

  @override
  Widget build(BuildContext context) {
    final mobile = _LiveStreamPageView.isMobilePlatform;
    return RepaintBoundary(
      child: Video(
        key: _LiveStreamPageView._kVideoWidgetKey,
        controller: controller.videoController,
        fit: BoxFit.contain,
        controls: null,
        wakelock: false,
        
        
        pauseUponEnteringBackgroundMode: mobile,
        resumeUponEnteringForegroundMode: mobile,
      ),
    );
  }
}
