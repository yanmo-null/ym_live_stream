import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';


class RecordPlaybackController {
  RecordPlaybackController(
    this.player, {
    this.timeout = const Duration(seconds: 15),
  }) {
    final native = _native;
    if (native != null) {
      _loadHook = () async {
        if (_disposed) return;
        
        
        
        
        
        
        
        if (!_preloadAudio || _audioUrl == null || _audioUrl!.isEmpty) return;
        await native.setProperty(
          'file-local-options/audio-files',
          audioFilesValue(
            _audioUrl!,
            windows: Platform.isWindows,
          ),
          waitForInitialization: false,
        );
      };
      native.onLoadHooks.add(_loadHook!);
    }
    _errorSubscription = player.stream.error.listen((message) {
      _lastDiagnostic = message;
    });
    _logSubscription = player.stream.log.listen((message) {
      if (message.level == 'error' || message.level == 'fatal') {
        
        
        _lastDiagnostic = '${message.prefix}: ${message.text.trim()}';
        debugPrint('[RecordPlayback] $_lastDiagnostic');
      }
    });
  }

  final Player player;
  final Duration timeout;
  Future<void> _operations = Future<void>.value();
  Future<bool>? _seekTask;
  Future<void> Function()? _loadHook;
  StreamSubscription<String>? _errorSubscription;
  StreamSubscription<PlayerLog>? _logSubscription;
  String? _videoUrl;
  String? _audioUrl;
  Map<String, String> _headers = const {};
  Duration _duration = Duration.zero;
  Duration? _nextSeek;
  String? _lastDiagnostic;
  String? error;
  int _generation = 0;
  int _seekGeneration = 0;
  bool _disposed = false;
  bool _preloadAudio = false;
  bool _ready = false;

  bool get isReady => _ready && !_disposed;
  NativePlayer? get _native {
    final platform = player.platform;
    return platform is NativePlayer ? platform : null;
  }

  
  @visibleForTesting
  static String audioFilesValue(String url, {required bool windows}) {
    final separator = windows ? ';' : ':';
    return url.replaceAll(separator, '\\$separator');
  }

  void invalidate() {
    _generation++;
    _nextSeek = null;
    _ready = false;
  }

  Future<bool> open(
    String videoUrl, {
    String? audioUrl,
    Map<String, String> headers = const {},
    Duration start = Duration.zero,
    bool play = true,
  }) {
    invalidate();
    final generation = _generation;
    return _enqueue(() async {
      if (!_active(generation)) return false;
      _videoUrl = videoUrl;
      _audioUrl = audioUrl == null || audioUrl.isEmpty ? null : audioUrl;
      _headers = Map<String, String>.of(headers);
      error = null;
      try {
        return await _openAt(start, play: play, generation: generation);
      } catch (failure) {
        if (_active(generation)) error = failure.toString();
        return false;
      }
    });
  }

  Future<bool> seek(Duration target) {
    if (_disposed ||
        _videoUrl == null ||
        (!_ready && _seekTask == null) ||
        (_seekTask != null && _seekGeneration != _generation)) {
      return Future<bool>.value(false);
    }
    _nextSeek = _bound(target);
    if (_seekTask != null) return _seekTask!;
    final generation = _generation;
    _seekGeneration = generation;
    _seekTask = _enqueue(() async {
      try {
        final wasPlaying = player.state.playing;
        while (_active(generation) && _nextSeek != null) {
          final destination = _nextSeek!;
          _nextSeek = null;
          _lastDiagnostic = null;
          error = null;
          var succeeded = false;
          try {
            if (_native != null) {
              
              
              succeeded = await _openAt(
                destination,
                play: wasPlaying,
                generation: generation,
              );
            } else {
              await player.seek(destination);
              succeeded = await _waitUntil(() => _at(destination), generation);
            }
          } catch (failure) {
            error = failure.toString();
          }
          if (!_active(generation)) return false;
          
          if (!succeeded && _native == null && _nextSeek == null) {
            try {
              succeeded = await _openAt(
                destination,
                play: wasPlaying,
                generation: generation,
              );
            } catch (failure) {
              error = failure.toString();
            }
          }
          if (!succeeded && _nextSeek == null) {
            final originalError = error;
            var restored = false;
            if (_native != null) {
              try {
                
                
                restored = await _openAt(
                  Duration.zero,
                  play: wasPlaying,
                  generation: generation,
                );
              } catch (_) {
                
              }
            }
            if (!_active(generation)) return false;
            if (_nextSeek != null) continue;
            _ready = restored;
            error = originalError;
            return false;
          }
          if (succeeded) error = null;
        }
        return _active(generation);
      } finally {
        _seekTask = null;
      }
    });
    return _seekTask!;
  }

  Future<void> _configure() async {
    final native = _native;
    if (native == null) return;
    
    
    await native.setProperty('cache-on-disk', 'no');
    await native.setProperty('cache', 'yes');
    await native.setProperty('demuxer-max-bytes', '${32 * 1024 * 1024}');
    await native.setProperty('demuxer-max-back-bytes', '${32 * 1024 * 1024}');
    await native.setProperty('network-timeout', '15');
    
    
    await native.setProperty('stream-lavf-o', '');
  }

  Future<bool> _openAt(
    Duration start, {
    required bool play,
    required int generation,
  }) async {
    if (!_active(generation)) return false;
    _ready = false;
    await _configure();
    if (!_active(generation)) return false;
    _lastDiagnostic = null;
    _preloadAudio =
        _native != null && _audioUrl != null && start > Duration.zero;
    final playImmediately = play && start == Duration.zero;
    debugPrint(
      '[RecordPlayback] open startMs=${start.inMilliseconds} '
      'preloadAudio=$_preloadAudio play=$play '
      'videoHost=${Uri.tryParse(_videoUrl!)?.host ?? ''} '
      'audioHost=${Uri.tryParse(_audioUrl ?? '')?.host ?? ''}',
    );
    await player.open(
      Media(
        _videoUrl!,
        httpHeaders: _headers,
        start: start > Duration.zero ? start : null,
      ),
      play: playImmediately,
    );
    if (!_active(generation)) return false;
    if (!_preloadAudio && _audioUrl != null) {
      if (!await _waitUntil(() => _tracksReady(audio: false), generation)) {
        return false;
      }
      await player.setAudioTrack(AudioTrack.uri(_audioUrl!));
      if (!_active(generation)) return false;
      
      if (_native == null && start > Duration.zero) await player.seek(start);
    }
    if (!await _waitUntil(
      () async {
        
        
        if (playImmediately) {
          return await _tracksReady() && await _settled();
        }
        return _at(start);
      },
      generation,
    )) {
      return false;
    }
    _duration = player.state.duration;
    _ready = true;
    if (play && !playImmediately) await player.play();
    return _active(generation);
  }

  Future<bool> _tracksReady({bool? audio}) async {
    if (player.state.duration <= Duration.zero) return false;
    final needsAudio = audio ?? (_audioUrl != null);
    final native = _native;
    if (native != null) {
      final videoId = await native.getProperty('current-tracks/video/id');
      if (int.tryParse(videoId) == null) return false;
      if (!needsAudio) return true;
      final audioId = await native.getProperty('current-tracks/audio/id');
      final external = await native.getProperty(
        'current-tracks/audio/external',
      );
      return int.tryParse(audioId) != null && external == 'yes';
    }
    final tracks = player.state.tracks;
    final hasVideo = tracks.video.any(
      (track) => int.tryParse(track.id) != null,
    );
    final hasAudio = tracks.audio.any(
      (track) => int.tryParse(track.id) != null,
    );
    return hasVideo && (!needsAudio || hasAudio);
  }

  Future<bool> _at(Duration target) async {
    if (!await _tracksReady() || !await _settled()) return false;
    final native = _native;
    var positionMs = player.state.position.inMilliseconds.toDouble();
    if (native != null) {
      final seconds = double.tryParse(await native.getProperty('time-pos'));
      if (seconds == null) return false;
      positionMs = seconds * 1000;
    }
    return (positionMs - target.inMilliseconds).abs() <= 1000;
  }

  Future<bool> _settled() async {
    final native = _native;
    if (native != null) {
      return await native.getProperty('seeking') == 'no';
    }
    return !player.state.buffering;
  }

  Future<bool> _waitUntil(
    Future<bool> Function() condition,
    int generation,
  ) async {
    final elapsed = Stopwatch()..start();
    while (_active(generation) && elapsed.elapsed < timeout) {
      if (await condition()) return _active(generation);
      
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!_active(generation)) return false;
    throw TimeoutException(
      'Media tracks or seek position did not become ready'
          '${_lastDiagnostic == null ? '' : '; last diagnostic: $_lastDiagnostic'}',
      timeout,
    );
  }

  Duration _bound(Duration target) {
    
    final maximum = _duration > const Duration(milliseconds: 200)
        ? _duration - const Duration(milliseconds: 200)
        : Duration.zero;
    return Duration(
      microseconds: target.inMicroseconds.clamp(0, maximum.inMicroseconds),
    );
  }

  bool _active(int generation) => !_disposed && generation == _generation;

  Future<bool> _enqueue(Future<bool> Function() operation) {
    final result = _operations.then((_) => operation());
    _operations = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<void> dispose() async {
    _disposed = true;
    invalidate();
    if (_loadHook != null) _native?.onLoadHooks.remove(_loadHook);
    await _errorSubscription?.cancel();
    await _logSubscription?.cancel();
  }
}
