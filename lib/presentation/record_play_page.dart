import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/core/route_path.dart';
import 'package:ym_live_stream/features/bilibili/bilibili_record_broadcast.dart';
import 'package:ym_live_stream/core/platform_support.dart';
import 'package:ym_live_stream/features/danmaku_message.dart';
import 'package:ym_live_stream/presentation/controller/record_playback_controller.dart';
import 'package:ym_live_stream/presentation/widgets/danmaku_overlay.dart';









class RecordPlayPage extends StatefulWidget {
  
  final LiveRecordVideoInfo record;

  const RecordPlayPage({super.key, required this.record});

  @override
  State<RecordPlayPage> createState() => _RecordPlayPageState();
}

class _RecordPlayPageState extends State<RecordPlayPage> {
  final BilibiliRecordBroadcast _api = BilibiliRecordBroadcast();

  late final Player _player = Player(
    configuration: const PlayerConfiguration(logLevel: MPVLogLevel.error, bufferSize: 16 * 1024 * 1024),
  );
  late final VideoController _videoController = VideoController(
    _player,
    configuration: VideoControllerConfiguration(hwdec: 'auto-safe', enableHardwareAcceleration: true),
  );
  late final RecordPlaybackController _playback = RecordPlaybackController(_player);

  
  bool _loading = true;
  String? _error;
  LiveRecordVideoDetail? _detail;

  
  bool _disposed = false;

  
  int? _currentCid;
  int _currentPageId = 1;

  
  int? _currentQuality;

  
  
  final List<LiveRecordVideoInfo> _seriesVideos = [];

  
  int _seriesPageMin = 0;
  int _seriesPageMax = 0;

  
  int _seriesTotal = 0;
  bool _seriesLoading = false;

  
  bool _seriesDidFocusCurrent = false;

  
  final ScrollController _seriesScroll = ScrollController();

  
  bool _seriesAtTop = true;
  bool _seriesAtBottom = false;

  
  bool _isFullscreen = false;
  bool _isFitWindow = false;
  bool _isTogglingFullscreen = false;
  bool _showControls = true;
  Timer? _hideControlsTimer;
  static const Duration _kControlsAutoHideDelay = Duration(seconds: 4);

  bool _isPlaying = false;
  double _volume = 100;
  bool _isBuffering = false;

  
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  bool _isSeeking = false;
  double? _seekPositionMs;
  int _seekRequestId = 0;
  int _sourceGeneration = 0;

  
  double? _dragPositionMs;

  
  double? _hoverPositionMs;

  
  
  bool _danmakuEnabled = true;

  
  int? _danmakuCid;

  
  int? _danmakuAid;

  
  final Set<int> _danmakuSegmentsLoaded = <int>{};

  
  final List<BilibiliVideoDanmaku> _danmakuStack = <BilibiliVideoDanmaku>[];

  
  final List<DanmakuMessage> _activeDanmaku = <DanmakuMessage>[];

  
  Timer? _danmakuTickTimer;

  
  static const int _kDanmakuSegmentMs = 360 * 1000;
  static const double _kDanmakuAreaRatio = 0.25; 

  StreamSubscription<bool>? _playingSub;
  StreamSubscription<bool>? _bufferingSub;
  StreamSubscription<String>? _errorSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  @override
  void initState() {
    super.initState();
    _bindPlayer();
    _seriesScroll.addListener(_onSeriesScroll);
    
    _danmakuTickTimer = Timer.periodic(const Duration(milliseconds: 500), (_) => _onDanmakuTick());
    _load();
    
    unawaited(_loadSeriesPage(forward: true));
  }

  void _bindPlayer() {
    _player.setVolume(_volume);
    _playingSub = _player.stream.playing.listen((v) {
      if (mounted) setState(() => _isPlaying = v);
    });
    _bufferingSub = _player.stream.buffering.listen((v) {
      if (mounted) setState(() => _isBuffering = v);
    });
    _errorSub = _player.stream.error.listen((e) => debugPrint('[RecordPlay] 播放器错误: $e'));
    
    _positionSub = _player.stream.position.listen((p) {
      if (mounted && !_loading && !_isSeeking && _dragPositionMs == null) {
        setState(() => _position = p);
      }
    });
    _durationSub = _player.stream.duration.listen((d) {
      if (mounted && d > Duration.zero) setState(() => _duration = d);
    });
  }

  Future<void> _load() async {
    if (!mounted || _disposed || _isSeeking) return;
    final generation = ++_sourceGeneration;
    _playback.invalidate();
    setState(() {
      _loading = true;
      _error = null;
      _dragPositionMs = null;
      _seekPositionMs = null;
    });
    try {
      final detail = await _api.get_bilibili_page_detail(widget.record.bvid);
      if (!mounted || generation != _sourceGeneration) return;
      setState(() {
        _detail = detail;
        
        final pages = detail.p_video_list;
        if (pages != null && pages.isNotEmpty) {
          final firstPage = pages.keys.reduce((a, b) => a < b ? a : b);
          _currentPageId = firstPage;
          _currentCid = pages[firstPage]?.cid;
        }
        _currentQuality = _pickBestQuality(detail.video_list);
      });
      await _openCurrent(generation: generation);
    } catch (e) {
      if (!mounted || generation != _sourceGeneration) return;
      setState(() {
        _error = '获取录播详情失败：$e';
      });
    } finally {
      if (mounted && generation == _sourceGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  
  int? _pickBestQuality(Map<int, LiveVideoInfo> list) {
    if (list.isEmpty) return null;
    final keys = list.keys.toList()..sort((a, b) => b.compareTo(a));
    return keys.first;
  }

  
  LiveAudioInfo? _pickAudio(Map<int, LiveAudioInfo> list) {
    if (list.isEmpty) return null;
    final items = list.values.toList()..sort((a, b) => b.band_width.compareTo(a.band_width));
    return items.first;
  }

  
  void _setShowControls(bool show) {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = null;
    if (!mounted) return;
    setState(() => _showControls = show);
    if (show) {
      _hideControlsTimer = Timer(_kControlsAutoHideDelay, () {
        if (mounted) setState(() => _showControls = false);
      });
    }
  }

  
  void _togglePlayPause() {
    if (_loading || _isSeeking) return;
    unawaited(_player.playOrPause());
  }

  
  void _seekRelative(Duration delta) {
    if (_loading || _isSeeking || !_playback.isReady) return;
    final totalMs = _duration.inMilliseconds;
    if (totalMs <= 0) return;
    final targetMs = (_position.inMilliseconds + delta.inMilliseconds).clamp(0, totalMs).toInt();
    unawaited(_seekTo(Duration(milliseconds: targetMs)));
  }

  
  Future<void> _toggleFullscreen() async {
    if (_isTogglingFullscreen) return;
    _isTogglingFullscreen = true;
    try {
      final next = !_isFullscreen;
      
      
      setState(() {
        _isFullscreen = next;
        if (next) _isFitWindow = false;
      });
      if (PlatformSupport.isDesktop) {
        
        await _setWindowFullscreen(next);
      }
      await WakelockPlus.toggle(enable: next);
    } finally {
      
      _isTogglingFullscreen = false;
    }
  }

  void _toggleFitWindow() {
    setState(() {
      _isFitWindow = !_isFitWindow;
      if (_isFitWindow) _isFullscreen = false;
      _showControls = true;
    });
  }

  Future<void> _setWindowFullscreen(bool full) async {
    if (!PlatformSupport.supportsWindowManager) return;
    try {
      
      await windowManager.setFullScreen(full).timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('[RecordPlay] 设置窗口全屏失败/超时: $e');
    }
  }

  
  Future<void> _switchPage(int pageId) async {
    if (_loading || _isSeeking || _disposed) return;
    final pages = _detail?.p_video_list;
    final page = pages?[pageId];
    final detail = _detail;
    if (page == null || detail == null) return;
    if (pageId == _currentPageId && _playback.isReady) return;
    final generation = ++_sourceGeneration;
    final play = _isPlaying;
    _playback.invalidate();
    setState(() {
      _currentPageId = pageId;
      _currentCid = page.cid;
      _loading = true;
      _error = null;
      _dragPositionMs = null;
    });
    
    try {
      await _openByCid(detail, page.cid, generation: generation, play: play);
    } finally {
      if (mounted && generation == _sourceGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  
  
  
  
  
  Future<void> _openByCid(LiveRecordVideoDetail detail, int cid, {required int generation, required bool play, Duration startFrom = Duration.zero}) async {
    
    
    final qn = _currentQuality ?? 80;
    try {
      final (videoMap, audioMap) = await _api.get_bilibili_specify_api_page_detail(detail.aid, widget.record.bvid, cid, qn: qn);
      if (!mounted || generation != _sourceGeneration || cid != _currentCid) {
        return;
      }
      
      
      setState(() {
        for (final entry in videoMap.entries) {
          detail.video_list[entry.key] = entry.value;
        }
        
        if (audioMap.isNotEmpty) detail.audio_list = audioMap;
        _error = null;
      });
      await _openCurrent(generation: generation, startFrom: startFrom, play: play);
    } catch (e) {
      if (!mounted || generation != _sourceGeneration) return;
      setState(() => _error = '切分P失败：$e');
    }
  }

  
  
  
  Future<void> _openCurrent({required int generation, Duration startFrom = Duration.zero, bool play = true}) async {
    final detail = _detail;
    if (detail == null) return;

    
    unawaited(_ensureDanmakuForCurrentCid());

    
    final audioInfo = _pickAudio(detail.audio_list);
    final audioUrls = audioInfo == null ? <String>[] : audioInfo.audio_url.where((url) => url.isNotEmpty).toSet().toList();
    final availableAudio = audioUrls.isEmpty ? <String?>[null] : audioUrls;

    final start = _currentQuality;
    final qualities = detail.video_list.keys.toList()
      ..sort((a, b) => (detail.video_list[b]?.bit_quality ?? 0).compareTo(detail.video_list[a]?.bit_quality ?? 0));
    final ordered = <int>[];
    if (start != null && detail.video_list.containsKey(start)) {
      ordered.add(start);
    }
    for (final q in qualities) {
      if (q != start) ordered.add(q);
    }

    final candidates = <_PlayCandidate>[];
    for (final q in ordered) {
      final info = detail.video_list[q];
      if (info == null) continue;
      for (final url in info.video_url) {
        if (url.isEmpty) continue;
        
        
        for (final audioUrl in availableAudio) {
          candidates.add(_PlayCandidate(quality: q, videoUrl: url, audioUrl: audioUrl));
        }
      }
    }

    await _tryPlayCandidates(candidates, generation: generation, startFrom: startFrom, play: play);
  }

  
  Future<void> _tryPlayCandidates(List<_PlayCandidate> candidates, {required int generation, Duration startFrom = Duration.zero, bool play = true}) async {
    if (!mounted || generation != _sourceGeneration) return;
    if (candidates.isEmpty) {
      setState(() => _error = '没有可用的视频流');
      return;
    }
    for (var i = 0; i < candidates.length; i++) {
      if (_disposed || generation != _sourceGeneration) return;
      final c = candidates[i];
      final ok = await _openAndWait(c.videoUrl, c.audioUrl, startFrom: startFrom, play: play);
      if (_disposed || generation != _sourceGeneration) return;
      if (ok) {
        
        if (mounted) {
          setState(() {
            _error = null;
            _currentQuality = c.quality;
            _position = _player.state.position;
            _duration = _player.state.duration;
          });
        }
        return;
      }
      debugPrint('[RecordPlay] 线路失败：quality=${c.quality} error=${_playback.error}');
    }
    if (mounted) setState(() => _error = '所有清晰度/线路都无法播放');
  }

  
  Future<bool> _openAndWait(String videoUrl, String? audioUrl, {Duration startFrom = Duration.zero, bool play = true}) {
    if (_disposed) return Future<bool>.value(false);
    return _playback.open(videoUrl, audioUrl: audioUrl, headers: _api.video_stream_http_header, start: startFrom, play: play);
  }

  

  
  int _segmentOf(int posMs) => (posMs < 0 ? 0 : posMs) ~/ _kDanmakuSegmentMs + 1;

  
  Future<void> _ensureDanmakuForCurrentCid() async {
    if (!mounted || _disposed) return;
    final cid = _currentCid;
    final aid = _detail?.aid;
    if (cid == null || aid == null) return;
    if (_danmakuCid == cid) return; 
    _danmakuCid = cid;
    _danmakuAid = aid;
    _resetDanmakuState();
    if (_danmakuEnabled) {
      await _loadDanmakuSegmentForPosition(_position);
    }
  }

  
  void _resetDanmakuState() {
    _danmakuStack.clear();
    _danmakuSegmentsLoaded.clear();
    if (mounted) {
      setState(() => _activeDanmaku.clear());
    } else {
      _activeDanmaku.clear();
    }
  }

  
  Future<void> _loadDanmakuSegmentForPosition(Duration pos) async {
    final cid = _danmakuCid;
    final aid = _danmakuAid;
    if (cid == null || aid == null) return;
    final seg = _segmentOf(pos.inMilliseconds);
    if (_danmakuSegmentsLoaded.contains(seg)) return;
    _danmakuSegmentsLoaded.add(seg); 
    try {
      final list = await _api.get_bilibili_record_danmaku(cid, aid, segmentIndex: seg);
      if (!mounted || _disposed || _danmakuCid != cid) return;
      _danmakuStack.addAll(list);
      
      _danmakuStack.sort((a, b) => b.progress.compareTo(a.progress));
    } catch (e) {
      _danmakuSegmentsLoaded.remove(seg); 
      debugPrint('[RecordPlay] 拉弹幕分段 $seg 失败: $e');
    }
  }

  
  void _onDanmakuTick() {
    if (!mounted || _disposed || !_danmakuEnabled) return;
    if (!_isPlaying || _isSeeking || _loading) return;
    final posMs = _position.inMilliseconds;
    final seg = _segmentOf(posMs);
    if (!_danmakuSegmentsLoaded.contains(seg)) {
      unawaited(_loadDanmakuSegmentForPosition(_position));
    }
    var popped = false;
    while (_danmakuStack.isNotEmpty && _danmakuStack.last.progress <= posMs) {
      final d = _danmakuStack.removeLast();
      _activeDanmaku.add(DanmakuMessage(nickname: '', content: d.content, site: LIVE_SITE_E.LIVE_SITE_BILIBILI));
      popped = true;
    }
    if (popped) {
      
      if (_activeDanmaku.length > 400) {
        _activeDanmaku.removeRange(0, _activeDanmaku.length - 300);
      }
      setState(() {});
    }
  }

  
  Future<void> _reloadDanmakuAt(Duration target) async {
    if (_danmakuCid == null) return;
    _resetDanmakuState();
    if (_danmakuEnabled) await _loadDanmakuSegmentForPosition(target);
  }

  @override
  void dispose() {
    _disposed = true;
    _sourceGeneration++;
    _hideControlsTimer?.cancel();
    _playingSub?.cancel();
    _bufferingSub?.cancel();
    _errorSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _danmakuTickTimer?.cancel();
    _danmakuTickTimer = null;
    _seriesScroll.removeListener(_onSeriesScroll);
    _seriesScroll.dispose();
    
    if (_isFullscreen && PlatformSupport.supportsWindowManager) {
      _isFullscreen = false;
      unawaited(windowManager.setFullScreen(false).catchError((_) {}));
    }
    unawaited(WakelockPlus.disable());
    unawaited(_playback.dispose().whenComplete(_player.dispose));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(top: !_isFullscreen, bottom: !_isFullscreen, left: true, right: true, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_error != null && _detail == null) {
      return _buildErrorView();
    }
    final fullscreen = _isFullscreen || _isFitWindow;
    final compact = MediaQuery.sizeOf(context).width < 600;

    return Stack(
      children: [
        
        Positioned.fill(
          child: Offstage(
            offstage: fullscreen,
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(child: compact ? _buildCompactBody() : _buildWideBody()),
              ],
            ),
          ),
        ),

        
        Positioned(
          top: fullscreen ? 0 : _kTopBarHeight,
          bottom: fullscreen ? 0 : (compact ? null : _kBottomBarHeight),
          left: 0,
          right: fullscreen ? 0 : (compact ? 0 : _kSidebarWidth),
          child: _buildVideoArea(compact && !fullscreen),
        ),

        
        if (fullscreen && _showControls)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            
            
            child: MouseRegion(
              onEnter: (_) => _cancelHideControls(),
              onHover: (_) => _cancelHideControls(),
              child: SafeArea(
                bottom: false,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, size: 22, color: Colors.white),
                        tooltip: '退出全屏',
                        onPressed: _exitImmersive,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _exitImmersive() {
    if (_isFullscreen) {
      _toggleFullscreen();
    } else if (_isFitWindow) {
      _toggleFitWindow();
    }
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _load, child: const Text('重试')),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('返回', style: TextStyle(color: Colors.white54)),
            ),
          ],
        ),
      ),
    );
  }

  
  static const double _kTopBarHeight = 48;
  static const double _kBottomBarHeight = 0; 
  static const double _kSidebarWidth = 320;

  Widget _buildTopBar() {
    return Container(
      height: _kTopBarHeight,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.arrow_back, size: 20), tooltip: '返回', onPressed: () => Navigator.of(context).maybePop()),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _detail?.title ?? '录播',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactBody() {
    return Column(
      children: [
        
        AspectRatio(aspectRatio: 16 / 9, child: const SizedBox.expand()),
        Expanded(child: _buildSidebar(fillWidth: true)),
      ],
    );
  }

  Widget _buildWideBody() {
    return Row(
      children: [
        const Expanded(child: SizedBox.expand()),
        SizedBox(width: _kSidebarWidth, child: _buildSidebar()),
      ],
    );
  }

  
  Widget _buildVideoArea(bool applyAspect) {
    Widget video = MouseRegion(
      onHover: (_) => _setShowControls(true),
      
      
      
      
      onExit: (_) => _scheduleHideControls(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        
        
        
        
        onTap: () {
          _togglePlayPause();
          _setShowControls(true);
        },
        onDoubleTap: () {
          if (_isTogglingFullscreen) return;
          if (_isFullscreen || _isFitWindow) _exitImmersive();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            const SizedBox.expand(),
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black,
                child: RepaintBoundary(
                  child: Video(
                    key: const ValueKey('record-video'),
                    controller: _videoController,
                    fit: BoxFit.contain,
                    controls: (s) => const SizedBox.shrink(),
                    wakelock: false,
                  ),
                ),
              ),
            ),
            
            if (_loading || _isSeeking || _isBuffering)
              const Positioned.fill(
                child: IgnorePointer(
                  child: Center(child: CircularProgressIndicator(color: Colors.white70)),
                ),
              ),
            
            if (_error != null && _detail != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.black54,
                      child: Text(_error!, style: const TextStyle(color: Colors.white70)),
                    ),
                  ),
                ),
              ),
            
            if (_danmakuEnabled)
              Positioned.fill(
                child: IgnorePointer(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      return Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: c.maxWidth,
                          height: c.maxHeight * _kDanmakuAreaRatio,
                          child: RepaintBoundary(
                            child: DanmakuOverlay(messages: _activeDanmaku, fontSize: 18, maxOnScreen: 24, flightDuration: const Duration(seconds: 17)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            
            if (_showControls) _buildControlBar(),
          ],
        ),
      ),
    );

    
    
    
    
    
    
    final withShortcuts = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_isFullscreen || _isFitWindow) _exitImmersive();
        },
        const SingleActivator(LogicalKeyboardKey.space): _togglePlayPause,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _seekRelative(const Duration(seconds: -2)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _seekRelative(const Duration(seconds: 2)),
      },
      child: Focus(autofocus: true, child: video),
    );

    return KeyedSubtree(
      key: const ValueKey('record-video-area'),
      child: applyAspect ? AspectRatio(aspectRatio: 16 / 9, child: withShortcuts) : withShortcuts,
    );
  }

  
  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted && !_isSeeking) setState(() => _showControls = false);
    });
  }

  
  void _cancelHideControls() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = null;
    if (!_showControls && mounted) setState(() => _showControls = true);
  }

  Widget _buildControlBar() {
    
    final compact = MediaQuery.sizeOf(context).width < 600;
    final iconDensity = compact ? VisualDensity.compact : null;

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Colors.transparent, Colors.black.withValues(alpha: 0.82)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            
            _buildProgressRow(),
            
            Row(
              children: [
                
                IconButton(
                  icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white),
                  visualDensity: iconDensity,
                  onPressed: _loading || _isSeeking ? null : () => _player.playOrPause(),
                ),
                
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  tooltip: '刷新',
                  visualDensity: iconDensity,
                  onPressed: _loading || _isSeeking ? null : _load,
                ),
                
                IconButton(
                  icon: Icon(_volume <= 0 ? Icons.volume_off : (_volume < 50 ? Icons.volume_down : Icons.volume_up), color: Colors.white),
                  tooltip: '静音',
                  visualDensity: iconDensity,
                  onPressed: () {
                    final next = _volume <= 0 ? 100.0 : 0.0;
                    _player.setVolume(next);
                    setState(() => _volume = next);
                  },
                ),
                if (!compact)
                  SizedBox(
                    width: 110,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: Colors.white30,
                        thumbColor: Colors.white,
                      ),
                      child: Slider(
                        value: _volume.clamp(0.0, 100.0),
                        min: 0,
                        max: 100,
                        onChanged: (v) {
                          _hideControlsTimer?.cancel();
                          _player.setVolume(v);
                          setState(() => _volume = v);
                        },
                      ),
                    ),
                  ),
                const Spacer(),
                
                if ((_detail?.video_list.length ?? 0) > 1) _buildQualityButton(),
                
                if (PlatformSupport.isDesktop)
                  IconButton(
                    icon: Icon(_isFitWindow ? Icons.zoom_in_map : Icons.fit_screen, color: Colors.white),
                    tooltip: _isFitWindow ? '退出适配窗口' : '适配窗口',
                    visualDensity: iconDensity,
                    onPressed: _toggleFitWindow,
                  ),
                
                IconButton(
                  icon: Icon(_isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen, color: Colors.white),
                  tooltip: _isFullscreen ? '退出全屏' : '全屏',
                  visualDensity: iconDensity,
                  onPressed: _toggleFullscreen,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  
  
  Widget _buildProgressRow() {
    final totalMs = _duration.inMilliseconds.toDouble();
    
    final curMs = (_dragPositionMs ?? _seekPositionMs ?? _position.inMilliseconds.toDouble()).clamp(0.0, totalMs > 0 ? totalMs : 0.0);
    final canSeek = totalMs > 0 && !_loading && (_playback.isReady || _isSeeking);

    return Row(
      children: [
        Text(_fmt(curMs.toInt()), style: const TextStyle(color: Colors.white70, fontSize: 11)),
        Expanded(
          
          child: LayoutBuilder(
            builder: (context, constraints) {
              final barWidth = constraints.maxWidth;
              final hoverMs = _hoverPositionMs;

              return MouseRegion(
                onHover: (e) {
                  if (totalMs <= 0) return;
                  final ratio = (e.localPosition.dx / barWidth).clamp(0.0, 1.0);
                  setState(() => _hoverPositionMs = ratio * totalMs);
                },
                onExit: (_) {
                  if (_hoverPositionMs != null) {
                    setState(() => _hoverPositionMs = null);
                  }
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: Colors.white30,
                        thumbColor: Colors.white,
                      ),
                      child: Slider(
                        value: totalMs > 0 ? curMs.toDouble() : 0,
                        min: 0,
                        max: totalMs > 0 ? totalMs : 1,
                        
                        onChanged: canSeek
                            ? (v) {
                                _hideControlsTimer?.cancel();
                                setState(() => _dragPositionMs = v);
                              }
                            : null,
                        onChangeEnd: canSeek
                            ? (v) {
                                setState(() => _dragPositionMs = null);
                                unawaited(_seekTo(Duration(milliseconds: v.round())));
                                _setShowControls(true);
                              }
                            : null,
                      ),
                    ),
                    
                    if (hoverMs != null && totalMs > 0)
                      Positioned(
                        top: -22,
                        left: (hoverMs / totalMs * barWidth - 24).clamp(0.0, barWidth - 48),
                        child: IgnorePointer(
                          child: Container(
                            width: 48,
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(4)),
                            child: Text(_fmt(hoverMs.round()), style: const TextStyle(color: Colors.white, fontSize: 11)),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        Text(_fmt(totalMs.toInt()), style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  
  String _fmt(int ms) {
    if (ms <= 0) return '00:00';
    final d = Duration(milliseconds: ms);
    String two(int v) => v.toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
    }
    return '${two(d.inMinutes)}:${two(d.inSeconds % 60)}';
  }

  
  Future<void> _seekTo(Duration target) async {
    if (_disposed || _loading || (!_playback.isReady && !_isSeeking)) return;
    final request = ++_seekRequestId;
    final generation = _sourceGeneration;
    setState(() {
      _isSeeking = true;
      _seekPositionMs = target.inMilliseconds.toDouble();
      _error = null;
    });
    final ok = await _playback.seek(target);
    if (!mounted || _disposed || generation != _sourceGeneration || request != _seekRequestId) {
      return;
    }
    setState(() {
      _isSeeking = false;
      _seekPositionMs = null;
      _position = _player.state.position;
      _error = ok
          ? null
          : _playback.isReady
          ? '跳转未成功，已恢复从头播放。${_playback.error ?? ''}'
          : '跳转失败，请刷新后重试。${_playback.error ?? ''}';
    });
    if (ok) {
      
      unawaited(_reloadDanmakuAt(target));
    }
  }

  
  Future<void> _onSelectQuality(int q) async {
    if (_qualitySwitchInFlight) return;
    debugPrint('[RecordPlay] 选中清晰度 q=$q 当前_currentQuality=$_currentQuality cid=$_currentCid loading=$_loading seeking=$_isSeeking');
    if (_loading || _isSeeking || _disposed) return;
    final detail = _detail;
    final cid = _currentCid;
    if (detail == null || cid == null) {
      debugPrint('[RecordPlay] 切清晰度跳过：detail=$detail cid=$cid');
      return;
    }
    if (q == _currentQuality) {
      debugPrint('[RecordPlay] 切清晰度跳过：选的档 q=$q 与当前相同');
      return;
    }
    final generation = ++_sourceGeneration;
    final position = _position;
    final play = _isPlaying;
    _playback.invalidate();
    _qualitySwitchInFlight = true;
    setState(() {
      _currentQuality = q;
      _loading = true;
      _error = null;
      _dragPositionMs = null;
    });
    try {
      
      await _openByCid(detail, cid, generation: generation, play: play, startFrom: position);
    } finally {
      _qualitySwitchInFlight = false;
      if (mounted && generation == _sourceGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  bool _qualitySwitchInFlight = false;

  
  static const double _kQualityItemHeight = 26;
  static const double _kQualityMenuGap = 2;

  Widget _buildQualityButton() {
    final list = _detail?.video_list ?? {};
    final keys = list.keys.toList()..sort((a, b) => b.compareTo(a));
    final currentName = _currentQuality != null ? (list[_currentQuality]?.name ?? '清晰度 $_currentQuality') : '清晰度';
    final switching = _qualitySwitchInFlight || _loading;

    
    return Builder(
      builder: (buttonContext) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: switching ? null : () => _showQualityMenu(buttonContext, keys, list),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (switching)
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                else
                  const Icon(Icons.high_quality, size: 18, color: Colors.white),
                const SizedBox(width: 4),
                Text(currentName, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  
  
  Future<void> _showQualityMenu(BuildContext buttonContext, List<int> keys, Map<int, LiveVideoInfo> list) async {
    final buttonBox = buttonContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(buttonContext, rootOverlay: true).context.findRenderObject() as RenderBox?;
    if (buttonBox == null || !buttonBox.hasSize || overlay == null) return;

    final size = buttonBox.size;
    final topLeft = buttonBox.localToGlobal(Offset.zero, ancestor: overlay);
    final menuHeight = keys.length * _kQualityItemHeight;
    var menuBottom = topLeft.dy - _kQualityMenuGap;
    if (menuBottom - menuHeight < 0) {
      menuBottom = topLeft.dy + size.height + _kQualityMenuGap + menuHeight;
    }
    if (menuBottom > overlay.size.height) {
      menuBottom = overlay.size.height - _kQualityMenuGap;
    }

    
    _hideControlsTimer?.cancel();
    int? selected;
    try {
      selected = await showMenu<int>(
        context: buttonContext,
        position: RelativeRect.fromLTRB(topLeft.dx, menuBottom - menuHeight, overlay.size.width - topLeft.dx - size.width, overlay.size.height - menuBottom),
        constraints: BoxConstraints.tightFor(width: size.width),
        color: Colors.black.withValues(alpha: 0.82),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        items: keys
            .map(
              (q) => PopupMenuItem<int>(
                value: q,
                height: _kQualityItemHeight,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  height: _kQualityItemHeight,
                  child: Center(
                    child: Text(
                      list[q]?.name ?? '清晰度 $q',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: q == _currentQuality ? const Color(0xFF6FA8FF) : Colors.white,
                        fontWeight: q == _currentQuality ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      );
    } finally {
      _setShowControls(true);
    }

    if (selected != null) {
      debugPrint('[RecordPlay] 画质菜单选中 q=$selected');
      await _onSelectQuality(selected);
    }
  }

  

  String? get _seriesUid => widget.record.uid;
  String? get _seriesId => widget.record.seriesId;

  
  
  Future<void> _loadSeriesPage({required bool forward}) async {
    final uid = _seriesUid;
    final seriesId = _seriesId;
    debugPrint('[RecordPlay] 拉系列: bvid=${widget.record.bvid} uid=$uid seriesId=$seriesId');
    if (uid == null || uid.isEmpty || seriesId == null || seriesId.isEmpty) return;
    if (_seriesLoading) return;

    int targetPage;
    if (_seriesPageMax == 0 && _seriesPageMin == 0) {
      targetPage = 1; 
    } else if (forward) {
      targetPage = _seriesPageMax + 1;
    } else {
      targetPage = _seriesPageMin - 1;
    }
    if (targetPage < 1) return;

    setState(() => _seriesLoading = true);
    try {
      final series = await _api.get_bilibili_seasons_archives_list(uid, seriesId, targetPage);
      final items = series?.video_series_list ?? const <LiveRecordVideoInfo>[];
      if (!mounted) return;
      setState(() {
        _seriesTotal = series?.video_series_num ?? _seriesTotal;
        if (items.isNotEmpty) {
          if (_seriesPageMax == 0 && _seriesPageMin == 0) {
            
            _seriesVideos.addAll(items);
            _seriesPageMin = targetPage;
            _seriesPageMax = targetPage;
          } else if (forward) {
            _seriesVideos.addAll(items);
            _seriesPageMax = targetPage;
          } else {
            _seriesVideos.insertAll(0, items);
            _seriesPageMin = targetPage;
          }
        } else if (forward && _seriesPageMax != 0) {
          
          _seriesPageMax = 9999;
        } else if (!forward && _seriesPageMin == 0) {
          _seriesPageMin = 1; 
        }
        _seriesLoading = false;
      });
      
      if (!_seriesDidFocusCurrent) {
        _seriesDidFocusCurrent = true;
        _focusCurrentInSeries();
      }
      
      
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_seriesScroll.hasClients) return;
        final pos = _seriesScroll.position;
        setState(() {
          _seriesAtTop = pos.pixels <= 0.5;
          _seriesAtBottom = pos.pixels >= pos.maxScrollExtent - 0.5;
        });
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _seriesLoading = false);
      debugPrint('[RecordPlay] 拉系列第 $targetPage 页失败: $e');
    }
  }

  
  bool get _hasMoreSeriesForward {
    if (_seriesTotal <= 0) return _seriesPageMax < 9999;
    return _seriesVideos.length < _seriesTotal;
  }

  bool get _hasMoreSeriesBackward => _seriesPageMin > 1;

  
  void _focusCurrentInSeries() {
    final idx = _seriesVideos.indexWhere((v) => v.bvid == widget.record.bvid);
    if (idx < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_seriesScroll.hasClients) return;
      
      const approxItemExtent = 86.0;
      final target = (idx * approxItemExtent).clamp(0.0, _seriesScroll.position.maxScrollExtent);
      _seriesScroll.animateTo(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    });
  }

  void _onSeriesScroll() {
    if (!_seriesScroll.hasClients) return;
    final pos = _seriesScroll.position;
    final atTop = pos.pixels <= 0.5;
    final atBottom = pos.pixels >= pos.maxScrollExtent - 0.5;
    if (atTop != _seriesAtTop || atBottom != _seriesAtBottom) {
      setState(() {
        _seriesAtTop = atTop;
        _seriesAtBottom = atBottom;
      });
    }
  }

  
  Widget _buildSidebar({bool fillWidth = false}) {
    return Container(
      width: fillWidth ? double.infinity : _kSidebarWidth,
      color: const Color(0xFFF7F8FA),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          
          _buildPageList(),
          const Divider(height: 1),
          
          Expanded(child: _buildRecordInfoList()),
        ],
      ),
    );
  }

  Widget _buildPageList() {
    final pages = _detail?.p_video_list;
    if (pages == null || pages.isEmpty) {
      return const SizedBox.shrink();
    }
    final ids = pages.keys.toList()..sort();
    return SizedBox(
      
      height: 180,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: ids.length,
        itemBuilder: (context, i) {
          final id = ids[i];
          final page = pages[id]!;
          final active = id == _currentPageId;
          return InkWell(
            onTap: _loading || _isSeeking ? null : () => _switchPage(id),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: active ? const Color(0xFFE7F0FF) : Colors.transparent,
              child: Row(
                children: [
                  Text(
                    'P${page.page_id}  ',
                    style: TextStyle(
                      fontSize: 12,
                      color: active ? const Color(0xFF3D7EFF) : const Color(0xFF888888),
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      page.part_title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: active ? const Color(0xFF3D7EFF) : const Color(0xFF333333)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  
  
  Widget _buildRecordInfoList() {
    
    if (_seriesId == null || _seriesId!.isEmpty) {
      final detail = _detail;
      if (detail == null) {
        return const Center(child: CircularProgressIndicator(color: Color(0xFF3D7EFF)));
      }
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _buildRecordInfoCard(coverUrl: widget.record.video_cover_pci, title: detail.title, time: _formatCreateTime(detail.public_date), active: true),
        ],
      );
    }

    if (_seriesVideos.isEmpty) {
      return Center(
        child: _seriesLoading
            ? const CircularProgressIndicator(color: Color(0xFF3D7EFF))
            : const Text('该系列暂无条目', style: TextStyle(color: Color(0xFF999999), fontSize: 13)),
      );
    }

    return Stack(
      children: [
        ListView.separated(
          controller: _seriesScroll,
          padding: const EdgeInsets.all(12),
          itemCount: _seriesVideos.length,
          separatorBuilder: (_, __) => const SizedBox(height: 0),
          itemBuilder: (context, i) {
            final v = _seriesVideos[i];
            final isCurrent = v.bvid == widget.record.bvid;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              
              onTap: isCurrent ? null : () => context.pushReplacement(RoutePath.p_record_play, extra: v),
              child: _buildRecordInfoCard(coverUrl: v.video_cover_pci, title: v.video_title, time: _formatCreateTime(v.create_time), active: isCurrent),
            );
          },
        ),
        
        if (_seriesAtTop && _hasMoreSeriesBackward && !_seriesLoading) Positioned(top: 0, left: 0, right: 0, child: _buildSeriesPageArrow(up: true)),
        
        if (_seriesAtBottom && _hasMoreSeriesForward && !_seriesLoading) Positioned(bottom: 0, left: 0, right: 0, child: _buildSeriesPageArrow(up: false)),
        if (_seriesLoading)
          const Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF3D7EFF))),
            ),
          ),
      ],
    );
  }

  
  Widget _buildSeriesPageArrow({required bool up}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _loadSeriesPage(forward: !up),
      child: Container(
        height: 28,
        alignment: Alignment.center,
        color: const Color(0xFFF7F8FA).withValues(alpha: 0.9),
        child: Icon(up ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 22, color: const Color(0xFF3D7EFF)),
      ),
    );
  }

  Widget _buildRecordInfoCard({required String coverUrl, required String title, required String time, bool active = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFF0F6FF) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? const Color(0xFFB9D5FF) : const Color(0xFFEEEEEE)),
      ),
      padding: const EdgeInsets.all(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: 96,
              height: 60,
              child: Image.network(
                _normalizeUrl(coverUrl),
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => const ColoredBox(
                  color: Color(0xFFF0F0F0),
                  child: Icon(Icons.image_outlined, color: Color(0xFFBBBBBB)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF222222), height: 1.3),
                ),
                const SizedBox(height: 4),
                Text(time, style: const TextStyle(fontSize: 11, color: Color(0xFF999999))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class _PlayCandidate {
  _PlayCandidate({required this.quality, required this.videoUrl, this.audioUrl});
  final int quality;
  final String videoUrl;
  final String? audioUrl;
}


String _normalizeUrl(String url) {
  if (url.isEmpty) return url;
  if (url.startsWith('//')) return 'https:$url';
  if (url.startsWith('http://')) return url.replaceFirst('http://', 'https://');
  return url;
}


String _formatCreateTime(int seconds) {
  if (seconds <= 0) return '';
  final dt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${dt.year}/${two(dt.month)}/${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
}
