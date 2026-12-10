import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../widgets/scroll_visibility.dart';
import '../section_theme.dart';
import 'full_album_page.dart';

/// Mobile uses one framed portrait; desktop keeps the layered coverflow.
/// Both layouts support swiping, autoplay and opening the original photo.
class PhotoGallerySection extends StatefulWidget {
  const PhotoGallerySection({
    super.key,
    required this.scale,
    List<String>? imagePaths,
    this._thumbnailPaths,
  }) : imagePaths = imagePaths ?? _defaultImages;

  final double scale;
  final List<String> imagePaths;
  final List<String>? _thumbnailPaths;

  List<String>? get thumbnailPaths =>
      _thumbnailPaths ??
      (identical(imagePaths, _defaultImages) ? _defaultThumbnailImages : null);

  static const _fullDirectory = 'assets/images/couple/full/';
  static const _thumbnailDirectory = 'assets/images/couple/thumbnails/';
  static const List<String> _defaultImages = [
    '${_fullDirectory}img_5425.webp',
    '${_fullDirectory}img_5461.webp',
    '${_fullDirectory}img_5725.webp',
    '${_fullDirectory}_dsc5030.webp',
    '${_fullDirectory}img_5423.webp',
    '${_fullDirectory}img_5424.webp',
    '${_fullDirectory}img_5426.webp',
    '${_fullDirectory}img_5427.webp',
    '${_fullDirectory}img_5435.webp',
    '${_fullDirectory}img_5436.webp',
    '${_fullDirectory}img_5437.webp',
    '${_fullDirectory}img_5438.webp',
    '${_fullDirectory}img_5439.webp',
    '${_fullDirectory}img_5445.webp',
    '${_fullDirectory}img_5446.webp',
    '${_fullDirectory}img_5447.webp',
    '${_fullDirectory}img_5448.webp',
    '${_fullDirectory}img_5449.webp',
    '${_fullDirectory}img_5458.webp',
    '${_fullDirectory}img_5462.webp',
    '${_fullDirectory}img_5463.webp',
    '${_fullDirectory}img_5470.webp',
    '${_fullDirectory}img_5471.webp',
    '${_fullDirectory}img_5472.webp',
    '${_fullDirectory}img_5473.webp',
    '${_fullDirectory}img_5474.webp',
    '${_fullDirectory}img_5475.webp',
    '${_fullDirectory}img_5519.webp',
    '${_fullDirectory}img_5520.webp',
    '${_fullDirectory}img_5521.webp',
    '${_fullDirectory}img_5522.webp',
    '${_fullDirectory}img_5523.webp',
    '${_fullDirectory}img_5525.webp',
    '${_fullDirectory}img_5540.webp',
    '${_fullDirectory}img_5541.webp',
    '${_fullDirectory}img_5542.webp',
    '${_fullDirectory}img_5543.webp',
    '${_fullDirectory}img_5544.webp',
    '${_fullDirectory}img_5545.webp',
    '${_fullDirectory}img_5546.webp',
    '${_fullDirectory}img_5547.webp',
    '${_fullDirectory}img_5548.webp',
    '${_fullDirectory}img_5549.webp',
    '${_fullDirectory}img_5550.webp',
    '${_fullDirectory}img_5685.webp',
    '${_fullDirectory}img_5686.webp',
    '${_fullDirectory}img_5687.webp',
    '${_fullDirectory}img_5688.webp',
    '${_fullDirectory}img_5689.webp',
    '${_fullDirectory}img_5690.webp',
    '${_fullDirectory}img_5691.webp',
    '${_fullDirectory}img_5692.webp',
    '${_fullDirectory}img_5694.webp',
    '${_fullDirectory}img_5695.webp',
    '${_fullDirectory}img_5697.webp',
    '${_fullDirectory}img_5698.webp',
    '${_fullDirectory}img_5699.webp',
    '${_fullDirectory}img_5700.webp',
    '${_fullDirectory}img_5701.webp',
    '${_fullDirectory}img_5702.webp',
    '${_fullDirectory}img_5703.webp',
    '${_fullDirectory}img_5704.webp',
    '${_fullDirectory}img_5706.webp',
    '${_fullDirectory}img_5709.webp',
    '${_fullDirectory}img_5714.webp',
    '${_fullDirectory}img_5717.webp',
    '${_fullDirectory}img_5718.webp',
    '${_fullDirectory}img_5719.webp',
    '${_fullDirectory}img_5720.webp',
    '${_fullDirectory}img_5721.webp',
    '${_fullDirectory}img_5722.webp',
    '${_fullDirectory}img_5723.webp',
    '${_fullDirectory}img_5724.webp',
    '${_fullDirectory}img_5726.webp',
  ];

  static final _defaultThumbnailImages = List<String>.unmodifiable(
    _defaultImages.map(
      (path) => path.replaceFirst(_fullDirectory, _thumbnailDirectory),
    ),
  );

  @override
  State<PhotoGallerySection> createState() => _PhotoGallerySectionState();
}

class _PhotoGallerySectionState extends State<PhotoGallerySection>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Số lớp ảnh mỗi bên (ngoài ảnh giữa) -> tổng hiển thị = 2*side + 1 = 5.
  static const _sideCount = 2;

  late final AnimationController _animation;
  final _mobileCarouselKey = GlobalKey<_MobileGalleryCarouselState>();
  Timer? _autoAdvanceTimer;
  late final _viewportObserver = ScrollViewportObserver(_updateVisibility);
  ScrollPosition? get _scrollPosition => _viewportObserver.position;
  int _current = 0;
  // Vị trí "ảo" mượt dùng để nội suy khi chuyển ảnh.
  double _displayIndex = 0;
  double _animFrom = 0;
  double _animTo = 0;
  double _dragDistance = 0;
  bool _isLightboxOpen = false;
  bool _isVisible = false;
  bool _isAppResumed = true;
  bool _isCarouselScrolling = false;
  bool? _usesMobileCarousel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (lifecycleState != null) {
      _isAppResumed = lifecycleState == AppLifecycleState.resumed;
    }
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isMobile = MediaQuery.widthOf(context) <= 720;
    final modeChanged =
        _usesMobileCarousel != null && _usesMobileCarousel != isMobile;
    _usesMobileCarousel = isMobile;
    if (modeChanged) {
      _isCarouselScrolling = false;
      _animation.stop();
      _displayIndex = _current.toDouble();
    }
    _viewportObserver.attach(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateVisibility();
      if (mounted && modeChanged) _scheduleAutoAdvance();
    });
  }

  @override
  void didUpdateWidget(covariant PhotoGallerySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePaths.length == widget.imagePaths.length) return;
    final count = widget.imagePaths.length;
    _current = count == 0 ? 0 : _current % count;
    _displayIndex = _current.toDouble();
    _isCarouselScrolling = false;
    _animation.stop();
    _scheduleAutoAdvance();
  }

  void _onTick() {
    final t = Curves.easeOutCubic.transform(_animation.value);
    _displayIndex = _animFrom + (_animTo - _animFrom) * t;
    if (_animation.isCompleted) {
      final count = widget.imagePaths.length;
      if (count == 0) return;
      _displayIndex = (_displayIndex % count + count) % count;
    }
  }

  void _updateVisibility() {
    if (!mounted) return;
    final visible = isInScrollViewport(context, _scrollPosition);
    if (visible == _isVisible) return;

    setState(() => _isVisible = visible);
    if (visible && _isAppResumed) {
      _scheduleAutoAdvance();
    } else {
      _isCarouselScrolling = false;
      _animation.stop();
      _displayIndex = _current.toDouble();
      _cancelAutoAdvance();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isResumed = state == AppLifecycleState.resumed;
    if (isResumed == _isAppResumed) return;
    _isAppResumed = isResumed;
    if (isResumed && _isVisible) {
      _scheduleAutoAdvance();
    } else {
      _cancelAutoAdvance();
    }
  }

  void _scheduleAutoAdvance() {
    _cancelAutoAdvance();
    if (!_isVisible ||
        !_isAppResumed ||
        _isCarouselScrolling ||
        _isLightboxOpen ||
        widget.imagePaths.length <= 1) {
      return;
    }

    _autoAdvanceTimer = Timer(const Duration(seconds: 3), () {
      _autoAdvanceTimer = null;
      if (!mounted || !_isVisible || _isLightboxOpen) return;
      _step(1);
    });
  }

  void _cancelAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animation.removeListener(_onTick);
    _animation.dispose();
    _viewportObserver.dispose();
    _cancelAutoAdvance();
    super.dispose();
  }

  /// Chuyển ảnh theo hướng (+1 phải, -1 trái), xoay vòng ở hai đầu.
  /// Nội suy vị trí ảo đi đúng một bước để animation luôn trượt theo hướng bấm,
  /// kể cả khi nhảy từ ảnh cuối về ảnh đầu (và ngược lại).
  void _step(int direction) {
    final count = widget.imagePaths.length;
    if (count <= 1) return;
    if (MediaQuery.widthOf(context) <= 720) {
      _cancelAutoAdvance();
      _mobileCarouselKey.currentState?.step(direction);
      return;
    }
    _animFrom = _displayIndex;
    _animTo = _displayIndex + direction; // có thể là -1 hoặc = count
    _current = ((_current + direction) % count + count) % count;
    setState(() {});
    _animation.forward(from: 0);
    _scheduleAutoAdvance();
  }

  void _onMobilePageChanged(int index) {
    if (index != _current) {
      setState(() {
        _current = index;
        _displayIndex = index.toDouble();
      });
    }
  }

  void _onCarouselScrollingChanged(bool scrolling) {
    _isCarouselScrolling = scrolling;
    if (scrolling) {
      _cancelAutoAdvance();
    } else {
      _scheduleAutoAdvance();
    }
  }

  Future<void> _openFullAlbum() async {
    _cancelAutoAdvance();
    _isLightboxOpen = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => FullAlbumPage(
            imagePaths: widget.imagePaths,
            thumbnailPaths: List.generate(
              widget.imagePaths.length,
              _carouselImagePath,
            ),
          ),
        ),
      );
    } finally {
      _isLightboxOpen = false;
      if (mounted) _scheduleAutoAdvance();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _buildAlbum(context, constraints.maxWidth),
  );

  Widget _buildAlbum(BuildContext context, double availableWidth) {
    final scale = widget.scale;
    final count = widget.imagePaths.length;
    final isMobile = MediaQuery.widthOf(context) <= 720;
    final centerW = isMobile
        ? math.max(
            0.0,
            math.min(
              260.0,
              math.min(availableWidth * 0.66, availableWidth - 108),
            ),
          )
        : 300.0 * scale;
    final centerH = isMobile ? centerW * 18 / 13 : 400.0 * scale;
    final carouselHeight = isMobile ? centerH : centerH + 24 * scale;

    return SizedBox(
      width: isMobile ? availableWidth : null,
      child: Padding(
        padding: isMobile
            ? const EdgeInsets.only(top: 40, bottom: 20)
            : EdgeInsets.symmetric(vertical: 36 * scale),
        child: Column(
          children: [
            Text(
              'ALBUM \u{1EA2}NH',
              style: isMobile
                  ? SectionTheme.label(scale).copyWith(
                      fontFamily: SectionTheme.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      letterSpacing: 0.3,
                    )
                  : SectionTheme.label(scale),
            ),
            SizedBox(height: isMobile ? 28 : 28 * scale),

            SizedBox(
              height: carouselHeight,
              child: !_isVisible || count == 0
                  ? const SizedBox.expand()
                  : isMobile
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _GalleryNavigationButton(
                          key: const ValueKey('gallery_previous'),
                          label: 'Ảnh trước',
                          icon: Icons.chevron_left_rounded,
                          onPressed: count > 1 ? () => _step(-1) : null,
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: centerW,
                          height: centerH,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16 * scale),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x265A473B),
                                blurRadius: 14,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: _MobileGalleryCarousel(
                            key: _mobileCarouselKey,
                            imagePaths: List.generate(
                              count,
                              _carouselImagePath,
                            ),
                            selectedIndex: _current,
                            imageWidth: centerW,
                            imageHeight: centerH,
                            scale: scale,
                            onChanged: _onMobilePageChanged,
                            onOpen: _openLightbox,
                            onScrollingChanged: _onCarouselScrollingChanged,
                          ),
                        ),
                        const SizedBox(width: 10),
                        _GalleryNavigationButton(
                          key: const ValueKey('gallery_next'),
                          label: 'Ảnh tiếp theo',
                          icon: Icons.chevron_right_rounded,
                          onPressed: count > 1 ? () => _step(1) : null,
                        ),
                      ],
                    )
                  : GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragStart: (_) => _dragDistance = 0,
                      onHorizontalDragUpdate: (details) {
                        _dragDistance += details.delta.dx;
                      },
                      onHorizontalDragEnd: (_) {
                        if (_dragDistance.abs() >= 36 * scale) {
                          _step(_dragDistance < 0 ? 1 : -1);
                        }
                        _dragDistance = 0;
                      },
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SizedBox(
                            width: constraints.maxWidth,
                            height: carouselHeight,
                            child: AnimatedBuilder(
                              animation: _animation,
                              builder: (context, child) => Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: _buildLayers(
                                  scale,
                                  centerW,
                                  centerH,
                                  count,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),

            SizedBox(height: isMobile ? 30 : 20 * scale),
            Text(
              '${count == 0 ? 0 : _current + 1} / $count',
              style: SectionTheme.body(scale).copyWith(
                fontFamily: isMobile ? SectionTheme.fontFamily : null,
                fontSize: isMobile ? 10 : 14 * scale,
                color: isMobile
                    ? SectionTheme.inkSoft.withValues(alpha: 0.65)
                    : SectionTheme.inkSoft,
                letterSpacing: isMobile ? 0.4 : 1 * scale,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _openFullAlbum,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Xem toàn bộ album'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SectionTheme.ink,
                  minimumSize: const Size(0, 48),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Dựng các lớp ảnh, vẽ từ xa tâm -> gần tâm để ảnh gần nằm TRÊN (chồng lớp).
  List<Widget> _buildLayers(
    double scale,
    double centerW,
    double centerH,
    int count,
  ) {
    // Bước lệch ngang giữa các lớp (ảnh gần tâm cách tâm bao xa).
    final step = centerW * 0.52;
    final layers = <_Layer>[];

    // Tâm ảo liên tục (đã chuẩn hóa về [0,count)). Lấy ảnh nguyên gần tâm nhất
    // và phần lẻ để trượt mượt khi đang animate.
    final base = _displayIndex.round();
    final frac = _displayIndex - base;

    // Duyệt quanh tâm, index bao vòng (wrap-around) để luôn đủ các lớp hai bên,
    // kể cả khi ở ảnh đầu hoặc ảnh cuối. (An toàn khi count > 2*_sideCount+1.)
    for (var offset = -_sideCount; offset <= _sideCount; offset++) {
      final index = ((base + offset) % count + count) % count;

      // Vị trí tương đối tới tâm, có nội suy mượt bằng phần lẻ.
      final rel = offset - frac;
      final dist = rel.abs();
      final clamped = dist.clamp(0.0, _sideCount.toDouble());

      // Càng xa tâm càng nhỏ, mờ và lệch ngang nhiều hơn.
      final itemScale = 1 - 0.16 * clamped;
      final opacity = (1 - 0.30 * clamped).clamp(0.0, 1.0);
      final dx = rel * step;

      layers.add(
        _Layer(
          index: index,
          dx: dx,
          scale: itemScale,
          opacity: opacity,
          dist: dist,
        ),
      );
    }

    // Sắp xếp: xa tâm trước (dưới), gần tâm sau (trên).
    layers.sort((a, b) => b.dist.compareTo(a.dist));

    return [
      for (final l in layers)
        Transform.translate(
          offset: Offset(l.dx, 0),
          child: Transform.scale(
            scale: l.scale,
            child: Opacity(
              opacity: l.opacity,
              child: GestureDetector(
                onTap: () {
                  // Bấm ảnh giữa -> phóng to (lightbox).
                  // Bấm ảnh hai bên -> trượt tới ảnh đó.
                  if (l.dist < 0.5) {
                    _openLightbox(l.index);
                  } else {
                    _step(l.dx < 0 ? -1 : 1);
                  }
                },
                child: _GalleryImage(
                  imagePath: _carouselImagePath(l.index),
                  width: centerW,
                  height: centerH,
                  scale: scale,
                  // Ảnh không phải trung tâm thì làm tối nhẹ cho lùi ra sau.
                  dim: l.dist > 0.5,
                ),
              ),
            ),
          ),
        ),
    ];
  }

  String _carouselImagePath(int index) {
    final thumbnails = widget.thumbnailPaths;
    if (thumbnails == null || index >= thumbnails.length) {
      return widget.imagePaths[index];
    }
    return thumbnails[index];
  }

  /// Mở overlay phóng to ảnh, cho phép vuốt chuyển và pinch-zoom.
  Future<void> _openLightbox(int startIndex) async {
    _isLightboxOpen = true;
    _cancelAutoAdvance();
    final result = await Navigator.of(context).push<int>(
      PageRouteBuilder<int>(
        opaque: false,
        barrierColor: Colors.black87,
        barrierDismissible: true,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, animation, secondaryAnimation) =>
            _GalleryLightbox(
              imagePaths: widget.imagePaths,
              initialIndex: startIndex,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    _isLightboxOpen = false;
    if (!mounted) return;
    // Đồng bộ carousel về ảnh cuối cùng người dùng xem trong lightbox.
    if (result != null && result != _current) {
      setState(() {
        _current = result;
        _displayIndex = result.toDouble();
      });
    }
    _scheduleAutoAdvance();
  }
}

/// Small visible circles keep the reference layout, with a 44px touch target.
class _GalleryNavigationButton extends StatelessWidget {
  const _GalleryNavigationButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      icon: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: onPressed == null
              ? const Color(0xFFABA49D)
              : const Color(0xFF716C67),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    ),
  );
}

/// Native paging keeps mobile scrolling on the viewport's scroll path instead
/// of rebuilding five filtered image layers for every animation frame.
class _MobileGalleryCarousel extends StatefulWidget {
  const _MobileGalleryCarousel({
    super.key,
    required this.imagePaths,
    required this.selectedIndex,
    required this.imageWidth,
    required this.imageHeight,
    required this.scale,
    required this.onChanged,
    required this.onOpen,
    required this.onScrollingChanged,
  });

  final List<String> imagePaths;
  final int selectedIndex;
  final double imageWidth;
  final double imageHeight;
  final double scale;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onOpen;
  final ValueChanged<bool> onScrollingChanged;

  @override
  State<_MobileGalleryCarousel> createState() => _MobileGalleryCarouselState();
}

class _MobileGalleryCarouselState extends State<_MobileGalleryCarousel> {
  late final PageController _controller;
  late int _page;

  int get _count => widget.imagePaths.length;

  @override
  void initState() {
    super.initState();
    _page = _count == 1 ? 0 : _count * 1000 + widget.selectedIndex;
    _controller = PageController(initialPage: _page);
  }

  @override
  void didUpdateWidget(covariant _MobileGalleryCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page % _count == widget.selectedIndex &&
        oldWidget.imagePaths.length == _count) {
      return;
    }

    // A lightbox can return a different photo. Jump directly to its equivalent
    // virtual page; normal carousel changes already match the selected index.
    final target = _count == 1
        ? 0
        : (_page ~/ _count) * _count + widget.selectedIndex;
    _page = target;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasClients) _controller.jumpToPage(target);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void step(int direction) => _animateTo(_page + direction);

  void _animateTo(int page) {
    if (_count <= 1 ||
        !_controller.hasClients ||
        _controller.position.isScrollingNotifier.value) {
      return;
    }
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth != 0) return false;
        if (notification is ScrollStartNotification) {
          widget.onScrollingChanged(true);
        } else if (notification is ScrollEndNotification) {
          widget.onScrollingChanged(false);
        }
        return false;
      },
      child: PageView.builder(
        controller: _controller,
        itemCount: _count == 1 ? 1 : null,
        physics: _count == 1 ? const NeverScrollableScrollPhysics() : null,
        onPageChanged: (page) {
          _page = page;
          widget.onChanged(page % _count);
        },
        itemBuilder: (context, page) {
          final index = page % _count;
          return Center(
            child: Semantics(
              button: true,
              label: 'Mở ảnh cưới ${index + 1}',
              child: GestureDetector(
                onTap: () {
                  if (page == _page) {
                    widget.onOpen(index);
                  } else {
                    _animateTo(page);
                  }
                },
                child: _GalleryImage(
                  imagePath: widget.imagePaths[index],
                  width: widget.imageWidth,
                  height: widget.imageHeight,
                  scale: widget.scale,
                  dim: false,
                  lightweight: true,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Layer {
  _Layer({
    required this.index,
    required this.dx,
    required this.scale,
    required this.opacity,
    required this.dist,
  });

  final int index;
  final double dx;
  final double scale;
  final double opacity;
  final double dist;
}

/// Ảnh bo góc lớn với bóng đổ (không viền polaroid, đứng thẳng).
class _GalleryImage extends StatelessWidget {
  const _GalleryImage({
    required this.imagePath,
    required this.width,
    required this.height,
    required this.scale,
    required this.dim,
    this.lightweight = false,
  });

  final String imagePath;
  final double width;
  final double height;
  final double scale;
  final bool dim;
  final bool lightweight;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      imagePath,
      width: width,
      height: height,
      fit: BoxFit.cover,
      filterQuality: lightweight ? FilterQuality.low : FilterQuality.medium,
    );

    if (lightweight) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16 * scale),
        child: image,
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16 * scale),
        boxShadow: dim
            ? null
            : [
                BoxShadow(
                  color: const Color(0x405A473B),
                  blurRadius: 20 * scale,
                  offset: Offset(0, 8 * scale),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16 * scale),
        child: RepaintBoundary(
          child: dim
              ? ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    Colors.white.withValues(alpha: 0.35),
                    BlendMode.srcOver,
                  ),
                  child: image,
                )
              : image,
        ),
      ),
    );
  }
}

/// Overlay xem ảnh phóng to toàn màn hình.
/// - Vuốt ngang để chuyển ảnh (xoay vòng).
/// - Pinch-zoom / kéo để phóng to từng ảnh (InteractiveViewer).
/// - Bấm nền tối hoặc nút X để đóng; trả về index ảnh đang xem.
class _GalleryLightbox extends StatefulWidget {
  const _GalleryLightbox({
    required this.imagePaths,
    required this.initialIndex,
  });

  final List<String> imagePaths;
  final int initialIndex;

  @override
  State<_GalleryLightbox> createState() => _GalleryLightboxState();
}

class _GalleryLightboxState extends State<_GalleryLightbox> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop(_index);

  @override
  Widget build(BuildContext context) {
    final count = widget.imagePaths.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Bấm nền tối để đóng.
          Positioned.fill(
            child: GestureDetector(
              onTap: _close,
              behavior: HitTestBehavior.opaque,
            ),
          ),

          // Trình xem ảnh vuốt ngang + pinch-zoom.
          PageView.builder(
            controller: _controller,
            itemCount: count,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              return Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Image.asset(
                      widget.imagePaths[i],
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              );
            },
          ),

          // Nút đóng.
          Positioned(
            top: 16,
            right: 16,
            child: SafeArea(
              child: _LightboxButton(icon: Icons.close_rounded, onTap: _close),
            ),
          ),

          // Chỉ số ảnh.
          Positioned(
            bottom: 28,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Text(
                '${_index + 1} / $count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút tròn bán trong suốt dùng trong lightbox.
class _LightboxButton extends StatelessWidget {
  const _LightboxButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white24,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
