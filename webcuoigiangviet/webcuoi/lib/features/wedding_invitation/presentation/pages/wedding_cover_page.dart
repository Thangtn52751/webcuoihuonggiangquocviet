import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../sections/section_theme.dart';
import '../widgets/falling_leaves_layer.dart';
import '../wedding_music.dart';
import 'wedding_invitation_page.dart';

class WeddingCoverPage extends StatefulWidget {
  const WeddingCoverPage({super.key});

  static const _background = Color(0xFFE8D3BC);
  static const _ink = Color(0xFF806D61);

  @override
  State<WeddingCoverPage> createState() => _WeddingCoverPageState();
}

class _WeddingCoverPageState extends State<WeddingCoverPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _openController;
  late final AudioPlayer _musicPlayer;
  bool _musicPlayerTransferred = false;
  bool _isOpening = false;

  @override
  void initState() {
    super.initState();
    _openController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _musicPlayer = AudioPlayer();
    unawaited(
      _musicPlayer.setReleaseMode(ReleaseMode.loop).catchError((Object error) {
        debugPrint('Could not set wedding music loop mode: $error');
      }),
    );
  }

  @override
  void dispose() {
    _openController.dispose();
    if (!_musicPlayerTransferred) {
      unawaited(_musicPlayer.dispose());
    }
    super.dispose();
  }

  Future<void> _openInvitation() async {
    if (_isOpening) return;
    setState(() => _isOpening = true);
    unawaited(
      _musicPlayer
          .play(
            AssetSource(weddingMusicAssetForWidth(MediaQuery.widthOf(context))),
          )
          .catchError((Object error) {
            debugPrint('Could not start wedding music: $error');
          }),
    );
    await _openController.forward();
    if (!mounted) return;

    _musicPlayerTransferred = true;
    final isMobile = MediaQuery.widthOf(context) <= 720;
    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        transitionDuration: Duration(milliseconds: isMobile ? 260 : 700),
        reverseTransitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (context, animation, secondaryAnimation) =>
            WeddingInvitationPage(musicPlayer: _musicPlayer),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurveTween(
            curve: const Interval(0, 0.86, curve: Curves.easeOutCubic),
          ).animate(animation);
          if (isMobile) return FadeTransition(opacity: fade, child: child);

          final entrance = CurveTween(curve: Curves.easeOutCubic)
              .animate(animation);
          final scale = Tween<double>(
            begin: 0.975,
            end: 1,
          ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation);

          return FadeTransition(
            opacity: fade,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.025),
                end: Offset.zero,
              ).animate(entrance),
              child: ScaleTransition(scale: scale, child: child),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.widthOf(context) <= 720;

    return Scaffold(
      backgroundColor: WeddingCoverPage._background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!isMobile)
            const Positioned.fill(
              child: IgnorePointer(child: FallingLeavesLayer(count: 8)),
            ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availableWidth = math.max(
                  0.0,
                  constraints.maxWidth - 32.0,
                );
                final scale = math.min(1.0, availableWidth / 520.0);

                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: AnimatedBuilder(
                      animation: _openController,
                      builder: (context, child) {
                        final progress = Curves.easeInOutCubic.transform(
                          _openController.value,
                        );
                        final coverOpacity =
                            1 -
                            Interval(
                              0.56,
                              1,
                              curve: Curves.easeInCubic,
                            ).transform(_openController.value);

                        return Transform.translate(
                          offset: Offset(0, -18 * progress),
                          child: Transform.rotate(
                            angle: -0.012 * progress,
                            child: Transform.scale(
                              scale: 1 + 0.1 * progress,
                              child: Opacity(
                                opacity: coverOpacity,
                                child: child,
                              ),
                            ),
                          ),
                        );
                      },
                      child: _buildCard(
                        scale,
                        isCompact: constraints.maxWidth < 600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(double scale, {required bool isCompact}) {
    final ink = WeddingCoverPage._ink;
    final cardFont = isCompact
        ? SectionTheme.mobileFontFamily
        : SectionTheme.fontFamily;
    final radius = BorderRadius.circular(8);
    final nameStyle = TextStyle(
      color: ink,
      fontFamily: SectionTheme.nameFontFamily,
      fontSize: math.max(30.0, 42 * scale),
      height: 1.08,
    );
    final detailStyle = TextStyle(
      color: ink,
      fontFamily: cardFont,
      fontSize: math.max(15.0, 17 * scale),
      height: 1.25,
      fontWeight: isCompact ? FontWeight.w500 : FontWeight.w400,
    );

    return Container(
      width: 520 * scale,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: const Color(0x3D5A473B),
            blurRadius: 20 * scale,
            offset: Offset(0, 8 * scale),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: const Color(0xFFFCF8F2),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Image.asset(
                  'assets/images/decorations/starterCard.webp',
                  fit: BoxFit.fitWidth,
                  excludeFromSemantics: true,
                ),
              ),
              Center(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    24 * scale,
                    114 * scale,
                    24 * scale,
                    34 * scale,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Quốc Việt',
                        textAlign: TextAlign.center,
                        style: nameStyle,
                      ),
                      Text(
                        '&',
                        style: nameStyle.copyWith(
                          fontSize: nameStyle.fontSize! * 0.68,
                        ),
                      ),
                      Text(
                        'Hương Giang',
                        textAlign: TextAlign.center,
                        style: nameStyle,
                      ),
                      const SizedBox(height: 10),
                      Image.asset(
                        'assets/icons/ic_split.webp',
                        width: math.max(38.0, 54 * scale),
                        height: math.max(16.0, 20 * scale),
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Thân Mời',
                        textAlign: TextAlign.center,
                        style: detailStyle,
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _isOpening ? null : _openInvitation,
                        style: TextButton.styleFrom(
                          backgroundColor: ink,
                          disabledBackgroundColor: ink,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white,
                          minimumSize: const Size(136, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          shape: const StadiumBorder(),
                          textStyle: detailStyle.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text(
                          'Mở thiệp',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
