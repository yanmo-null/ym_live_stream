import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';


import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/contract/live_source.dart';
import 'package:ym_live_stream/mock/mock_live_source.dart';
import 'package:ym_live_stream/core/platform_support.dart';
import 'package:ym_live_stream/core/route_path.dart';
import 'package:ym_live_stream/features/danmaku_message.dart';
import 'package:ym_live_stream/features/favorite_store.dart';
import 'package:ym_live_stream/presentation/app_router.dart';
import 'package:ym_live_stream/presentation/widgets/app_snackbar.dart';









class LiveStreamController extends ChangeNotifier {
  LiveStreamController({required this.args, this.enableVideoStats = false});

  final LiveRoomArgs args;
  
  
  final bool enableVideoStats;

  
  String get roomId => args.roomId;
  LIVE_SITE_E get site => args.site;

  
  
  
  
  LiveSource? get _source => LiveSourceRegistry.find(site) ?? _mockFor(site);

  
  static final Map<LIVE_SITE_E, LiveSource> _mockCache = {};

  static LiveSource _mockFor(LIVE_SITE_E site) => _mockCache.putIfAbsent(site, () => MockLiveSource(site));

  
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  set isLoading(bool v) {
    if (_isLoading == v) return;
    _isLoading = v;
    notifyListeners();
  }

  LiveRoomInfo? _roomInfo;
  LiveRoomInfo? get roomInfo => _roomInfo;
  set roomInfo(LiveRoomInfo? v) {
    _roomInfo = v;
    notifyListeners();
  }

  LiveRoomDetail? _roomDetail;
  LiveRoomDetail? get roomDetail => _roomDetail;
  set roomDetail(LiveRoomDetail? v) {
    _roomDetail = v;
    notifyListeners();
  }

  LiveStreamInfo? _defaultStream;
  LiveStreamInfo? get defaultStream => _defaultStream;
  set defaultStream(LiveStreamInfo? v) {
    _defaultStream = v;
    notifyListeners();
  }

  String? _loadError;
  String? get loadError => _loadError;
  set loadError(String? v) {
    _loadError = v;
    notifyListeners();
  }

  
  
  
  
  
  
  
  LIVE_SHOW_STATUS_E? _roomShowStatus;
  LIVE_SHOW_STATUS_E? get roomShowStatus => _roomShowStatus;
  set roomShowStatus(LIVE_SHOW_STATUS_E? v) {
    _roomShowStatus = v;
    notifyListeners();
  }

  
  
  
  bool _isFavorited = false;
  bool get isFavorited => _isFavorited;
  set isFavorited(bool v) {
    _isFavorited = v;
    notifyListeners();
  }

  
  
  
  
  bool _isSpecialFollowed = false;
  bool get isSpecialFollowed => _isSpecialFollowed;
  set isSpecialFollowed(bool v) {
    _isSpecialFollowed = v;
    notifyListeners();
  }

  
  static const _kFetchTimeout = Duration(seconds: 15);

  bool _isPlaying = true;
  bool get isPlaying => _isPlaying;
  set isPlaying(bool v) {
    if (_isPlaying == v) return;
    _isPlaying = v;
    notifyListeners();
  }

  bool _isDanmakuOn = true;
  bool get isDanmakuOn => _isDanmakuOn;
  set isDanmakuOn(bool v) {
    if (_isDanmakuOn == v) return;
    _isDanmakuOn = v;
    notifyListeners();
  }

  
  
  
  
  
  
  
  
  
  bool _danmakuSuspendedForTransition = false;

  
  bool get danmakuVisible => _isDanmakuOn && !_danmakuSuspendedForTransition;

  
  void _suspendDanmakuForTransition() {
    if (_danmakuSuspendedForTransition) return;
    _danmakuSuspendedForTransition = true;
    
    _danmakuFlushTimer?.cancel();
    _danmakuFlushTimer = null;
    _danmakuBuffer.clear();
    notifyListeners();
  }

  
  void _resumeDanmakuForTransition() {
    if (!_danmakuSuspendedForTransition) return;
    _danmakuSuspendedForTransition = false;
    _danmakuFlushTimer?.cancel();
    _danmakuFlushTimer = null;
    _danmakuBuffer.clear();
    notifyListeners();
  }

  bool _showControls = true;
  bool get showControls => _showControls;
  set showControls(bool v) {
    if (_showControls == v) return;
    _showControls = v;
    notifyListeners();
  }

  
  
  
  
  Timer? _hideControlsTimer;
  final Stopwatch _controlsIdleClock = Stopwatch();
  static const Duration _kControlsAutoHideDelay = Duration(seconds: 4);

  
  
  
  

  
  
  
  double _danmakuAreaRatio = 0.25;
  double get danmakuAreaRatio => _danmakuAreaRatio;
  set danmakuAreaRatio(double v) {
    if (_danmakuAreaRatio == v) return;
    _danmakuAreaRatio = v;
    notifyListeners();
  }

  
  
  
  
  int _danmakuFontSize = PlatformSupport.isDesktop ? 23 : 16;
  int get danmakuFontSize => _danmakuFontSize;
  set danmakuFontSize(int v) {
    if (_danmakuFontSize == v) return;
    _danmakuFontSize = v;
    notifyListeners();
  }

  
  
  
  int _danmakuMaxOnScreen = 40;
  int get danmakuMaxOnScreen => _danmakuMaxOnScreen;
  set danmakuMaxOnScreen(int v) {
    if (_danmakuMaxOnScreen == v) return;
    _danmakuMaxOnScreen = v;
    notifyListeners();
  }

  
  
  
  
  
  int _danmakuFlightSeconds = 17;
  int get danmakuFlightSeconds => _danmakuFlightSeconds;
  set danmakuFlightSeconds(int v) {
    if (_danmakuFlightSeconds == v) return;
    _danmakuFlightSeconds = v;
    notifyListeners();
  }

  
  static const int kDanmakuFlightSecondsMin = 8;
  static const int kDanmakuFlightSecondsMax = 24;

  
  static const List<double> kDanmakuAreaOptions = [0.25, 1 / 3, 0.5];

  
  static const int kDanmakuFontSizeMin = 16;
  static const int kDanmakuFontSizeMax = 34;

  
  static const int kDanmakuMaxOnScreenMin = 20;
  static const int kDanmakuMaxOnScreenMax = 50;

  
  static String danmakuAreaLabel(double ratio) {
    if (ratio <= 0.25) return '1/4';
    if (ratio <= 0.34) return '1/3';
    return '1/2';
  }

  
  
  
  
  
  bool _isQualityMenuOpen = false;
  bool get isQualityMenuOpen => _isQualityMenuOpen;
  set isQualityMenuOpen(bool v) {
    if (_isQualityMenuOpen == v) return;
    _isQualityMenuOpen = v;
    notifyListeners();
  }

  
  final ChangeNotifier _danmakuUpdates = ChangeNotifier();
  Listenable get danmakuUpdates => _danmakuUpdates;

  void _notifyDanmaku() {
    if (!_disposed) _danmakuUpdates.notifyListeners();
  }

  
  List<DanmakuMessage> _danmakuList = <DanmakuMessage>[];

  
  
  
  List<DanmakuMessage> get danmakuList => _danmakuList;
  set danmakuList(List<DanmakuMessage> v) {
    _danmakuList = v;
    _notifyDanmaku();
  }

  
  final List<DanmakuMessage> _danmakuBuffer = [];

  
  Timer? _danmakuFlushTimer;

  
  static const Duration _kDanmakuFlushInterval = Duration(milliseconds: 200);

  
  
  
  
  
  bool _danmakuConnected = false;
  bool get danmakuConnected => _danmakuConnected;
  set danmakuConnected(bool v) {
    if (_danmakuConnected == v) return;
    _danmakuConnected = v;
    _notifyDanmaku();
  }

  
  String _danmakuStatus = '';
  String get danmakuStatus => _danmakuStatus;
  set danmakuStatus(String v) {
    if (_danmakuStatus == v) return;
    _danmakuStatus = v;
    _notifyDanmaku();
  }

  
  
  
  
  DanmakuConnection? _danmakuConnection;

  
  
  
  
  
  String? _danmakuRoomId;

  
  bool _danmakuStopping = false;

  
  static const int _kDanmakuMaxCount = 200;

  

  void _appendDanmaku(String nickname, String content, LIVE_SITE_E site) {
    if (_danmakuStopping || _disposed) return;
    
    final text = content.trim();
    if (text.isEmpty) return;

    
    
    
    
    if (!danmakuConnected) {
      danmakuConnected = true;
      danmakuStatus = '${_danmakuStatusText()}弹幕：已连接';
    }

    
    
    if (_danmakuSuspendedForTransition) return;

    _danmakuBuffer.add(DanmakuMessage(nickname: nickname, content: text, site: site));
    if (_danmakuBuffer.length > _kDanmakuMaxCount * 2) {
      _danmakuBuffer.removeRange(0, _danmakuBuffer.length - _kDanmakuMaxCount);
    }

    _scheduleDanmakuFlush();
  }

  
  void _scheduleDanmakuFlush() {
    _danmakuFlushTimer ??= Timer(_kDanmakuFlushInterval, _flushDanmaku);
  }

  
  void _flushDanmaku() {
    _danmakuFlushTimer?.cancel();
    _danmakuFlushTimer = null;
    if (_disposed || _danmakuBuffer.isEmpty) return;

    
    final merged = <DanmakuMessage>[...danmakuList, ..._danmakuBuffer];
    _danmakuBuffer.clear();

    
    danmakuList = merged.length > _kDanmakuMaxCount ? merged.sublist(merged.length - _kDanmakuMaxCount) : merged;
  }

  
  
  
  
  void _stopDanmaku() {
    _danmakuStopping = true;

    
    
    _danmakuFlushTimer?.cancel();
    _danmakuFlushTimer = null;
    _danmakuBuffer.clear();

    
    
    _danmakuConnection?.dispose();
    _danmakuConnection = null;
    _danmakuRoomId = null;

    danmakuConnected = false;
    danmakuStatus = '';
  }

  
  
  
  
  
  
  
  
  
  
  Future<void> _startDanmaku() async {
    if (_disposed) return;
    final info = roomInfo;
    if (info == null) return;
    
    if (roomShowStatus != null) return;

    
    
    
    if (_danmakuConnection != null && _danmakuRoomId == info.room_id) {
      return;
    }

    
    
    _stopDanmaku();
    _danmakuStopping = false;

    final source = _source;
    if (source == null) {
      danmakuStatus = '${_danmakuStatusText()}弹幕：没有可用的后端实现';
      return;
    }

    
    final danmakuRoomId = info.room_id;
    if (!LiveRoomArgs.isValidRoomId(danmakuRoomId)) {
      danmakuStatus = '${_danmakuStatusText()}弹幕：拿不到房间号，跳过';
      return;
    }

    
    _danmakuRoomId = danmakuRoomId;

    final stopwatch = Stopwatch()..start();
    try {
      danmakuStatus = '${_danmakuStatusText()}弹幕：连接中…';

      
      
      
      
      _danmakuConnection = source.connectDanmaku(
        danmakuRoomId,
        onMessage: (nickname, content) => _appendDanmaku(nickname, content, site),
        onError: (e) {
          if (_danmakuStopping || _disposed) return;
          danmakuConnected = false;
          danmakuStatus = '${_danmakuStatusText()}弹幕异常: $e';
          debugPrint('[弹幕/${_danmakuStatusText()}] $e');
        },
        
        
        roomInfo: info,
      );

      debugPrint('[$runtimeType] 弹幕客户端已启动(${_danmakuStatusText()}) ${stopwatch.elapsedMilliseconds}ms：${danmakuStatus}');
    } catch (e, stack) {
      
      danmakuConnected = false;
      danmakuStatus = '弹幕连接失败: $e';
      debugPrint('[$runtimeType] 弹幕连接失败: $e\n$stack');
    }
  }

  String _danmakuStatusText() => switch (site) {
    LIVE_SITE_E.LIVE_SITE_DOUYU => '斗鱼',
    LIVE_SITE_E.LIVE_SITE_BILIBILI => 'BiliBili',
    LIVE_SITE_E.LIVE_SITE_DOUYIN => '抖音',
    LIVE_SITE_E.LIVE_SITE_HUYA => '虎牙',
    LIVE_SITE_E.LIVE_SITE_KUAISHOU => '快手',
    LIVE_SITE_E.LIVE_SITE_TWITCH => 'Twitch',
  };

  
  void clearDanmaku() {
    _danmakuFlushTimer?.cancel();
    _danmakuFlushTimer = null;
    _danmakuBuffer.clear();
    danmakuList = <DanmakuMessage>[];
  }

  
  
  final Player player = Player(
    configuration: const PlayerConfiguration(
      title: 'YM Live Stream',
      
      
      logLevel: MPVLogLevel.error,
      
      
      
      bufferSize: 16 * 1024 * 1024,
    ),
  );

  
  VideoController? _videoController;

  
  
  final Completer<VideoController> _videoControllerReady = Completer<VideoController>();

  
  
  final Completer<void> _videoSurfaceLaidOut = Completer<void>();

  
  
  bool _videoSurfaceLaidOutNotified = false;

  
  
  void notifyVideoSurfaceLaidOut() {
    if (_videoSurfaceLaidOutNotified) return;
    _videoSurfaceLaidOutNotified = true;
    if (!_videoSurfaceLaidOut.isCompleted) _videoSurfaceLaidOut.complete();
  }

  
  bool get videoSurfaceLaidOutNotified => _videoSurfaceLaidOutNotified;

  
  static String get _kHwdec => forceSoftwareDecoding ? 'no' : hwdecForPlatform();

  
  static String hwdecForPlatform() {
    
    
    
    
    if (PlatformSupport.isDesktop) return 'auto-safe';
    return 'auto';
  }

  
  
  
  
  
  
  
  
  
  static const bool forceSoftwareDecoding = false;

  
  static bool get _kEnableHardwareAcceleration => !forceSoftwareDecoding;

  
  VideoController get videoController {
    final existing = _videoController;
    if (existing != null) return existing;

    final created = VideoController(
      player,
      configuration: VideoControllerConfiguration(hwdec: _kHwdec, enableHardwareAcceleration: _kEnableHardwareAcceleration),
    );
    _videoController = created;
    if (!_videoControllerReady.isCompleted) _videoControllerReady.complete(created);
    return created;
  }

  
  LIVE_VIDEO_QUALITY? _selectedQuality;
  LIVE_VIDEO_QUALITY? get selectedQuality => _selectedQuality;
  set selectedQuality(LIVE_VIDEO_QUALITY? v) {
    if (_selectedQuality == v) return;
    _selectedQuality = v;
    notifyListeners();
  }

  
  double _volume = 100.0;
  double get volume => _volume;
  set volume(double v) {
    if (_volume == v) return;
    _volume = v;
    notifyListeners();
  }

  
  bool _isSwitchingQuality = false;
  bool get isSwitchingQuality => _isSwitchingQuality;
  set isSwitchingQuality(bool v) {
    if (_isSwitchingQuality == v) return;
    _isSwitchingQuality = v;
    notifyListeners();
  }

  
  String? _playError;
  String? get playError => _playError;
  set playError(String? v) {
    if (_playError == v) return;
    _playError = v;
    notifyListeners();
  }

  
  bool _isBuffering = false;
  bool get isBuffering => _isBuffering;
  set isBuffering(bool v) {
    if (_isBuffering == v) return;
    _isBuffering = v;
    notifyListeners();
  }

  double _lastVolume = 100;

  StreamSubscription<bool>? _playingSub;
  StreamSubscription<bool>? _bufferingSub;
  StreamSubscription<String>? _errorSub;
  StreamSubscription<PlayerLog>? _mpvLogSub;
  Timer? _videoStatsTimer;
  bool _readingVideoStats = false;
  final Map<String, int> _lastVideoDropCounts = {};

  
  
  
  StreamSubscription<bool>? _completedSub;

  
  bool _disposed = false;

  
  
  
  
  
  
  
  static const int _kMaxReconnectAttempts = 5;

  
  
  static const Duration _kStablePlaybackThreshold = Duration(seconds: 10);

  
  
  
  
  
  
  static const Duration _kOpenTimeout = Duration(seconds: 15);

  
  Timer? _reconnectTimer;

  
  int _reconnectAttempts = 0;

  
  
  
  
  DateTime? _roundStartedAt;

  
  
  bool _hasPlayedOnce = false;

  
  bool _userPaused = false;

  
  LiveStreamInfo? get playingStream {
    final detail = roomDetail;
    if (detail == null) return defaultStream;

    final quality = selectedQuality ?? args.quality;
    if (quality != LIVE_VIDEO_QUALITY.UNKNOWN) {
      final picked = detail.roomInfo.video_set[quality];
      if (picked != null && picked.stream_url.isNotEmpty) return picked;
    }

    final def = detail.defaultStream;
    if (def != null && def.stream_url.isNotEmpty) return def;

    for (final stream in detail.roomInfo.video_set.values) {
      if (stream.stream_url.isNotEmpty) return stream;
    }
    return null;
  }

  
  
  
  
  
  
  
  
  
  
  List<LIVE_VIDEO_QUALITY> get availableQualities {
    final videoSet = roomDetail?.roomInfo.video_set ?? roomInfo?.video_set;
    if (videoSet == null || videoSet.isEmpty) return const [];

    return LIVE_VIDEO_QUALITY.values.where((q) => q != LIVE_VIDEO_QUALITY.UNKNOWN).where((q) => videoSet.containsKey(q)).toList(growable: false);
  }

  
  LIVE_VIDEO_QUALITY? get currentQuality {
    final stream = playingStream;
    if (stream == null) return null;
    final videoSet = roomDetail?.roomInfo.video_set;
    if (videoSet != null) {
      for (final entry in videoSet.entries) {
        if (identical(entry.value, stream)) return entry.key;
      }
    }
    return selectedQuality;
  }

  
  String qualityName(LIVE_VIDEO_QUALITY quality) {
    final videoSet = roomDetail?.roomInfo.video_set ?? roomInfo?.video_set;
    final name = videoSet?[quality]?.name;
    if (name != null && name.isNotEmpty && name != '未知') return name;
    return quality.name.split('_').last;
  }

  
  
  
  
  void init() {
    _playingSub = player.stream.playing.listen((playing) {
      isPlaying = playing;
      
      if (playing) {
        _hasPlayedOnce = true;
      }
    });
    _bufferingSub = player.stream.buffering.listen((buffering) => isBuffering = buffering);
    _mpvLogSub = player.stream.log.listen((entry) {
      if (_disposed || !kDebugMode) return;
      if (entry.level == 'error' || entry.level == 'fatal') {
        
        
        debugPrint('[mpv/${entry.prefix}] ${entry.text.trim()}');
      }
    });
    _errorSub = player.stream.error.listen((error) {
      debugPrint('[播放器] $error');

      
      
      
      
      
      
      
      
      final actuallyPlaying = player.state.playing;
      if (!actuallyPlaying) {
        playError = error;
      } else {
        debugPrint('[$runtimeType] 播放中收到错误输出，仅记录日志、不上屏: $error');
      }

      
      
      
      
      
      
      if (_hasPlayedOnce && !actuallyPlaying) {
        _scheduleReconnect('播放错误');
      }
    });

    
    
    _completedSub = player.stream.completed.listen((completed) {
      if (!completed) return;
      debugPrint('[播放器] 流已结束(EOF)，尝试重连');
      _scheduleReconnect('流已结束');
    });

    unawaited(player.setVolume(volume));

    
    
    _initBackendLogic(); 
  }

  
  bool _mpvLivePropsApplied = false;

  
  
  
  
  
  Future<void> _applyMpvLiveProperties() async {
    if (_mpvLivePropsApplied) return;
    final platform = player.platform;
    if (platform is! NativePlayer) return;

    final properties = <String, String>{
      
      'force-seekable': 'no',
      'cache-pause': 'no',
      
      'cache': 'yes',
      'cache-on-disk': 'no',
      'cache-secs': '30',
      'demuxer-max-bytes': '96MiB',
      'demuxer-max-back-bytes': '8MiB',
      'demuxer-donate-buffer': 'no',
      'demuxer-readahead-secs': '8',
      
      'network-timeout': '15',
      'demuxer-lavf-probesize': '2097152',
      'demuxer-lavf-analyzeduration': '2',
      'demuxer-thread': 'yes',
      
      
      'framedrop': 'vo',
      
      
      
    };

    for (final entry in properties.entries) {
      try {
        await platform.setProperty(entry.key, entry.value);
      } catch (e) {
        debugPrint('[$runtimeType] 设置 mpv 属性 ${entry.key}=${entry.value} 失败（忽略）: $e');
      }
    }
    _mpvLivePropsApplied = true;
  }

  void _startVideoStats(int epoch) {
    if (!enableVideoStats || !kDebugMode || _disposed || player.platform is! NativePlayer) return;
    _videoStatsTimer?.cancel();
    _lastVideoDropCounts.clear();
    
    
    _videoStatsTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(_logVideoStats(epoch));
    });
  }

  Future<void> _logVideoStats(int epoch) async {
    if (!enableVideoStats || _disposed || epoch != _openEpoch || _readingVideoStats || !player.state.playing) return;
    final native = player.platform;
    if (native is! NativePlayer) return;
    _readingVideoStats = true;
    try {
      final values = <String, String>{};
      for (final property in const [
        'mpv-version',
        'framedrop',
        'hwdec-current',
        'current-vo',
        'video-codec',
        'container-fps',
        'estimated-vf-fps',
        'decoder-frame-drop-count',
        'frame-drop-count',
        'mistimed-frame-count',
        'avsync',
      ]) {
        if (_disposed || epoch != _openEpoch) return;
        final value = await native.getProperty(property);
        values[property] = value.isEmpty ? 'unavailable' : value;
      }
      if (_disposed || epoch != _openEpoch) return;
      final source = player.state.videoParams;
      final quality = currentQuality;
      final qualityLabel = quality == null ? 'unknown' : qualityName(quality);
      final decoderDelta = _videoDropDelta('decoder-frame-drop-count', values['decoder-frame-drop-count']!);
      final outputDelta = _videoDropDelta('frame-drop-count', values['frame-drop-count']!);
      final mistimedDelta = _videoDropDelta('mistimed-frame-count', values['mistimed-frame-count']!);
      debugPrint(
        '[VideoStats][${site.name}/$qualityLabel] '
        'mpv=${values['mpv-version']} framedrop=${values['framedrop']} '
        'source=${source.dw ?? 'unavailable'}x${source.dh ?? 'unavailable'} '
        'codec=${values['video-codec']} hwdec=${values['hwdec-current']} vo=${values['current-vo']} '
        'fpsMeta=${values['container-fps']} fpsPtsEstimate=${values['estimated-vf-fps']} '
        'decoderDrop=${values['decoder-frame-drop-count']}($decoderDelta) '
        'outputDrop=${values['frame-drop-count']}($outputDelta) '
        'mistimed=${values['mistimed-frame-count']}($mistimedDelta) '
        'avsync=${values['avsync']}',
      );
    } catch (e) {
      if (!_disposed && epoch == _openEpoch) {
        debugPrint('[VideoStats] 读取播放诊断失败（不影响播放）: $e');
      }
    } finally {
      _readingVideoStats = false;
    }
  }

  String _videoDropDelta(String property, String value) {
    final count = int.tryParse(value);
    if (count == null) return 'unavailable';
    final previous = _lastVideoDropCounts[property];
    _lastVideoDropCounts[property] = count;
    if (previous == null) return 'baseline';
    if (count < previous) return 'reset';
    return '+${count - previous}';
  }

  
  int _openEpoch = 0;

  
  
  
  
  
  
  
  
  
  
  
  static final RegExp _kNetworkErrorPattern = RegExp(
    r'tcp|ffurl_write|connection reset|reset by peer|broken pipe|'
    r'failed to open|could not open|network is unreachable|'
    r'connection refused|timed out|0xffffd8',
    caseSensitive: false,
  );

  bool _isNetworkPlayError(String? error) => error != null && _kNetworkErrorPattern.hasMatch(error);

  
  
  
  
  
  
  
  Future<void> _probeFirstFrame(int epoch) async {
    const timeout = Duration(seconds: 30);

    
    final VideoController controller;
    try {
      controller = await _videoControllerReady.future.timeout(timeout);
    } on TimeoutException {
      if (_disposed || epoch != _openEpoch) return;
      debugPrint('[播放器] 30s 内页面仍未创建 Video widget，纹理未注册');
      return;
    }

    
    try {
      await controller.waitUntilFirstFrameRendered.timeout(timeout);
      if (_disposed || epoch != _openEpoch) return;
      debugPrint('[播放器] 首帧已渲染，纹理 ID = ${controller.id.value}');
    } on TimeoutException {
      if (_disposed || epoch != _openEpoch) return;
      final id = controller.id.value;
      debugPrint('[播放器] 30s 没有首帧，纹理 ID = ${id ?? "(null)"}，playError = ${playError ?? "(无)"}');

      
      
      
      
      
      
      
      
      
      if (_isNetworkPlayError(playError)) {
        debugPrint('[$runtimeType] 判定为网络层错误，改走重连换新地址');
        _scheduleReconnect('首帧前网络错误');
        return;
      }

      
      if (playError == null) {
        playError = '画面未能渲染（该流可能是 H.265/FLV 等当前播放器不支持的编码）';
      }
      return;
    } catch (e) {
      if (_disposed || epoch != _openEpoch) return;
      debugPrint('[播放器] 首帧等待异常: $e；纹理 ID = ${controller.id.value}');
      return;
    }
  }

  
  
  
  
  void onReady() {
    final err = loadError; 
    if (err != null) AppSnackbar.show('错误', err, isError: true);
  }

  @override
  void dispose() {
    _disposed = true; 

    
    
    _restoreWindowOnLeave();
    
    
    _stopDanmaku();
    _playingSub?.cancel();
    _bufferingSub?.cancel();
    _errorSub?.cancel();
    _mpvLogSub?.cancel();
    _completedSub?.cancel();
    _videoStatsTimer?.cancel();
    _videoStatsTimer = null;
    _reconnectTimer?.cancel();
    _danmakuFlushTimer?.cancel();
    _danmakuFlushTimer = null;
    _hideControlsTimer?.cancel();
    _hideControlsTimer = null;
    _controlsIdleClock.stop();
    _danmakuUpdates.dispose();

    
    
    player
        .stop()
        .then((_) {
          return player.dispose();
        })
        .catchError((_) {
          
          return player.dispose();
        });

    super.dispose();
  }

  
  Future<void> _initBackendLogic() async {
    
    if (isLoading) {
      debugPrint('[$runtimeType] 忽略重复请求: $args');
      return;
    }
    _videoStatsTimer?.cancel();
    _videoStatsTimer = null;

    
    if (!LiveRoomArgs.isValidRoomId(roomId)) {
      loadError = '房间号非法: $roomId';
      roomInfo = null;
      roomDetail = null;
      return;
    }

    isLoading = true;
    loadError = null;
    
    
    

    
    
    
    await _applyMpvLiveProperties();

    final stopwatch = Stopwatch()..start();
    debugPrint('[$runtimeType] 开始获取直播间: $args');

    try {
      
      final live_room_information = await _fetchRoomInfo().timeout(
        _kFetchTimeout,
        onTimeout: () => throw TimeoutException('请求超时(${_kFetchTimeout.inSeconds}s)'),
      );

      
      if (live_room_information == null) {
        throw Exception('程序出错，未获取到直播间信息（可能平台选择错误或者该房间号不存在）');
      }

      
      
      
      
      
      
      
      
      final showStatus = live_room_information.roomInfo.show_status ?? LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_UNKNOWN;
      switch (showStatus) {
        case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_BAN:
        case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_OFFLINE:
          _onRoomNotLive(showStatus, live_room_information.roomInfo, stopwatch);
          return;
        case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_LIVE:
          break; 
        case LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_UNKNOWN:
        default:
          
          
          throw Exception('程序出错，未获取到直播间信息（可能平台选择错误或者该房间号不存在）');
      }

      
      roomShowStatus = null; 
      roomDetail = live_room_information;
      roomInfo = live_room_information.roomInfo;
      defaultStream = live_room_information.defaultStream;
      _syncFavoriteState(); 

      
      await _openCurrentStream();

      
      
      
      unawaited(_startDanmaku());

      debugPrint(
        '[${runtimeType}] 获取成功 ${stopwatch.elapsedMilliseconds}ms: '
        '${live_room_information.roomInfo.room_name} / ${live_room_information.roomInfo.owner_name} / '
        '清晰度 ${live_room_information.roomInfo.video_set.length} 个 / '
        '默认流 ${live_room_information.defaultStream != null} / '
        '可切清晰度 ${availableQualities.length} 个',
      );
    } on TimeoutException catch (e) {
      _onLoadFailed('连接超时，请检查网络或稍后重试', e, stopwatch);
    } on ArgumentError catch (e) {
      
      _onLoadFailed('直播间参数错误: ${e.message}', e, stopwatch);
    } catch (e, stack) {
      
      _onLoadFailed('获取直播间信息失败: $e', e, stopwatch, stack: stack);
    } finally {
      isLoading = false;
      stopwatch.stop();
    }
  }

  
  void _onLoadFailed(String message, Object error, Stopwatch stopwatch, {StackTrace? stack}) {
    roomInfo = null;
    roomDetail = null;
    defaultStream = null;
    roomShowStatus = null; 
    isFavorited = false; 
    isSpecialFollowed = false; 
    loadError = message;
    unawaited(player.stop());
    debugPrint(
      '[${runtimeType}] 获取失败 ${stopwatch.elapsedMilliseconds}ms: $message'
      '${stack == null ? '' : '\n$stack'}',
    );
    
    _abortWithDialog('无法进入直播间', message);
  }

  
  
  
  
  
  
  
  
  
  void _onRoomNotLive(LIVE_SHOW_STATUS_E status, LiveRoomInfo room, Stopwatch stopwatch) {
    roomInfo = null;
    roomDetail = null;
    defaultStream = null;
    loadError = null;
    unawaited(player.stop());
    roomShowStatus = status;
    debugPrint('[$runtimeType] 直播间未开播/不可用 ${stopwatch.elapsedMilliseconds}ms: ${_showStatusText(status)}');
    _abortWithDialog('无法进入直播间', '${_showStatusText(status)}${(room.owner_name ?? '').isEmpty ? '' : '\n${room.owner_name}'}');
  }

  
  
  
  
  
  
  
  
  
  bool _abortDialogShown = false;

  void _abortWithDialog(String title, String content) {
    if (_abortDialogShown || _disposed) return;
    _abortDialogShown = true;

    
    
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      
      
      if (_disposed) return;
      
      
      
      final context = AppRouter.rootNavigatorKey.currentContext;
      if (context == null) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: Text(content, style: const TextStyle(fontSize: 14)),
          actions: [TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('知道了'))],
          
          insetPadding: const EdgeInsets.symmetric(horizontal: 80, vertical: 24),
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          actionsPadding: const EdgeInsets.only(right: 12, bottom: 8),
        ),
        
        barrierDismissible: false,
      ).then((_) {
        if (_disposed) return;
        _leaveRoomPage();
      });
    });
  }

  
  
  
  
  
  
  
  
  void _leaveRoomPage() {
    final router = AppRouter.router;
    if (router.canPop()) {
      router.pop();
      return;
    }
    router.go(RoutePath.p_home);
  }

  
  String _showStatusText(LIVE_SHOW_STATUS_E status) {
    
    
    return switch (status) {
      LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_LIVE => '直播中',
      LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_OFFLINE => '主播未开播',
      LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_BAN => '直播间已被封禁',
      LIVE_SHOW_STATUS_E.LIVE_SHOW_STATUS_UNKNOWN => '直播间状态未知',
    };
  }

  
  
  
  Future<LiveRoomDetail?> _fetchRoomInfo() async {
    final source = _source;
    if (source == null) {
      throw Exception('没有可用的后端实现：${site.name}');
    }
    return source.fetchRoom(roomId);
  }

  
  Future<void> reload() {
    
    
    _reconnectAttempts = 0;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _userPaused = false;
    return _initBackendLogic();
  }

  

  
  
  
  void _syncFavoriteState() {
    final info = roomInfo;
    final id = _favoriteRoomId(info);
    if (id == null) {
      isFavorited = false;
      isSpecialFollowed = false;
      return;
    }
    isFavorited = FavoriteStore.instance.contains(site, id);
    
    isSpecialFollowed = isFavorited && FavoriteStore.instance.isSpecialFollowed(site, id);
  }

  
  
  
  
  
  
  String? _favoriteRoomId(LiveRoomInfo? info) {
    if (info == null) return null;
    if (LiveRoomArgs.isValidRoomId(info.room_id)) return info.room_id.trim();
    final fallback = info.fake_room_id?.trim();
    return LiveRoomArgs.isValidRoomId(fallback) ? fallback : null;
  }

  
  
  
  
  Future<void> toggleFavorite() async {
    final info = roomInfo;
    final id = _favoriteRoomId(info);
    if (info == null || id == null) {
      AppSnackbar.show('关注失败', '还没有拿到直播间信息，稍后再试');
      return;
    }

    if (FavoriteStore.instance.contains(site, id)) {
      await FavoriteStore.instance.remove(site, id);
      isFavorited = false;
      isSpecialFollowed = false;
      
      return;
    }

    await FavoriteStore.instance.add(
      FavoriteRoom(
        roomId: id,
        fakeRoomId: info.fake_room_id,
        uid: info.uid,
        roomName: info.room_name ?? '',
        ownerName: info.owner_name ?? '',
        ownerProfileUrl: info.owner_profile_url ?? '',
        site: site,
        
        specialFollowed: false,
      ),
    );
    isFavorited = true;
    isSpecialFollowed = false;
    
  }

  
  
  
  
  Future<void> toggleSpecialFollow() async {
    final info = roomInfo;
    final id = _favoriteRoomId(info);
    if (info == null || id == null) {
      AppSnackbar.show('操作失败', '还没有拿到直播间信息，稍后再试');
      return;
    }

    final next = !isSpecialFollowed;

    if (!FavoriteStore.instance.contains(site, id)) {
      
      await FavoriteStore.instance.add(
        FavoriteRoom(
          roomId: id,
          fakeRoomId: info.fake_room_id,
          uid: info.uid,
          roomName: info.room_name ?? '',
          ownerName: info.owner_name ?? '',
          ownerProfileUrl: info.owner_profile_url ?? '',
          site: site,
          specialFollowed: true,
        ),
      );
      isFavorited = true;
      isSpecialFollowed = true;
      
      return;
    }

    await FavoriteStore.instance.setSpecialFollowed(site, id, next);
    isSpecialFollowed = next;
    
    isFavorited = true;
    
  }

  

  
  void _scheduleReconnect(String reason) {
    if (_disposed) return;
    if (_reconnectTimer != null) return; 
    if (_userPaused) return; 
    if (isSwitchingQuality) return; 
    if (isLoading) return; 
    if (roomInfo == null && !_hasPlayedOnce) return; 
    
    
    
    
    if (roomShowStatus != null) return;

    
    
    final startedAt = _roundStartedAt;
    if (startedAt != null && DateTime.now().difference(startedAt) >= _kStablePlaybackThreshold) {
      _reconnectAttempts = 0;
    }
    
    
    
    
    _roundStartedAt = null;

    if (_reconnectAttempts >= _kMaxReconnectAttempts) {
      debugPrint('[$runtimeType] $reason，但重连次数已达上限($_kMaxReconnectAttempts)，放弃');
      playError = '直播流已中断，请点击重试';
      return;
    }

    _reconnectAttempts++;
    
    final seconds = 1 << (_reconnectAttempts - 1).clamp(0, 3).toInt();
    debugPrint('[$runtimeType] $reason ⇒ 第 $_reconnectAttempts/$_kMaxReconnectAttempts 次重连，${seconds}s 后重取地址');

    _reconnectTimer = Timer(Duration(seconds: seconds), () {
      _reconnectTimer = null;
      unawaited(_reconnectStream());
    });
  }

  
  
  
  
  Future<void> _reconnectStream() async {
    if (_disposed) return;
    
    
    
    if (isLoading) return;
    debugPrint('[$runtimeType] 开始重连：重新获取直播间信息以换取新的播放地址');
    
    
    await _initBackendLogic();
    if (_disposed) return;
    
    
    if (loadError != null) {
      debugPrint('[$runtimeType] 重连拉取房间信息失败: ${loadError}');
      _scheduleReconnect('重连失败');
    }
  }

  

  
  Future<void> _openCurrentStream() async {
    final stream = playingStream;
    if (stream == null) {
      playError = '没有可用的播放地址（可能未开播）';
      return;
    }

    final url = _pickPlayableUrl(stream, currentLine);
    
    if (url == null) {
      playError = '当前清晰度没有可用的线路';
      return;
    }

    playError = null;
    
    debugPrint('[$runtimeType] 起播: ${stream.name} -> $url');

    final epoch = ++_openEpoch;
    _videoStatsTimer?.cancel();
    _videoStatsTimer = null;
    
    
    _roundStartedAt = DateTime.now();

    
    await _awaitRenderContextReady();
    if (_disposed) return;
    
    
    if (epoch != _openEpoch) {
      debugPrint('[$runtimeType] 起播已被更新的请求取代，放弃本次(epoch=$epoch, now=$_openEpoch)');
      return;
    }
    try {
      
      
      await player.open(Media(url, httpHeaders: roomInfo?.http_header), play: true).timeout(_kOpenTimeout);
      
      
      
      
      
      
      
      
      
      try {
        await player.setVolume(volume).timeout(const Duration(seconds: 2));
      } catch (e) {
        debugPrint('[$runtimeType] open 后补写音量失败/超时，忽略: $e');
      }
    } on TimeoutException {
      
      playError = '打开播放器超时（原生渲染未就绪，画面可能仍是黑的）';
      debugPrint('[$runtimeType] player.open 超过 ${_kOpenTimeout.inSeconds}s 未返回，放弃等待继续后续流程');
    } catch (e) {
      playError = '播放失败: $e';
      debugPrint('[$runtimeType] 播放失败: $e');
    }

    
    unawaited(_probeFirstFrame(epoch));
    _startVideoStats(epoch);
  }

  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  Future<void> _awaitRenderContextReady() async {
    if (_disposed) return;

    
    
    
    
    try {
      await _videoSurfaceLaidOut.future.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      if (!_disposed) {
        debugPrint('[$runtimeType] 等待视频区域布局超时(3s)，继续等渲染上下文');
      }
    }
    if (_disposed) return;

    
    
    
    
    
    
    
    
    
    
    
    
    
    try {
      await _videoControllerReady.future.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      if (!_disposed) {
        debugPrint('[$runtimeType] 等待 VideoController 创建超时(3s)，继续尝试等纹理');
      }
    }
    if (_disposed) return;

    
    final vc = _videoController;
    if (vc != null && vc.id.value == null) {
      final ready = Completer<void>();
      void onIdChanged() {
        if (vc.id.value != null && !ready.isCompleted) ready.complete();
      }

      vc.id.addListener(onIdChanged);
      try {
        await ready.future.timeout(const Duration(seconds: 3));
      } on TimeoutException {
        if (!_disposed) {
          debugPrint('[$runtimeType] 等待纹理 ID 超时(3s)，仍继续起播');
        }
      } finally {
        vc.id.removeListener(onIdChanged);
      }
    }
    if (_disposed) return;
  }

  
  
  
  
  static String? _pickPlayableUrl(LiveStreamInfo stream, [int? lineIndex]) {
    final candidates = _sortLines(stream);
    if (candidates.isEmpty) return null;

    if (lineIndex != null && lineIndex >= 0 && lineIndex < candidates.length) {
      return candidates[lineIndex].$3;
    }
    return candidates.first.$3;
  }

  
  
  static List<(LIVE_PROTOCOL_E?, LIVE_CODEC_E?, String)> _sortLines(LiveStreamInfo stream) {
    final candidates = stream.stream_url.where((u) => u.$3.isNotEmpty).toList();
    if (candidates.length < 2) return candidates;

    candidates.sort((a, b) {
      
      
      final byCompat = _compatRank(a.$1, a.$2).compareTo(_compatRank(b.$1, b.$2));
      if (byCompat != 0) return byCompat;
      
      final byProtocol = _protocolRank(a.$1).compareTo(_protocolRank(b.$1));
      if (byProtocol != 0) return byProtocol;
      return _codecRank(a.$2).compareTo(_codecRank(b.$2));
    });
    return candidates;
  }

  
  
  
  
  
  
  
  static int _compatRank(LIVE_PROTOCOL_E? protocol, LIVE_CODEC_E? codec) {
    final isModernCodec =
        codec == LIVE_CODEC_E.LIVE_PROTOCOL_HEVC_H265 || codec == LIVE_CODEC_E.LIVE_PROTOCOL_AV1;
    if (!isModernCodec) return 0;
    return protocol == LIVE_PROTOCOL_E.LIVE_PROTOCOL_HLS_FMP4 ? 0 : 1;
  }

  
  static int _protocolRank(LIVE_PROTOCOL_E? protocol) {
    switch (protocol) {
      case LIVE_PROTOCOL_E.LIVE_PROTOCOL_HTTP_FLV:
        return 0;
      case null:
      case LIVE_PROTOCOL_E.LIVE_PROTOCOL_HLS_TS:
        return 1;
      case LIVE_PROTOCOL_E.LIVE_PROTOCOL_HLS_FMP4:
        return 2;
    }
  }

  
  static int _codecRank(LIVE_CODEC_E? codec) {
    switch (codec) {
      case null:
      case LIVE_CODEC_E.LIVE_CODEC_AVC_H264:
        return 0;
      case LIVE_CODEC_E.LIVE_PROTOCOL_HEVC_H265:
        return 1;
      case LIVE_CODEC_E.LIVE_PROTOCOL_AV1:
        return 2;
    }
  }

  
  Future<void> switchQuality(LIVE_VIDEO_QUALITY quality) async {
    if (isSwitchingQuality) return;
    if (quality == LIVE_VIDEO_QUALITY.UNKNOWN) return;
    if (currentQuality == quality) return;

    isSwitchingQuality = true;
    try {
      
      if (!(roomDetail?.roomInfo.video_set[quality]?.stream_url.isNotEmpty ?? false)) {
        final ok = await _fetchStreamForQuality(quality);
        if (!ok) {
          AppSnackbar.show('切换画质失败', '${qualityName(quality)} 暂时没有可用线路');
          return;
        }
      }

      selectedQuality = quality;
      
      
      selectedLine = 0;
      await _openCurrentStream();
    } finally {
      isSwitchingQuality = false;
    }
  }

  
  
  
  
  

  
  
  int _selectedLine = 0;
  int get selectedLine => _selectedLine;
  set selectedLine(int v) {
    if (_selectedLine == v) return;
    _selectedLine = v;
    notifyListeners();
  }

  
  List<(LIVE_PROTOCOL_E?, LIVE_CODEC_E?, String)> get availableLines {
    final stream = playingStream;
    if (stream == null) return const [];
    return _sortLines(stream);
  }

  
  int get currentLine {
    final count = availableLines.length;
    if (count == 0) return 0;
    
    return selectedLine.clamp(0, count - 1).toInt();
  }

  
  String lineName(int index) {
    final lines = availableLines;
    if (index < 0 || index >= lines.length) return '线路${index + 1}';
    final (protocol, codec, _) = lines[index];
    final detail = _lineDetailName(protocol, codec);
    return detail.isEmpty ? '线路${index + 1}' : '线路${index + 1} $detail';
  }

  
  static String _lineDetailName(LIVE_PROTOCOL_E? protocol, LIVE_CODEC_E? codec) {
    final parts = <String>[];
    if (protocol != null) {
      switch (protocol) {
        case LIVE_PROTOCOL_E.LIVE_PROTOCOL_HTTP_FLV:
          parts.add('FLV');
        case LIVE_PROTOCOL_E.LIVE_PROTOCOL_HLS_TS:
          parts.add('HLS');
        case LIVE_PROTOCOL_E.LIVE_PROTOCOL_HLS_FMP4:
          parts.add('HLS-fMP4');
      }
    }
    if (codec != null) {
      switch (codec) {
        case LIVE_CODEC_E.LIVE_CODEC_AVC_H264:
          parts.add('H.264');
        case LIVE_CODEC_E.LIVE_PROTOCOL_HEVC_H265:
          parts.add('H.265');
        case LIVE_CODEC_E.LIVE_PROTOCOL_AV1:
          parts.add('AV1');
      }
    }
    return parts.join(' · ');
  }

  
  Future<void> switchLine(int index) async {
    if (isSwitchingQuality) return;

    final count = availableLines.length;
    if (count == 0 || index < 0 || index >= count) return;
    
    if (index == currentLine) return;

    isSwitchingQuality = true;
    try {
      selectedLine = index;
      await _openCurrentStream();
    } finally {
      isSwitchingQuality = false;
    }
  }

  
  Future<bool> _fetchStreamForQuality(LIVE_VIDEO_QUALITY quality) async {
    final source = _source;
    if (source == null) return false;

    try {
      
      
      final stream = await source.fetchStream(roomId, quality);
      return _adoptFetchedStream(quality, stream);
    } catch (e) {
      debugPrint('[$runtimeType] 重取清晰度失败($quality): $e');
      return false;
    }
  }

  
  
  
  
  
  bool _adoptFetchedStream(LIVE_VIDEO_QUALITY quality, LiveStreamInfo? stream) {
    if (stream == null || stream.stream_url.isEmpty) return false;

    final room = roomDetail?.roomInfo;
    if (room != null && !identical(room.video_set[quality], stream)) {
      room.video_set[quality] = stream;
    }
    return true;
  }

  

  
  Future<void> setVolume(double value) async {
    final v = value.clamp(0.0, 100.0).toDouble();
    volume = v;
    if (v > 0) _lastVolume = v;
    await player.setVolume(v);
  }

  
  Future<void> toggleMute() async {
    if (volume > 0) {
      _lastVolume = volume;
      await setVolume(0);
    } else {
      await setVolume(_lastVolume <= 0 ? 100 : _lastVolume);
    }
  }

  
  Future<void> togglePlay() async {
    
    final playing = player.state.playing;
    if (playing) {
      
      _userPaused = true;
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      await player.pause();
    } else {
      _userPaused = false;
      await player.play();
    }
  }

  void toggleDanmaku() {
    isDanmakuOn = !isDanmakuOn;
  }

  void setShowControls(bool show) {
    if (_disposed) return;
    
    
    if (!show && isQualityMenuOpen) return;

    showControls = show;
    if (!show) {
      _hideControlsTimer?.cancel();
      _hideControlsTimer = null;
      _controlsIdleClock.stop();
      return;
    }

    
    
    _controlsIdleClock
      ..reset()
      ..start();
    _hideControlsTimer ??= Timer(_kControlsAutoHideDelay, _hideControlsWhenIdle);
  }

  void _hideControlsWhenIdle() {
    _hideControlsTimer = null;
    if (_disposed || !showControls) return;
    if (isQualityMenuOpen) {
      _hideControlsTimer = Timer(_kControlsAutoHideDelay, _hideControlsWhenIdle);
      return;
    }
    final remaining = _kControlsAutoHideDelay - _controlsIdleClock.elapsed;
    if (remaining > Duration.zero) {
      _hideControlsTimer = Timer(remaining, _hideControlsWhenIdle);
      return;
    }
    _controlsIdleClock.stop();
    showControls = false;
  }

  
  
  
  
  void toggleControls() {
    if (showControls) {
      setShowControls(false);
    } else {
      setShowControls(true);
    }
  }

  
  void onVideoTap() {
    if (_disposed || _isTogglingFullscreen) return;
    toggleControls();
  }

  void onVideoDoubleTap() {
    if (_disposed || _isTogglingFullscreen) return;
    exitImmersiveMode();
  }

  
  void setQualityMenuOpen(bool open) {
    isQualityMenuOpen = open;
    setShowControls(true);
  }

  
  bool _isFullscreen = false;
  bool get isFullscreen => _isFullscreen;
  set isFullscreen(bool v) {
    if (_isFullscreen == v) return;
    _isFullscreen = v;
    notifyListeners();
  }

  
  bool _isFitWindow = false;
  bool get isFitWindow => _isFitWindow;
  set isFitWindow(bool v) {
    if (_isFitWindow == v) return;
    _isFitWindow = v;
    notifyListeners();
  }

  
  String get_clarity_vido_play_url() {
    final stream = playingStream;
    if (stream == null) return '';

    
    final url = _pickPlayableUrl(stream, currentLine);
    return url ?? '';
  }

  
  Future<void> refreshStream() async {
    if (isLoading) return;
    
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    playError = null;
    await reload();
  }

  
  Future<void> toggleFitWindow() {
    return _changeDisplayMode(fullscreen: false, fitWindow: !isFitWindow);
  }

  
  
  
  
  
  
  bool _isTogglingFullscreen = false;
  bool _changingToFullscreen = false;

  
  
  static Future<void> _windowFullscreenOperations = Future<void>.value();
  static const MethodChannel _windowsWindowChannel = MethodChannel('window_manager');

  
  
  
  
  
  
  
  
  
  
  
  
  
  Future<void> toggleFullscreen() async {
    await _changeDisplayMode(fullscreen: !isFullscreen, fitWindow: false);
  }

  Future<void> _changeDisplayMode({required bool fullscreen, required bool fitWindow}) async {
    if (_disposed || _isTogglingFullscreen) return;
    if (_isFullscreen == fullscreen && _isFitWindow == fitWindow) return;
    final windowChanged = _isFullscreen != fullscreen;
    _isTogglingFullscreen = true;
    _changingToFullscreen = fullscreen;
    _suspendDanmakuForTransition();
    try {
      
      
      await Future<void>.delayed(Duration.zero);
      if (_disposed) return;
      if (PlatformSupport.isDesktop) {
        
        
        _applyDisplayState(fullscreen: fullscreen, fitWindow: fitWindow);
        WidgetsBinding.instance.ensureVisualUpdate();
        if (windowChanged) await _setWindowFullscreen(fullscreen);
        if (_disposed) return;
      } else {
        if (windowChanged) await _setLandscapeOrientation(fullscreen);
        if (_disposed) return;
        _applyDisplayState(fullscreen: fullscreen, fitWindow: fitWindow);
      }
      if (_disposed) return;

      
      
      await Future<void>.delayed(Duration.zero);
      if (!_disposed) WidgetsBinding.instance.ensureVisualUpdate();
    } catch (e) {
      if (!_disposed) debugPrint('[$runtimeType] 切换显示模式等待失败: $e');
    } finally {
      _isTogglingFullscreen = false;
      _changingToFullscreen = false;
      
      
      if (!_disposed) _resumeDanmakuForTransition();
    }
  }

  void _applyDisplayState({required bool fullscreen, required bool fitWindow}) {
    _isFullscreen = fullscreen;
    _isFitWindow = fitWindow;
    notifyListeners();
    if (fullscreen || fitWindow) setShowControls(true);
    unawaited(WakelockPlus.toggle(enable: fullscreen || fitWindow));
  }

  
  
  
  
  
  
  final int _textureRefreshTick = 0;
  int get textureRefreshTick => _textureRefreshTick;

  
  
  
  
  
  
  
  
  Future<void> _setLandscapeOrientation(bool landscape) async {
    if (PlatformSupport.isDesktop) return;

    try {
      if (landscape) {
        
        await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
        
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        
        await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
        
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
    } catch (e) {
      debugPrint('[$runtimeType] 切换屏幕方向失败: $e');
    }
  }

  
  Future<void> exitFullscreenIfNeeded() async {
    if (!isFullscreen) return;
    await _changeDisplayMode(fullscreen: false, fitWindow: false);
  }

  
  
  
  
  
  void exitImmersiveMode() {
    if (isFullscreen) {
      unawaited(toggleFullscreen());
    } else if (isFitWindow) {
      unawaited(toggleFitWindow());
    }
  }

  
  
  
  
  Future<void> _setWindowFullscreen(bool full) async {
    
    
    
    if (!PlatformSupport.supportsWindowManager) return;

    
    
    final operation = _windowFullscreenOperations
        .then((_) async {
          if (PlatformSupport.isWindows) {
            
            
            
            await _windowsWindowChannel.invokeMethod<void>('setFullScreen', {'isFullScreen': full});
          } else {
            await windowManager.setFullScreen(full);
          }
        })
        .timeout(const Duration(seconds: 3));
    _windowFullscreenOperations = operation.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    try {
      await operation;
    } catch (e) {
      debugPrint('[$runtimeType] 设置窗口全屏失败/超时: $e');
    }
  }

  
  
  
  
  void _restoreWindowOnLeave() {
    final restoreFullscreen = _isFullscreen || (_isTogglingFullscreen && _changingToFullscreen);
    _isFitWindow = false;
    _isFullscreen = false;
    
    unawaited(WakelockPlus.disable());
    if (!restoreFullscreen) return;
    
    unawaited(_setLandscapeOrientation(false));
    unawaited(_setWindowFullscreen(false));
  }
}
