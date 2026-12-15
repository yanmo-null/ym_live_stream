import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ym_live_stream/contract/auth_source.dart';
import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/core/platform_support.dart';
import 'package:ym_live_stream/core/route_path.dart';
import 'package:ym_live_stream/features/app_update.dart';
import 'package:ym_live_stream/features/favorite_store.dart';

import 'package:ym_live_stream/presentation/controller/favorites_controller.dart';
import 'package:ym_live_stream/presentation/controller/home_page_control.dart';

import 'package:ym_live_stream/presentation/controller/settings_controller.dart';
import 'package:ym_live_stream/presentation/favorites_scope.dart';
import 'package:ym_live_stream/presentation/settings_scope.dart';

import 'package:ym_live_stream/presentation/widgets/app_snackbar.dart';
import 'package:ym_live_stream/presentation/widgets/bilibili_login_dialog.dart';
import 'package:ym_live_stream/presentation/widgets/dashed_divider_with_label.dart';
import 'package:ym_live_stream/presentation/widgets/live_card_grid.dart';
import 'package:ym_live_stream/presentation/widgets/live_search_bar.dart';
import 'package:ym_live_stream/presentation/widgets/update_dialog.dart';




















class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageHost();
}

class _HomePageHost extends State<HomePage> {
  late final HomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HomeController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    
    final favorites = FavoritesScope.of(context);

    
    
    
    _controller.favorites = favorites;

    
    favorites.init();

    return _HomePageView(controller: _controller);
  }
}

class _HomePageView extends StatelessWidget {
  final HomeController controller;

  const _HomePageView({super.key, required this.controller});

  
  static const double navRailWidth = 40;

  
  
  
  
  static const double navRailWidthCompact = 56;

  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  static bool get _isCompactWidth {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    if (view == null) return false; 
    return view.physicalSize.width / view.devicePixelRatio < 600;
  }

  
  static const double contentMaxWidth = 1120;

  
  static const double contentPadding = 24;

  
  static const double contentPaddingCompact = 12;

  
  static const double searchGap = 40;

  
  static const double searchGapCompact = 16;

  
  
  
  static const int _topSectionFlex = 5;
  static const int _bottomSectionFlex = 4;

  
  
  static const int _topSectionFlexCompact = 2;
  static const int _bottomSectionFlexCompact = 5;

  
  static const String _backgroundAsset = 'assets/background/caho_background_pciture.jpg';

  
  
  
  
  
  
  
  static const String _kAppName = AppInfo.appName;

  static const String _kAppVersion = AppInfo.version;

  static const String _kAppAuthor = AppInfo.author;
  static const String _kAppCopyrightYear = AppInfo.copyrightYear;

  static const String _kAppHomepage = AppInfo.homepageUrl;
  static const String _kAppHomepageText = AppInfo.homepageText;

  static const String _kAppGithubUrl = AppInfo.githubUrl;
  static const String _kAppGithubText = AppInfo.githubText;

  static const String _kAppTelegramUrl = AppInfo.telegramUrl;
  static const String _kAppTelegramText = AppInfo.telegramText;

  
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildBackground(),

          
          
          
          
          SafeArea(child: _buildBody(context)),
        ],
      ),
    );
  }

  
  
  
  
  
  
  Widget _buildBody(BuildContext context) {
    return Row(
      children: [
        _buildNavRail(context),
        Expanded(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final tab = controller.selectedTab;

              
              
              
              
              if (tab == HomeTab.about) {
                return _buildAboutTab();
              }

              
              
              
              return IndexedStack(index: tab.index, children: [_buildHomeTab(context), _buildCollectionTab(context), _buildSettingsTab(context)]);
            },
          ),
        ),
      ],
    );
  }

  
  Widget _buildBackground() {
    return Image.asset(
      _backgroundAsset,
      fit: BoxFit.cover,
      
      
      errorBuilder: (context, error, stackTrace) => const ColoredBox(color: Color(0xFFF7F3F5)),
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return _withScrim(child);
        return AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 250), child: _withScrim(child));
      },
    );
  }

  Widget _withScrim(Widget child) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        
        const ColoredBox(color: Color(0x66FFFFFF)),
      ],
    );
  }

  
  
  
  Widget _buildContentColumn({required Widget child}) {
    
    final padding = _isCompactWidth ? contentPaddingCompact : contentPadding;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: contentMaxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: child,
        ),
      ),
    );
  }

  
  Widget _buildNavRail(BuildContext context) {
    final railWidth = _isCompactWidth ? navRailWidthCompact : navRailWidth;

    return Container(
      width: railWidth,
      
      color: Colors.white.withValues(alpha: 0.55),
      child: Column(
        children: [
          
          
          const Spacer(),
          _buildNavButton(context, 0, railWidth), 
          _buildNavButton(context, 1, railWidth), 
          _buildRecordNavButton(context, railWidth), 
          _buildNavButton(context, 2, railWidth), 
          const Spacer(),

          
          _buildNavButton(context, HomeController.primaryNavCount, railWidth),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildNavButton(BuildContext context, int index, double railWidth) {
    final item = controller.navItems[index];

    
    
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isActive = controller.selectedTab.index == index;

        return Tooltip(
          message: item.title,
          child: InkWell(
            
            
            onTap: () => controller.switchTab(HomeTab.values[index]),
            child: Container(
              width: railWidth,
              
              height: 48,
              alignment: Alignment.center,
              child: Icon(isActive ? item.activeIcon : item.icon, size: 22, color: isActive ? const Color(0xFF3D7EFF) : const Color(0xFF888888)),
            ),
          ),
        );
      },
    );
  }

  
  
  
  
  Widget _buildRecordNavButton(BuildContext context, double railWidth) {
    return Tooltip(
      message: '录播',
      child: InkWell(
        onTap: () => _openRecordPlayback(context),
        child: SizedBox(
          width: railWidth,
          height: 48,
          child: const Center(child: Icon(Icons.videocam_outlined, size: 22, color: Color(0xFF888888))),
        ),
      ),
    );
  }

  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  
  Widget _buildAboutTab() {
    final compact = _isCompactWidth;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        
        horizontal: compact ? 20 : 32,
        vertical: compact ? 28 : 40,
      ),
      child: Center(
        
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              Row(
                children: [
                  
                  
                  Image.asset(
                    'assets/icon/ymlive_logo.png',
                    width: compact ? 40 : 48,
                    height: compact ? 40 : 48,
                    
                    errorBuilder: (context, error, stackTrace) => Icon(Icons.live_tv, size: compact ? 40 : 48, color: const Color(0xFF3D7EFF)),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _kAppName,
                    style: TextStyle(fontSize: compact ? 22 : 26, fontWeight: FontWeight.bold, color: const Color(0xFF1F1F1F)),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              
              Text('Version $_kAppVersion', style: const TextStyle(fontSize: 13, color: Color(0xFF666666))),

              const SizedBox(height: 20),

              
              const Text(
                '        一款开源的跨平台多平台直播聚合客户端, 初衷有两点, 一是为了解决旧设备因性能不足导致观看直播卡顿的问题,'
                '二是解决观看不同平台主播需要频繁切换APP的问题。目前支持哔哩哔哩、斗鱼、抖音、虎牙、快手，后续会支持官网的录播播放，以及Youtube、Twitch、PandaTv等海外平台。',
                style: TextStyle(fontSize: 13, height: 1.6, color: Color(0xFF333333)),
              ),

              const SizedBox(height: 6),

              
              Text('© $_kAppCopyrightYear $_kAppAuthor / $_kAppName Project', style: const TextStyle(fontSize: 13, height: 1.6, color: Color(0xFF555555))),

              const SizedBox(height: 24),

              
              _buildAboutLink('官网', _kAppHomepage, '$_kAppHomepageText'),
              const SizedBox(height: 10),
              _buildAboutLink('GitHub', _kAppGithubUrl, '$_kAppGithubText'),
              const SizedBox(height: 10),
              _buildAboutLink('Telegram', _kAppTelegramUrl, '$_kAppTelegramText'),
              const SizedBox(height: 10),
              

              const SizedBox(height: 32),

              
              
              
              if (compact)
                Column(
                  children: [
                    _buildAboutButton('问题反馈', icon: Icons.bug_report_outlined, onTap: _showAboutFeedbackTip),
                    const SizedBox(height: 10),
                    _buildAboutButton('检查更新', icon: Icons.refresh, onTap: _showAboutUpdateTip),
                    
                    
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _buildAboutButton('问题反馈', icon: Icons.bug_report_outlined, onTap: _showAboutFeedbackTip),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildAboutButton('检查更新', icon: Icons.refresh, onTap: _showAboutUpdateTip),
                    ),
                    
                    
                    
                    
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  
  Widget _buildAboutLink(String label, String url, String displayText) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        
        SizedBox(
          width: 72,
          child: Text('$label：', style: const TextStyle(fontSize: 13, color: Color(0xFF555555))),
        ),
        Expanded(
          child: InkWell(
            onTap: () => _openAboutUrl(url),
            child: Text(
              displayText,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF3D7EFF),
                
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFF3D7EFF),
              ),
            ),
          ),
        ),
      ],
    );
  }

  
  Widget _buildAboutButton(String label, {required IconData icon, required VoidCallback onTap}) {
    return SizedBox(
      height: 40,
      child: TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: const Color(0xFF444444)),
        label: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF333333))),
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFF2F2F2),
          foregroundColor: const Color(0xFF333333),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }

  
  Future<void> _openAboutUrl(String url) async {
    final opened = await PlatformSupport.openExternalUrl(url);
    if (!opened) {
      AppSnackbar.show('链接已复制', url, duration: const Duration(seconds: 4));
    }
  }

  void _showAboutFeedbackTip() {
    AppSnackbar.show('问题反馈', '请到 GitHub Issues 提交：$_kAppGithubUrl/issues', duration: const Duration(seconds: 4));
  }

  
  Future<void> _showAboutUpdateTip() => checkUpdateManually();

  
  
  
  
  
  
  
  
  
  
  
  
  
  Widget _buildHomeTab(BuildContext context) {
    
    final compact = _isCompactWidth;

    return Column(
      children: [
        
        Expanded(
          flex: compact ? _topSectionFlexCompact : _topSectionFlex,
          child: Align(
            
            
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: compact ? searchGapCompact : searchGap),
              
              
              
              
              child: SingleChildScrollView(
                reverse: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    
                    
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) {
                        final error = controller.searchError;
                        if (error == null) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            error,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFD32F2F), fontSize: 12),
                          ),
                        );
                      },
                    ),

                    LiveSearchBar(controller: controller),
                  ],
                ),
              ),
            ),
          ),
        ),

        
        Expanded(
          flex: compact ? _bottomSectionFlexCompact : _bottomSectionFlex,
          child: Column(
            children: [
              
              
              _buildContentColumn(
                child: ListenableBuilder(
                  listenable: FavoritesScope.of(context),
                  builder: (context, _) => DashedDividerWithLabel(
                    label: '特别关注列表刷新',
                    color: const Color(0x55000000),
                    labelColor: const Color(0xFF555555),
                    onLabelTap: () => FavoritesScope.read(context).refreshLiveStatus(),
                  ),
                ),
              ),

              
              Expanded(
                
                
                child: ListenableBuilder(
                  listenable: FavoritesScope.of(context),
                  builder: (context, _) => LiveCardGrid(
                    items: FavoritesScope.read(context).specialCards,
                    padding: const EdgeInsets.only(top: 16, bottom: 16),
                    onTapItem: (item) {
                      if (item.roomId != null && item.site != null) {
                        controller.openLiveRoom(item.site!, item.roomId!);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  
  Widget _buildCollectionTab(BuildContext context) {
    return Column(
      children: [
        
        _buildContentColumn(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                const Text(
                  '我的关注',
                  style: TextStyle(color: Color(0xFF333333), fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                _buildRefreshStatusButton(context),
              ],
            ),
          ),
        ),
        Expanded(
          child: _buildContentColumn(
            
            
            child: ListenableBuilder(listenable: FavoritesScope.of(context), builder: (context, _) => _buildFollowedGroups(FavoritesScope.read(context))),
          ),
        ),
      ],
    );
  }

  
  
  
  
  
  
  Widget _buildFollowedGroups(FavoritesController favorites) {
    final groups = favorites.followedGroups;

    if (groups.isEmpty) {
      return const LiveCardGrid(items: [], emptyText: '还没有关注的直播间');
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: DashedDividerWithLabel(label: group.title, color: const Color(0x33000000), labelColor: const Color(0xFF555555)),
            ),
            
            
            
            
            LiveCardGrid(
              items: group.cards,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              onTapItem: (item) {
                if (item.roomId != null && item.site != null) {
                  controller.openLiveRoom(item.site!, item.roomId!);
                }
              },
            ),
          ],
        );
      },
    );
  }

  
  
  
  
  Widget _buildRefreshStatusButton(BuildContext context) {
    return ListenableBuilder(
      listenable: FavoritesScope.of(context),
      builder: (context, _) {
        final refreshing = FavoritesScope.read(context).isRefreshing;

        return TextButton(
          onPressed: refreshing ? null : () => FavoritesScope.read(context).refreshLiveStatus(),
          style: TextButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: const Color(0xFF3D7EFF),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (refreshing)
                const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF3D7EFF)))
              else
                const Icon(Icons.refresh, size: 16),
              const SizedBox(width: 4),
              const Text('刷新状态', style: TextStyle(fontSize: 13)),
            ],
          ),
        );
      },
    );
  }

  
  void _openRecordPlayback(BuildContext context) {
    final biliUsers = FavoriteStore.instance.all().where((r) => r.site == LIVE_SITE_E.LIVE_SITE_BILIBILI && (r.uid ?? '').isNotEmpty).toList(growable: false);

    if (biliUsers.isEmpty) {
      AppSnackbar.show('暂无录播', '关注列表里还没有带主页 ID 的 B 站 UP 主（重新关注一次即可补全）');
      return;
    }
    
    context.push(RoutePath.p_record_playback, extra: biliUsers);
  }

  
  
  
  
  
  
  
  
  
  
  
  Widget _buildSettingsTab(BuildContext context) {
    final settings = SettingsScope.of(context);

    final content = ListenableBuilder(
      listenable: settings,
      builder: (innerContext, _) {
        return switch (settings.section) {
          0 => _buildGeneralSettings(settings),
          1 => _buildBilibiliSettings(innerContext, settings),
          2 => _buildPlaceholderSettings('斗鱼', '暂无可配置项'),
          _ => _buildPlaceholderSettings('抖音', '暂无可配置项'),
        };
      },
    );

    
    
    
    
    if (_isCompactWidth) {
      return Column(
        children: [
          _buildSettingsTopTabs(settings),
          Expanded(child: content),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        
        SizedBox(width: 150, child: _buildSettingsSidebar(settings)),
        
        Expanded(child: content),
      ],
    );
  }

  
  Widget _buildSettingsTopTabs(SettingsController settings) {
    const items = <String>['常规配置', '哔哩哔哩', '斗鱼', '抖音'];

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final selected = settings.section;

        return Container(
          height: 48,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final active = index == selected;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () => settings.section = index,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFF3D7EFF).withValues(alpha: 0.1) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      items[index],
                      style: TextStyle(
                        fontSize: 13,
                        color: active ? const Color(0xFF3D7EFF) : const Color(0xFF666666),
                        fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  
  Widget _buildSettingsSidebar(SettingsController settings) {
    const items = <String>['常规配置', '哔哩哔哩', '斗鱼', '抖音'];

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final selected = settings.section;

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final active = index == selected;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: InkWell(
                onTap: () => settings.section = index,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF3D7EFF).withValues(alpha: 0.1) : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    items[index],
                    style: TextStyle(
                      fontSize: 13,
                      color: active ? const Color(0xFF3D7EFF) : const Color(0xFF666666),
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  
  Widget _buildGeneralSettings(SettingsController settings) {
    return ListView(
      padding: EdgeInsets.all(_isCompactWidth ? 12 : 24),
      children: [
        ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            final exporting = settings.isExporting;
            final importing = settings.isImporting;
            final busy = settings.isFileBusy;

            return Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: Row(
                children: [
                  
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '关注列表配置',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF222222)),
                        ),
                        const SizedBox(height: 4),
                        const Text('包含关注和特殊关注', style: TextStyle(fontSize: 12, color: Color(0xFF999999))),
                      ],
                    ),
                  ),

                  
                  
                  
                  
                  
                  
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(
                        height: 30,
                        width: 80,
                        child: OutlinedButton(
                          onPressed: busy ? null : () => _handleImportFollows(context, settings),
                          style: _settingsButtonStyle(),
                          child: importing
                              ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('导入', style: TextStyle(fontSize: 13)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 30,
                        width: 80,
                        child: OutlinedButton(
                          onPressed: busy ? null : () => _handleExportFollows(settings),
                          style: _settingsButtonStyle(),
                          child: exporting
                              ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('导出', style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),

        
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            
            if (settings.hiveDirPath == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (settings.hiveDirPath == null) settings.loadHiveDir();
              });
            }
            final dirText = settings.hiveDirPath ?? '读取中…';
            return Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              '数据库存储位置',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF222222)),
                            ),
                            SizedBox(height: 4),
                            Text('Hive 数据库（收藏等）的存放目录，更改后需重启生效', style: TextStyle(fontSize: 12, color: Color(0xFF999999))),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 30,
                        width: 80,
                        child: OutlinedButton(
                          onPressed: () => _handlePickHiveDir(context, settings),
                          style: _settingsButtonStyle(),
                          child: const Text('更改', style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: SelectableText(dirText, style: const TextStyle(fontSize: 12, color: Color(0xFF555555))),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _handleResetHiveDir(context, settings),
                          child: const Text('恢复默认', style: TextStyle(fontSize: 12, color: Color(0xFF3D7EFF))),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _handlePickHiveDir(BuildContext context, SettingsController settings) async {
    final msg = await settings.pickAndSaveHiveDir();
    if (!context.mounted) return;
    if (msg.isEmpty) return; 
    AppSnackbar.show('数据库存储位置', msg);
  }

  Future<void> _handleResetHiveDir(BuildContext context, SettingsController settings) async {
    final msg = await settings.resetHiveDir();
    if (!context.mounted) return;
    AppSnackbar.show('数据库存储位置', msg);
  }

  ButtonStyle _settingsButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF3D7EFF),
      side: const BorderSide(color: Color(0xFFCCDDFF)),
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
  }

  
  
  
  Future<void> _handleImportFollows(BuildContext context, SettingsController settings) async {
    final r = await settings.importFollows();
    
    if (r.message.isEmpty) return;
    
    
    
    
    if (r.ok) FavoritesScope.read(context).reloadFromStore();
    AppSnackbar.show(r.ok ? '导入成功' : '导入失败', r.message);
  }

  
  Future<void> _handleExportFollows(SettingsController settings) async {
    final r = await settings.exportFollows();
    if (r.message.isEmpty) return;
    AppSnackbar.show(r.ok ? '导出成功' : '导出失败', r.message);
  }

  
  
  Widget _buildBilibiliSettings(BuildContext context, SettingsController settings) {
    return ListView(
      padding: EdgeInsets.all(_isCompactWidth ? 12 : 24),
      children: [
        ListenableBuilder(
          listenable: settings,
          builder: (cardContext, _) {
            final loggedIn = settings.isLoggedIn;
            final loggingIn = settings.isLoggingIn;

            return Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '用户登录',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF222222)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          loggedIn ? settings.loginLabel : '未登录，登录后可解锁更高清晰度',
                          style: TextStyle(fontSize: 12, color: loggedIn ? const Color(0xFF2E7D32) : const Color(0xFF999999)),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 30,
                    width: 80,
                    child: OutlinedButton(
                      onPressed: loggingIn ? null : () => _handleBilibiliLogin(cardContext, settings),
                      style: _settingsButtonStyle(),
                      child: loggingIn
                          ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(loggedIn ? '重新登录' : '登录', style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  
  Future<void> _handleBilibiliLogin(BuildContext context, SettingsController settings) async {
    settings.isLoggingIn = true;
    try {
      
      
      
      
      
      final result = await showDialog<Object?>(context: context, barrierDismissible: false, builder: (dialogContext) => const BilibiliLoginDialog());

      if (result is LoginResult) {
        
        await settings.refreshBilibiliLoginState();
        final who = result.nickname?.isNotEmpty == true ? result.nickname! : '哔哩哔哩账号';
        AppSnackbar.show('登录成功', '$who 已登录');
      } else if (result is String) {
        AppSnackbar.show('登录失败', result);
      }
      
    } finally {
      settings.isLoggingIn = false;
    }
  }

  
  Widget _buildPlaceholderSettings(String title, String desc) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, color: Color(0xFF666666))),
          const SizedBox(height: 6),
          Text(desc, style: const TextStyle(fontSize: 12, color: Color(0xFF999999))),
        ],
      ),
    );
  }
}
