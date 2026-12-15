import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ym_live_stream/core/route_path.dart';
import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/features/bilibili/bilibili_record_broadcast.dart';
import 'package:ym_live_stream/features/favorite_store.dart';
import 'package:ym_live_stream/presentation/record_series_page.dart';
















class RecordPlaybackPage extends StatefulWidget {
  
  final List<FavoriteRoom> biliUsers;

  const RecordPlaybackPage({super.key, required this.biliUsers});

  @override
  State<RecordPlaybackPage> createState() => _RecordPlaybackPageState();
}


class _UserRecordGroup {
  _UserRecordGroup({required this.user, required this.series});
  final FavoriteRoom user;
  final LiveRecordSeriesInfo? series;

  List<LiveRecordVideoInfo> get videos => series?.video_series_list ?? const [];
}

class _RecordPlaybackPageState extends State<RecordPlaybackPage> {
  final BilibiliRecordBroadcast _api = BilibiliRecordBroadcast();

  bool _loading = true;
  String? _error;
  List<_UserRecordGroup> _groups = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      
      final seen = <String>{};
      final users = <FavoriteRoom>[];
      for (final u in widget.biliUsers) {
        final uid = u.uid;
        if (uid == null || uid.isEmpty) continue;
        if (seen.add(uid)) users.add(u);
      }

      final groups = <_UserRecordGroup>[];
      for (final user in users) {
        LiveRecordSeriesInfo? series;
        try {
          series = await _api.get_bilibili_user_home_series_information(user.uid!);
        } catch (e) {
          
          debugPrint('[RecordPlayback] 拉取 uid=${user.uid} 录播失败: $e');
        }
        groups.add(_UserRecordGroup(user: user, series: series));
      }

      if (!mounted) return;
      
      setState(() {
        _groups = groups.where((g) => g.videos.isNotEmpty).toList(growable: false);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '获取录播列表失败：$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(title: const Text('Bilibili官方录播'), backgroundColor: Colors.white, foregroundColor: const Color(0xFF333333), elevation: 0.5),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF3D7EFF)));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              style: const TextStyle(color: Color(0xFF666666)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: _load, child: const Text('重试')),
          ],
        ),
      );
    }
    if (_groups.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '还没有可展示的录播。\n（需要已关注 B 站 UP 主，且该 UP 有「直播回放」合集）',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF888888), height: 1.6),
          ),
        ),
      );
    }

    
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _groups.length,
      itemBuilder: (context, i) => _UserRecordBlock(group: _groups[i]),
    );
  }
}


class _UserRecordBlock extends StatelessWidget {
  final _UserRecordGroup group;

  const _UserRecordBlock({required this.group});

  @override
  Widget build(BuildContext context) {
    final videos = group.videos;
    
    final isPhone = MediaQuery.sizeOf(context).width < 600;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFFEEEEEE),
                
                backgroundImage: group.user.ownerProfileUrl.isNotEmpty ? NetworkImage(_normalizeUrl(group.user.ownerProfileUrl)) : null,
                child: group.user.ownerProfileUrl.isEmpty ? const Icon(Icons.person, size: 18, color: Color(0xFFBBBBBB)) : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.user.ownerName.isNotEmpty ? group.user.ownerName : '未知UP主',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: Color(0xFF222222), fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),
          const SizedBox(height: 10),

          
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final perRow = isPhone ? 2 : 4; 
              
              final cardHeight = isPhone ? 100.0 : 64.0;
              final moreWidth = isPhone ? 28.0 : 44.0;
              final seriesId = group.series?.video_series_id ?? '';
              final canMore = seriesId.isNotEmpty;
              final reserved = canMore ? (moreWidth + gap) : 0.0;
              final cardWidth = (constraints.maxWidth - gap * (perRow - 1) - reserved) / perRow;
              final shown = videos.take(perRow).toList(growable: false);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < shown.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    _RecordCard(width: cardWidth, height: cardHeight, compact: isPhone, user: group.user, video: shown[i]),
                  ],
                  if (canMore) ...[
                    SizedBox(width: gap),
                    _MoreButton(
                      width: moreWidth,
                      height: cardHeight,
                      onTap: () => context.push(
                        RoutePath.p_record_series,
                        extra: RecordSeriesArgs(user: group.user, seriesId: seriesId),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}


class _RecordCard extends StatelessWidget {
  final double width;
  final double height;
  final bool compact;
  final FavoriteRoom user;
  final LiveRecordVideoInfo video;

  const _RecordCard({required this.width, required this.height, required this.user, required this.video, this.compact = false});

  @override
  Widget build(BuildContext context) {
    
    final coverWidth = (width * (width < 150 ? 0.42 : 0.5)).clamp(44.0, 96.0);
    final coverHeight = height - 8; 

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      
      onTap: () => context.push(RoutePath.p_record_play, extra: video),
      child: SizedBox(
        width: width,
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: coverWidth,
                height: coverHeight,
                child: Image.network(
                  _normalizeUrl(video.video_cover_pci),
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const ColoredBox(
                      color: Color(0xFFF0F0F0),
                      child: Center(child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))),
                    );
                  },
                  errorBuilder: (context, error, stack) => const ColoredBox(
                    color: Color(0xFFF0F0F0),
                    child: Center(child: Icon(Icons.image_outlined, color: Color(0xFFBBBBBB), size: 20)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      video.video_title,
                      maxLines: compact ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF222222), height: 1.3),
                    ),
                  ),
                  Text(
                    compact ? _formatCreateTimeCompact(video.create_time) : formatCreateTime(video.create_time),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: compact ? 10 : 11, color: const Color(0xFF999999)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}



class _MoreButton extends StatelessWidget {
  final double width;
  final double height;
  final VoidCallback onTap;
  const _MoreButton({required this.width, required this.height, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            Text(
              '更',
              style: TextStyle(fontSize: 12, color: Color(0xFF3D7EFF), fontWeight: FontWeight.w600),
            ),
            Text(
              '多',
              style: TextStyle(fontSize: 12, color: Color(0xFF3D7EFF), fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}


String _normalizeUrl(String url) {
  if (url.isEmpty) return url;
  if (url.startsWith('//')) return 'https:$url';
  if (url.startsWith('http://')) return url.replaceFirst('http://', 'https://');
  return url;
}


String formatCreateTime(int seconds) {
  if (seconds <= 0) return '';
  final dt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${dt.year}/${two(dt.month)}/${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
}


String _formatCreateTimeCompact(int seconds) {
  if (seconds <= 0) return '';
  final dt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
}
