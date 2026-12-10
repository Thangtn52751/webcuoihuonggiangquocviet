import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../section_theme.dart';

class CoverHeaderSection extends StatelessWidget {
  const CoverHeaderSection({
    super.key,
    required this.scale,
    this.overline = 'THE WEDDING OF',
    this.coupleNames = 'Khắc Chính & Nguyễn Trang',
  });

  final double scale;
  final String overline;
  final String coupleNames;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.widthOf(context);
    final photoWidth = math.min(450 * scale, screenWidth * 0.56);
    final singleLineNames = coupleNames
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\s*&\s*'), ' & ')
        .trim();

    return Padding(
      padding: EdgeInsets.only(top: 48 * scale, bottom: 38 * scale),
      child: Column(
        children: [
          Text(
            overline.toUpperCase(),
            textAlign: TextAlign.center,
            style: SectionTheme.overline(scale).copyWith(
              fontFamily: SectionTheme.fontFamilyFor(context),
              fontSize: 14 * scale,
              fontWeight: SectionTheme.weightFor(context, FontWeight.w400),
            ),
          ),
          SizedBox(height: 14 * scale),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                singleLineNames,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: SectionTheme.displayName(scale).copyWith(
                  color: SectionTheme.inkSoft,
                  fontSize: 42 * scale,
                  letterSpacing: 0.15 * scale,
                  height: 1.05,
                ),
              ),
            ),
          ),
          SizedBox(height: 24 * scale),
          SizedBox(
            width: photoWidth,
            height: photoWidth * 829 / 553,
            child: Stack(
              children: [
                Positioned(
                  top: photoWidth * 0.10,
                  left: photoWidth * 0.13,
                  right: photoWidth * 0.11,
                  bottom: photoWidth * 0.20,
                  child: Transform.rotate(
                    angle: -math.pi / 36,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: Color(0xFFFCF8F2),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x305A473B),
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          photoWidth * 0.03,
                          photoWidth * 0.03,
                          photoWidth * 0.03,
                          photoWidth * 0.13,
                        ),
                        child: Image.asset(
                          'assets/images/couple/full/img_5425.webp',
                          fit: BoxFit.cover,
                          semanticLabel:
                              'Ảnh cưới của Quốc Việt và Hương Giang',
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: photoWidth * 0.06,
                  left: photoWidth * 0.38,
                  width: photoWidth * 0.26,
                  height: photoWidth * 0.07,
                  child: Transform.rotate(
                    angle: -math.pi / 48,
                    child: const ColoredBox(color: Color(0xD9E5CCAA)),
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: 0,
                  width: photoWidth * 0.33,
                  child: Image.asset(
                    'assets/images/decorations/dried_flower.webp',
                    excludeFromSemantics: true,
                  ),
                ),
                Positioned(
                  right: photoWidth * 0.03,
                  bottom: photoWidth * 0.26,
                  width: photoWidth * 0.18,
                  child: Image.asset(
                    'assets/images/decorations/heart_badge.webp',
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
