import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:ym_live_stream/features/danmaku_message.dart';









class DanmakuOverlay extends StatefulWidget {
  
  
  
  
  final List<DanmakuMessage> messages;

  
  final double fontSize;

  
  final int maxOnScreen;

  
  
  
  
  final Duration flightDuration;

  
  final bool active;

  const DanmakuOverlay({
    super.key,
    required this.messages,
    required this.fontSize,
    required this.maxOnScreen,
    this.flightDuration = const Duration(seconds: 12),
    this.active = true,
  });

  @override
  State<DanmakuOverlay> createState() => _DanmakuOverlayState();
}


class _FlyingItem {
  _FlyingItem({required this.id, required this.text, required this.lane, required this.startedAt, required this.width, required this.child});

  
  final int id;

  final String text;

  
  final int lane;

  
  final Duration startedAt;

  
  final double width;

  final Widget child;
}

class _DanmakuOverlayState extends State<DanmakuOverlay> with SingleTickerProviderStateMixin {
  
  late final Ticker _ticker;
  final ValueNotifier<Duration> _clock = ValueNotifier<Duration>(Duration.zero);

  
  final List<_FlyingItem> _flying = [];

  
  int _nextId = 0;

  
  int _laneCount = 0;

  
  double _viewWidth = 0;

  
  
  
  static const int _kMaxBurstPerFrame = 4;

  
  
  
  
  static const Duration _kMaxDanmakuAge = Duration(seconds: 10);

  
  
  
  
  
  
  
  String? _lastEmittedKey;

  
  
  
  
  
  Duration _lastBookkeepAt = Duration.zero;
  static const Duration _kBookkeepInterval = Duration(milliseconds: 60);

  
  Duration _lastClockAt = Duration.zero;
  static const int _kClockIntervalUs = 33000;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (!widget.active && widget.messages.isNotEmpty) {
      _lastEmittedKey = _keyOf(widget.messages.last);
    }
  }

  
  static String _keyOf(DanmakuMessage m) => '${m.receivedAt.microsecondsSinceEpoch}|${m.content}';

  @override
  void didUpdateWidget(covariant DanmakuOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    
    if (!widget.active) {
      _lastEmittedKey = widget.messages.isEmpty ? null : _keyOf(widget.messages.last);
      _stopTicker();
      return;
    }

    
    
    
    if (widget.messages.isEmpty) {
      _lastEmittedKey = null;
      _flying.clear();
    }

    final limit = math.max(0, widget.maxOnScreen);
    if (_flying.length > limit) {
      _flying.removeRange(limit, _flying.length);
    }
    if (widget.fontSize != oldWidget.fontSize) {
      final lineHeight = widget.fontSize * 1.5;
      if (!lineHeight.isFinite || lineHeight <= 0) {
        _flying.clear();
      } else {
        for (var i = 0; i < _flying.length; i++) {
          final item = _flying[i];
          _flying[i] = _FlyingItem(
            id: item.id,
            text: item.text,
            lane: item.lane,
            startedAt: item.startedAt,
            width: _estimateWidth(item.text),
            child: _buildText(item.id, item.text),
          );
        }
      }
    }

    
    _syncTicker();
  }

  void _stopTicker() {
    if (_ticker.isActive) _ticker.stop();
    
    _flying.clear();
    _lastClockAt = Duration.zero;
    _lastBookkeepAt = Duration.zero;
  }

  void _syncTicker() {
    final lineHeight = widget.fontSize * 1.5;
    if (!widget.active || _viewWidth <= 0 || _laneCount <= 0 ||
        !lineHeight.isFinite || lineHeight <= 0 || widget.maxOnScreen <= 0 ||
        widget.flightDuration.inMicroseconds <= 0) {
      _stopTicker();
      return;
    }
    if (_flying.isEmpty && _firstPendingIndex() >= widget.messages.length) {
      _stopTicker();
      return;
    }
    if (!_ticker.isActive) {
      
      _lastClockAt = const Duration(microseconds: -_kClockIntervalUs);
      _lastBookkeepAt = Duration.zero - _kBookkeepInterval;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (!widget.active) return;

    
    if ((elapsed - _lastClockAt).inMicroseconds >= _kClockIntervalUs) {
      _lastClockAt = elapsed;
      _clock.value = elapsed;
    }

    
    
    if (elapsed - _lastBookkeepAt < _kBookkeepInterval) return;
    _lastBookkeepAt = elapsed;

    final flightUs = widget.flightDuration.inMicroseconds;
    final previousCount = _flying.length;
    _flying.removeWhere((item) => (elapsed - item.startedAt).inMicroseconds >= flightUs);
    final removedAny = _flying.length != previousCount;
    final emittedAny = _pumpNewMessages(elapsed);

    
    if (removedAny || emittedAny) {
      if (mounted) setState(() {});
    }
    _syncTicker();
  }

  int _firstPendingIndex() {
    final pool = widget.messages;
    final lastKey = _lastEmittedKey;
    if (lastKey != null) {
      for (var i = pool.length - 1; i >= 0; i--) {
        if (_keyOf(pool[i]) == lastKey) {
          return i + 1;
        }
      }
    }
    
    return 0;
  }

  
  bool _pumpNewMessages(Duration now) {
    final pool = widget.messages;
    if (pool.isEmpty) return false;
    final start = _firstPendingIndex();

    
    
    final wallNow = DateTime.now();

    var emitted = 0;
    for (var i = start; i < pool.length; i++) {
      if (emitted >= _kMaxBurstPerFrame) break;

      
      if (_flying.length >= widget.maxOnScreen) break;

      final msg = pool[i];

      
      
      
      
      if (wallNow.difference(msg.receivedAt) > _kMaxDanmakuAge) {
        _lastEmittedKey = _keyOf(msg);
        continue;
      }

      
      final textWidth = _estimateWidth(msg.content);
      final lane = _pickLane(textWidth, now);
      if (lane < 0) break; 

      final id = _nextId++;
      _flying.add(_FlyingItem(id: id, text: msg.content, lane: lane, startedAt: now, width: textWidth, child: _buildText(id, msg.content)));
      _lastEmittedKey = _keyOf(msg);
      emitted++;
    }
    return emitted > 0;
  }

  
  int _pickLane(double newWidth, Duration now) {
    final flightUs = widget.flightDuration.inMicroseconds;

    for (var lane = 0; lane < _laneCount; lane++) {
      double rightmostEdge = double.negativeInfinity;
      for (final item in _flying) {
        if (item.lane != lane) continue;
        if (flightUs <= 0) return lane;

        final progress = ((now - item.startedAt).inMicroseconds / flightUs).clamp(0.0, 1.0);
        
        final leftX = _viewWidth - progress * (_viewWidth + item.width);
        final edge = leftX + item.width; 
        if (edge > rightmostEdge) rightmostEdge = edge;
      }

      if (rightmostEdge == double.negativeInfinity) return lane;

      final requiredGap = newWidth + widget.fontSize;
      if (rightmostEdge < _viewWidth - requiredGap) return lane;
    }
    return -1;
  }

  
  double _estimateWidth(String text) {
    var width = 0.0;
    for (final rune in text.runes) {
      width += rune <= 0x7F ? widget.fontSize * 0.55 : widget.fontSize;
    }
    return width;
  }

  Widget _buildText(int id, String text) {
    return RepaintBoundary(
      key: ValueKey<int>(id),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: TextStyle(
          color: Colors.white,
          fontSize: widget.fontSize,
          height: 1.2,
          fontWeight: FontWeight.w600,
          
          shadows: const [
            Shadow(color: Colors.black, offset: Offset(-1, 0)),
            Shadow(color: Colors.black, offset: Offset(1, 0)),
            Shadow(color: Colors.black, offset: Offset(0, -1)),
            Shadow(color: Colors.black, offset: Offset(0, 1)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        
        final lineHeight = widget.fontSize * 1.5;
        final areaHeight = constraints.maxHeight;
        final hasArea = constraints.maxWidth.isFinite && constraints.maxWidth > 0 &&
            areaHeight.isFinite && areaHeight > 0 && lineHeight.isFinite && lineHeight > 0;
        final newWidth = hasArea ? constraints.maxWidth : 0.0;
        
        final newLaneCount = hasArea ? math.min(areaHeight / lineHeight, math.max(0, widget.maxOnScreen)).floor() : 0;

        
        
        if (newLaneCount != _laneCount || newWidth != _viewWidth) {
          if (_flying.isNotEmpty && newLaneCount > 0) {
            final maxLane = newLaneCount - 1;
            for (var i = 0; i < _flying.length; i++) {
              final item = _flying[i];
              if (item.lane > maxLane) {
                _flying[i] = _FlyingItem(id: item.id, text: item.text, lane: item.lane % newLaneCount, startedAt: item.startedAt, width: item.width, child: item.child);
              }
            }
          }
          _viewWidth = newWidth;
          _laneCount = newLaneCount;
        }

        _syncTicker();
        if (!widget.active || _viewWidth <= 0 || _laneCount <= 0) {
          return const SizedBox.shrink();
        }

        
        final items = List<_FlyingItem>.unmodifiable(_flying);
        return Flow(
          delegate: _DanmakuFlowDelegate(
            items: items,
            clock: _clock,
            viewWidth: _viewWidth,
            lineHeight: lineHeight,
            flightDuration: widget.flightDuration,
          ),
          children: [for (final item in items) item.child],
        );
      },
    );
  }
}

class _DanmakuFlowDelegate extends FlowDelegate {
  _DanmakuFlowDelegate({required this.items, required this.clock, required this.viewWidth, required this.lineHeight, required this.flightDuration}) : super(repaint: clock);

  final List<_FlyingItem> items;
  final ValueListenable<Duration> clock;
  final double viewWidth;
  final double lineHeight;
  final Duration flightDuration;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    return BoxConstraints(maxHeight: lineHeight);
  }

  @override
  void paintChildren(FlowPaintingContext context) {
    final now = clock.value;
    final flightUs = flightDuration.inMicroseconds;
    if (flightUs <= 0) return;

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final progress = ((now - item.startedAt).inMicroseconds / flightUs).clamp(0.0, 1.0);
      if (progress >= 1.0) continue;
      final size = context.getChildSize(i);
      if (size == null) continue;
      final x = viewWidth - progress * (viewWidth + item.width);
      final y = item.lane * lineHeight + (lineHeight - size.height) / 2;
      context.paintChild(i, transform: Matrix4.translationValues(x, y, 0));
    }
  }

  @override
  bool shouldRepaint(covariant _DanmakuFlowDelegate oldDelegate) {
    return !listEquals(oldDelegate.items, items) || oldDelegate.viewWidth != viewWidth ||
        oldDelegate.lineHeight != lineHeight || oldDelegate.flightDuration != flightDuration;
  }

  @override
  bool shouldRelayout(covariant _DanmakuFlowDelegate oldDelegate) => oldDelegate.lineHeight != lineHeight;
}
