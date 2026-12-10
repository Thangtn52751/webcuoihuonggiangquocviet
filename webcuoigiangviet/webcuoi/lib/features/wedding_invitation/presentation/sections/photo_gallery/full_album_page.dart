import 'package:flutter/material.dart';

import '../../../data/album_statistics.dart';
import '../../../data/album_visitor_stub.dart'
    if (dart.library.js_interop) '../../../data/album_visitor_web.dart';
import '../../../data/invitation_api.dart';
import '../../widgets/webp_download_stub.dart'
    if (dart.library.js_interop) '../../widgets/webp_download_web.dart';
import '../section_theme.dart';
import 'album_png.dart';

const _albumPaper = Color(0xFFFBF6EF);
const _albumInk = Color(0xFF5C4135);
const _albumLine = Color(0xFFE6D8CB);

class FullAlbumPage extends StatefulWidget {
  const FullAlbumPage({
    super.key,
    required this.imagePaths,
    required this.thumbnailPaths,
  });

  final List<String> imagePaths;
  final List<String> thumbnailPaths;

  @override
  State<FullAlbumPage> createState() => _FullAlbumPageState();
}

class _FullAlbumPageState extends State<FullAlbumPage> {
  late final _visitorId = albumVisitorId();
  final _likes = <String, AlbumLike>{};
  final _saving = <String>{};
  final _downloading = <int>{};
  final _likeRevision = ValueNotifier(0);
  final _albumScroll = ScrollController();
  final _statisticsHeading = GlobalKey();
  bool _loading = true;
  bool _loadFailed = false;
  bool _exporting = false;
  bool _showAllRanks = false;

  @override
  void initState() {
    super.initState();
    _loadLikes();
  }

  @override
  void dispose() {
    _likeRevision.dispose();
    _albumScroll.dispose();
    super.dispose();
  }

  void _refreshLikes(VoidCallback update) {
    setState(update);
    _likeRevision.value++;
  }

  String _photoId(int index) => widget.imagePaths[index]
      .split('/')
      .last
      .replaceFirst(RegExp(r'\.webp$'), '');

  Future<void> _loadLikes() async {
    _refreshLikes(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final likes = await InvitationApi.loadAlbumLikes(_visitorId);
      if (!mounted) return;
      _refreshLikes(() {
        _likes
          ..clear()
          ..addEntries(likes.map((like) => MapEntry(like.photoId, like)));
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      _refreshLikes(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _toggleLike(int index) async {
    final id = _photoId(index);
    if (_loading || _loadFailed || !_saving.add(id)) return;
    _refreshLikes(() {});
    try {
      final updated = await InvitationApi.setAlbumLike(
        id,
        _visitorId,
        !(_likes[id]?.liked ?? false),
      );
      if (mounted) _likes[id] = updated;
    } catch (_) {
      if (mounted) {
        _showMessage('Chưa thể lưu lượt yêu thích. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) _refreshLikes(() => _saving.remove(id));
    }
  }

  Future<void> _download(int index) async {
    if (!_downloading.add(index)) return;
    _refreshLikes(() {});
    try {
      final bytes = await encodePhotoPng(widget.imagePaths[index]);
      if (!mounted) return;
      if (!downloadImageBytes(
        bytes,
        'anh-cuoi-${_photoId(index)}.png',
        mimeType: 'image/png',
      )) {
        _showMessage('Chưa thể tải ảnh. Vui lòng thử lại.');
      }
    } catch (_) {
      if (mounted) _showMessage('Chưa thể tạo ảnh PNG. Vui lòng thử lại.');
    } finally {
      if (mounted) _refreshLikes(() => _downloading.remove(index));
    }
  }

  Future<void> _exportAlbum() async {
    if (_exporting || widget.thumbnailPaths.isEmpty) return;
    setState(() => _exporting = true);
    try {
      final bytes = await encodeAlbumPng(widget.thumbnailPaths);
      if (!mounted) return;
      if (!downloadImageBytes(
        bytes,
        'album-quoc-viet-huong-giang.png',
        mimeType: 'image/png',
      )) {
        _showMessage('Chưa thể tải album. Vui lòng thử lại.');
      }
    } catch (_) {
      if (mounted) _showMessage('Chưa thể tạo album PNG. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _actions(int index) {
    final id = _photoId(index);
    final like = _likes[id];
    final liked = like?.liked ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: TextButton.icon(
              onPressed: _loading || _loadFailed || _saving.contains(id)
                  ? null
                  : () => _toggleLike(index),
              icon: Icon(
                liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: liked ? const Color(0xFFA83F54) : null,
                semanticLabel: liked ? 'Bỏ yêu thích' : 'Thả tim',
              ),
              label: Text(
                _loading || _loadFailed ? '–' : '${like?.count ?? 0}',
                overflow: TextOverflow.ellipsis,
              ),
              style: TextButton.styleFrom(
                foregroundColor: _albumInk,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: const StadiumBorder(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tải ảnh ${index + 1}',
            color: _albumInk,
            icon: _downloading.contains(index)
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined),
            onPressed: _downloading.contains(index)
                ? null
                : () => _download(index),
          ),
        ],
      ),
    );
  }

  Future<void> _openPhoto(int index) => showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: _albumPaper,
      child: Scaffold(
        backgroundColor: const Color(0xFF302721),
        appBar: AppBar(
          backgroundColor: const Color(0xFF302721),
          foregroundColor: _albumPaper,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Text('Ảnh ${index + 1} / ${widget.imagePaths.length}'),
          leading: IconButton(
            tooltip: 'Đóng ảnh',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: InteractiveViewer(
                  maxScale: 4,
                  child: SizedBox.expand(
                    child: Image.asset(
                      widget.imagePaths[index],
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              ColoredBox(
                color: _albumPaper,
                child: ListenableBuilder(
                  listenable: _likeRevision,
                  builder: (_, _) => _actions(index),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _scrollToStatistics() async {
    if (!_albumScroll.hasClients) return;
    if (_statisticsHeading.currentContext == null) {
      await _albumScroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
    final heading = _statisticsHeading.currentContext;
    if (heading != null && heading.mounted) {
      await Scrollable.ensureVisible(
        heading,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _statistics(double inset) {
    final ids = List.generate(widget.imagePaths.length, _photoId);
    final counts = _likes.map((id, like) => MapEntry(id, like.count));
    final ranked = rankAlbumPhotos(ids, counts);
    final highest = ranked.isEmpty ? 0 : counts[ids[ranked.first]] ?? 0;
    final leaders = ranked.where(
      (index) => highest > 0 && counts[ids[index]] == highest,
    );
    final leaderLabel = _loading
        ? 'Đang tải lượt yêu thích…'
        : _loadFailed
        ? 'Chưa tải được lượt yêu thích.'
        : leaders.isEmpty
        ? 'Chưa có ảnh nào được thả tim.'
        : leaders.length == 1
        ? 'Ảnh ${leaders.first + 1} được yêu thích nhất · $highest lượt'
        : '${leaders.length} ảnh đồng hạng nhất · $highest lượt mỗi ảnh';
    const previewCount = 3;
    final visibleRows = _loading || _loadFailed
        ? 0
        : _showAllRanks
        ? ranked.length
        : ranked.take(previewCount).length;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, 20),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              key: _statisticsHeading,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Thống kê lượt yêu thích',
                    style: TextStyle(
                      color: _albumInk,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(leaderLabel, style: const TextStyle(color: _albumInk)),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: visibleRows,
            itemBuilder: (context, row) {
              final index = ranked[row];
              final count = counts[ids[index]] ?? 0;
              final isLeader = highest > 0 && count == highest;
              return Card(
                color: isLeader
                    ? const Color(0xFFF2E7DA)
                    : const Color(0xFFFFFCF7),
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  onTap: () => _openPhoto(index),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      widget.thumbnailPaths[index],
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(
                    isLeader ? '🥇 Ảnh ${index + 1}' : 'Ảnh ${index + 1}',
                  ),
                  textColor: _albumInk,
                  trailing: Text('$count lượt tim'),
                ),
              );
            },
          ),
          if (visibleRows > 0 && ranked.length > previewCount)
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() => _showAllRanks = !_showAllRanks);
                    if (!_showAllRanks) _scrollToStatistics();
                  },
                  icon: Icon(
                    _showAllRanks ? Icons.expand_less : Icons.expand_more,
                  ),
                  label: Text(
                    _showAllRanks ? 'Thu gọn' : 'Xem toàn bộ bảng xếp hạng',
                  ),
                  style: TextButton.styleFrom(foregroundColor: _albumInk),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, bool wide) {
    final photo = widget.thumbnailPaths.isEmpty
        ? null
        : ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              widget.thumbnailPaths.first,
              width: wide ? 220 : double.infinity,
              height: wide ? 188 : 152,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.45),
              excludeFromSemantics: true,
            ),
          );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Quốc Việt & Hương Giang',
          style: SectionTheme.displayName(wide ? 1.8 : 1.28)
              .copyWith(color: _albumInk, height: 1.11),
        ),
        const SizedBox(height: 8),
        Text(
          '${widget.imagePaths.length} ảnh cưới',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: _albumInk),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _exporting || widget.thumbnailPaths.isEmpty
              ? null
              : _exportAlbum,
          icon: _exporting
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_rounded, size: 19),
          label: Text(_exporting ? 'Đang tạo PNG…' : 'Tải album PNG'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _albumInk,
            foregroundColor: _albumPaper,
            elevation: 0,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: const StadiumBorder(),
          ),
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF2E7DA),
        border: Border.all(color: _albumLine),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: EdgeInsets.all(wide ? 24 : 16),
        child: wide
            ? Row(
                children: [
                  Expanded(child: content),
                  if (photo != null) ...[const SizedBox(width: 20), photo],
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (photo != null) ...[photo, const SizedBox(height: 16)],
                  content,
                ],
              ),
      ),
    );
  }

  Widget _photoCard(int index) => Card(
    margin: EdgeInsets.zero,
    color: const Color(0xFFFFFCF7),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: _albumLine),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => _openPhoto(index),
            child: Tooltip(
              message: 'Xem chi tiết ảnh ${index + 1}',
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(widget.thumbnailPaths[index], fit: BoxFit.cover),
                  Positioned(
                    left: 9,
                    top: 9,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xDB302721),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        _actions(index),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _albumPaper,
      appBar: AppBar(
        title: const Text('Album ảnh cưới'),
        backgroundColor: _albumPaper,
        foregroundColor: _albumInk,
        elevation: 0,
        shape: const Border(bottom: BorderSide(color: _albumLine)),
        actions: [
          IconButton(
            tooltip: 'Thống kê lượt yêu thích',
            icon: const Text('🥇', style: TextStyle(fontSize: 23)),
            onPressed: _scrollToStatistics,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 720;
                final inset = wide ? 28.0 : 14.0;
                final spacing = wide ? 18.0 : 10.0;
                return CustomScrollView(
                  controller: _albumScroll,
                  slivers: [
                    if (_loading)
                      const SliverToBoxAdapter(
                        child: LinearProgressIndicator(),
                      ),
                    if (_loadFailed)
                      SliverToBoxAdapter(
                        child: ListTile(
                          title: const Text('Chưa tải được lượt yêu thích.'),
                          trailing: TextButton(
                            onPressed: _loadLikes,
                            child: const Text('Thử lại'),
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(inset, 16, inset, 20),
                      sliver: SliverToBoxAdapter(child: _header(context, wide)),
                    ),
                    _statistics(inset),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, 24),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 242,
                          mainAxisSpacing: spacing,
                          crossAxisSpacing: spacing,
                          childAspectRatio: 0.70,
                        ),
                        itemCount: widget.imagePaths.length,
                        itemBuilder: (_, index) => _photoCard(index),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
