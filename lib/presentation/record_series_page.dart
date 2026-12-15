import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ym_live_stream/core/route_path.dart';
import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/features/bilibili/bilibili_record_broadcast.dart';
import 'package:ym_live_stream/features/favorite_store.dart';


class RecordSeriesArgs {
  final FavoriteRoom user;
  final String seriesId;
  const RecordSeriesArgs({required this.user, required this.seriesId});
}






class RecordSeriesPage extends StatefulWidget {
  final RecordSeriesArgs args;
  const RecordSeriesPage({super.key, required this.args});

  @override
  State<RecordSeriesPage> createState() => _RecordSeriesPageState();
}

class _RecordSeriesPageState extends State<RecordSeriesPage> {
  final BilibiliRecordBroadcast _api = BilibiliRecordBroadcast();
  final ScrollController _scroll = ScrollController();

  final List<LiveRecordVideoInfo> _videos = [];
  bool _loading = true; 
  bool _loadingMore = false; 
  bool _hasMore = true;
  String? _error;
  int _pageNum = 0; 

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadNextPage();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  String get _uid => widget.args.user.uid ?? '';

  void _onScroll() {
    if (!_scroll.hasClients) return;
    
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 600) {
      _loadNextPage();
    }
  }

  Future<void> _loadNextPage() async {
    if (_loadingMore || !_hasMore) return;
    if (!mounted) return;
    setState(() {
      if (_pageNum == 0) {
        _loading = true;
      } else {
        _loadingMore = true;
      }
      _error = null;
    });
    try {
      final nextPage = _pageNum + 1;
      final series = await _api.get_bilibili_seasons_archives_list(_uid, widget.args.seriesId, nextPage);
      if (!mounted) return;
      final items = series?.video_series_list ?? const <LiveRecordVideoInfo>[];
      setState(() {
        _pageNum = nextPage;
        _videos.addAll(items);
        
        final total = series?.video_series_num ?? 0;
        _hasMore = items.isNotEmpty && (total <= 0 || _videos.length < total);
        _loading = false;
        _loadingMore = false;
        if (items.isEmpty && _pageNum == 1) {
          _error = '该系列暂无条目';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (_pageNum == 0) {
          _error = '加载失败：$e';
        } else {
          _hasMore = false; 
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text('录播系列'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF333333),
        elevation: 0.5,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            Expanded(child: _buildGrid()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final user = widget.args.user;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFFEEEEEE),
            backgroundImage: user.ownerProfileUrl.isNotEmpty ? NetworkImage(_normalizeUrl(user.ownerProfileUrl)) : null,
            child: user.ownerProfileUrl.isEmpty ? const Icon(Icons.person, size: 18, color: Color(0xFFBBBBBB)) : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              user.ownerName.isNotEmpty ? user.ownerName : '未知UP主',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, color: Color(0xFF222222), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF3D7EFF)));
    }
    if (_error != null && _videos.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: Color(0xFF666666)), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton(onPressed: () { _pageNum = 0; _videos.clear(); _hasMore = true; _loadNextPage(); }, child: const Text('重试')),
          ],
        ),
      );
    }

    
    
    final isPhone = MediaQuery.sizeOf(context).width < 600;
    final crossAxisCount = isPhone ? 1 : 3;
    final mainAxisExtent = isPhone ? 104.0 : 92.0;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(12),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: mainAxisExtent, 
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) => _SeriesCard(video: _videos[i]),
              childCount: _videos.length,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: _loadingMore
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF3D7EFF)))
                  : (!_hasMore && _videos.isNotEmpty)
                      ? const Text('没有更多了', style: TextStyle(fontSize: 12, color: Color(0xFF999999)))
                      : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}



class _SeriesCard extends StatelessWidget {
  final LiveRecordVideoInfo video;
  const _SeriesCard({required this.video});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        
        final coverHeight = constraints.maxHeight - 6;
        final coverWidth = (constraints.maxWidth * 0.42).clamp(72.0, 150.0);
        final titleSize = constraints.maxWidth > 260 ? 14.0 : 13.0;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.push(RoutePath.p_record_play, extra: video),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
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
                        child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
                      );
                    },
                    errorBuilder: (context, error, stack) => const ColoredBox(
                      color: Color(0xFFF0F0F0),
                      child: Center(child: Icon(Icons.image_outlined, color: Color(0xFFBBBBBB), size: 22)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        video.video_title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: titleSize, color: const Color(0xFF222222), height: 1.3),
                      ),
                    ),
                    Text(
                      _formatCreateTime(video.create_time),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF999999)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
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
