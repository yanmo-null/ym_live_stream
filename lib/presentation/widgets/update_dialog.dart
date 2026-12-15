import 'package:flutter/material.dart';

import 'package:ym_live_stream/core/platform_support.dart';
import 'package:ym_live_stream/features/app_update.dart';
import 'package:ym_live_stream/presentation/app_router.dart';
import 'package:ym_live_stream/presentation/widgets/app_snackbar.dart';







bool _startupChecked = false;



Future<void> maybeCheckUpdateOnStartup() async {
  if (_startupChecked) return;
  _startupChecked = true;

  
  await Future<void>.delayed(const Duration(milliseconds: 1200));

  
  
  BuildContext? context = AppRouter.rootNavigatorKey.currentContext;
  var waited = 0;
  while (context == null && waited < 3000) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    waited += 200;
    context = AppRouter.rootNavigatorKey.currentContext;
  }
  if (context == null) return;

  final result = await UpdateService.checkForUpdate();
  if (!result.hasUpdate || result.latest == null) return;
  
  if (result.isSkipped) return;
  if (!context.mounted) return;
  await showAppUpdateDialog(context, result);
}


Future<void> checkUpdateManually() async {
  AppSnackbar.show('检查更新', '正在检查更新…', duration: const Duration(seconds: 30));

  final result = await UpdateService.checkForUpdate();
  AppSnackbar.dismiss();

  if (result.failed) {
    AppSnackbar.show(
      '检查更新失败',
      _friendlyError(result.error),
      isError: true,
      duration: const Duration(seconds: 4),
    );
    return;
  }

  if (result.hasUpdate && result.latest != null) {
    final context = AppRouter.rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      await showAppUpdateDialog(context, result);
    }
    return;
  }

  AppSnackbar.show('检查更新', '当前已是最新版本（${result.currentVersion}）');
}


Future<void> showAppUpdateDialog(BuildContext context, UpdateCheckResult result) async {
  final release = result.latest;
  if (release == null) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => _UpdateDialog(
      currentVersion: result.currentVersion,
      release: release,
      isSkipped: result.isSkipped,
    ),
  );
}


String _friendlyError(Object? error) {
  final raw = error?.toString() ?? '未知错误';
  if (raw.contains('HttpException')) return '网络请求失败，请稍后重试';
  if (raw.contains('SocketException') || raw.contains('Failed host lookup')) return '无法连接网络，请检查网络后重试';
  if (raw.contains('TimeoutException')) return '连接超时，请稍后重试';
  if (raw.contains('FormatException')) return '服务器返回的数据格式异常';
  return raw.length > 80 ? '${raw.substring(0, 80)}…' : raw;
}

class _UpdateDialog extends StatelessWidget {
  final String currentVersion;
  final AppRelease release;

  
  final bool isSkipped;

  const _UpdateDialog({required this.currentVersion, required this.release, this.isSkipped = false});

  @override
  Widget build(BuildContext context) {
    final notes = release.notes.trim();
    final published = _formatDate(release.publishedAt);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              Row(
                children: [
                  const Icon(Icons.system_update_rounded, size: 22, color: Color(0xFF3D7EFF)),
                  const SizedBox(width: 8),
                  const Text(
                    '发现新版本',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1F1F1F)),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: '当前版本  ', style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
                          TextSpan(text: currentVersion, style: const TextStyle(fontSize: 13, color: Color(0xFF666666))),
                          const TextSpan(text: '    →    ', style: TextStyle(fontSize: 13, color: Color(0xFFB0B0B0))),
                          TextSpan(
                            text: release.version,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF3D7EFF)),
                          ),
                        ],
                      ),
                    ),
                    if (release.title.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        release.displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF333333)),
                      ),
                    ],
                    if (published != null) ...[
                      const SizedBox(height: 4),
                      Text('发布于 $published', style: const TextStyle(fontSize: 12, color: Color(0xFF999999))),
                    ],
                  ],
                ),
              ),

              if (isSkipped) ...[
                const SizedBox(height: 10),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 14, color: Color(0xFFB0B0B0)),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '你之前忽略了此版本，本次是手动检查。',
                        style: TextStyle(fontSize: 12, color: Color(0xFF999999)),
                      ),
                    ),
                  ],
                ),
              ],

              
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('更新内容', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF333333))),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFEEEEEE)),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        notes,
                        style: const TextStyle(fontSize: 13, height: 1.6, color: Color(0xFF444444)),
                      ),
                    ),
                  ),
                ),
              ] else
                const SizedBox(height: 8),

              const SizedBox(height: 16),

              
              Row(
                children: [
                  TextButton(
                    onPressed: () => _ignoreVersion(context),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    child: const Text('忽略此版本', style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    child: const Text('稍后', style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _openDownload(context),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('前往下载', style: TextStyle(fontSize: 13)),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF3D7EFF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  
  Future<void> _ignoreVersion(BuildContext context) async {
    await UpdateService.skipVersion(release.version);
    if (context.mounted) Navigator.of(context).pop();
    AppSnackbar.show(
      '已忽略此版本',
      '${release.version} 后续不再自动提示，有更高版本时仍会提醒',
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _openDownload(BuildContext context) async {
    final opened = await PlatformSupport.openExternalUrl(release.pageUrl);
    if (context.mounted) Navigator.of(context).pop();
    AppSnackbar.show(
      opened ? '前往下载' : '下载链接已复制',
      opened ? '已在浏览器打开 Release 页面' : release.pageUrl,
      duration: const Duration(seconds: 4),
    );
  }

  static String? _formatDate(DateTime? dt) {
    if (dt == null) return null;
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
