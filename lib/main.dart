import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:window_manager/window_manager.dart';

import 'dart:async';

import 'package:hive_flutter/hive_flutter.dart';

import 'package:ym_live_stream/features/favorite_store.dart';
import 'package:ym_live_stream/contract/live_models.dart';

import 'package:ym_live_stream/core/platform_support.dart';
import 'package:ym_live_stream/core/route_path.dart';

import 'package:ym_live_stream/contract/auth_source.dart';
import 'package:ym_live_stream/contract/live_source.dart';

import 'package:ym_live_stream/presentation/app_router.dart';
import 'package:ym_live_stream/presentation/favorites_scope.dart';
import 'package:ym_live_stream/presentation/settings_scope.dart';
import 'package:ym_live_stream/presentation/widgets/update_dialog.dart';

Future<void> main() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      debugPrint('[BOOT] 1. binding 就绪');

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        debugPrint('[BOOT][FATAL] Flutter 异常: ${details.exception}\n${details.stack}');
      };
      ErrorWidget.builder = (FlutterErrorDetails details) {
        debugPrint('[BOOT][FATAL] 组件构建失败: ${details.exception}\n${details.stack}');
        return _WidgetErrorView('${details.exception}\n\n${details.stack ?? ''}');
      };

      
      
      debugPrint('[BOOT] 2. 准备 Hive.initFlutter()');
      await Hive.initFlutter();
      debugPrint('[BOOT] 3. Hive 就绪');
      await FavoriteStore.instance.init();
      debugPrint('[BOOT] 4. FavoriteStore 就绪');

      
      debugPrint('[BOOT] 5. MediaKit.ensureInitialized()');
      MediaKit.ensureInitialized();

      debugPrint('[BOOT] 5.1 已注册后端: ${LiveSourceRegistry.registeredCount} 个平台');

      
      if (PlatformSupport.supportsWindowManager) {
        await windowManager.ensureInitialized();
        if (PlatformSupport.isLinux) {
          await windowManager.show();
          await windowManager.focus();
        } else {
          const windowOptions = WindowOptions(size: Size(1280, 800), minimumSize: Size(960, 600), center: true, title: 'YM Live Stream');
          
          windowManager.waitUntilReadyToShow(windowOptions, () async {
            await windowManager.show();
            await windowManager.focus();
          });
        }
      }

      debugPrint('[BOOT] 6. 准备 runApp');
      runApp(const YMLiveStream());
      debugPrint('[BOOT] 7. runApp 已调用');

      
      maybeCheckUpdateOnStartup();
    },
    (error, stack) {
      
      debugPrint('[BOOT][FATAL] 未捕获异常: $error\n$stack');
    },
  );
}

class DevBoot {
  static const bool enabled = false; 
  static const int roomId = 6925114;
  static const LIVE_SITE_E site = LIVE_SITE_E.LIVE_SITE_DOUYU;
  static String get bootRoute => '${RoutePath.p_liveroom_deep.replaceFirst(':roomId', '$roomId')}?site=${site.name}';
}

class YMLiveStream extends StatelessWidget {
  const YMLiveStream({super.key});

  
  @override
  Widget build(BuildContext context) {
    
    
    return MaterialApp.router(
      title: 'YMLive Demo',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple)),
      routerConfig: AppRouter.router,
      builder: (context, child) {
        final content = FlutterSmartDialog(child: child ?? const SizedBox.shrink());
        return SettingsScope(child: FavoritesScope(child: content));
      },
    );
  }
}

class _WidgetErrorView extends StatelessWidget {
  final String message;

  const _WidgetErrorView(this.message);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '页面渲染出错',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red),
              ),
              const SizedBox(height: 12),
              SelectableText(message, style: const TextStyle(fontSize: 12, height: 1.5, color: Colors.black87)),
            ],
          ),
        ),
      ),
    );
  }
}
