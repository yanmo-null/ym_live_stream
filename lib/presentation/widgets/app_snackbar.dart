import 'dart:async';

import 'package:flutter/material.dart';

import 'package:ym_live_stream/presentation/app_router.dart';










class AppSnackbar {
  AppSnackbar._();

  
  static const double _width = 320;

  
  static const double _bottomOffset = 96;

  
  static OverlayEntry? _entry;
  static Timer? _timer;

  
  
  
  static void show(String title, String message, {Duration duration = const Duration(seconds: 2), bool isError = false}) {
    
    dismiss();

    
    
    
    
    final overlay = AppRouter.rootNavigatorKey.currentState?.overlay;
    if (overlay == null) return;

    final entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 0,
        right: 0,
        bottom: _bottomOffset,
        child: IgnorePointer(
          child: Center(
            
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(offset: Offset(0, (1 - t) * 10), child: child),
              ),
              child: _buildCard(title: title, message: message, isError: isError),
            ),
          ),
        ),
      ),
    );

    _entry = entry;
    overlay.insert(entry);

    _timer = Timer(duration, dismiss);
  }

  
  static void dismiss() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }

  
  static Widget _buildCard({required String title, required String message, required bool isError}) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: _width,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          
          
          
          color: (isError ? const Color(0xFF3A1414) : Colors.black).withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.3,
                fontWeight: FontWeight.w600,
                
                color: isError ? const Color(0xFFFFB4AB) : Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: isError ? const Color(0xFFFFB4AB).withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.72),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
