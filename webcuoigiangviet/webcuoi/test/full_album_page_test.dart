import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:webcuoi/features/wedding_invitation/data/album_statistics.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/photo_gallery/album_png.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/photo_gallery/full_album_page.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/photo_gallery/photo_gallery_section.dart';

void main() {
  testWidgets('exports a photo and an album as real PNG files', (tester) async {
    await tester.runAsync(() async {
      const photo = 'assets/images/couple/full/img_5425.webp';
      const pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];

      final photoPng = await encodePhotoPng(photo);
      final thumbnails = const PhotoGallerySection(scale: 1).thumbnailPaths!;
      final albumPng = await encodeAlbumPng(thumbnails);
      expect(photoPng.take(8), orderedEquals(pngSignature));
      expect(albumPng.take(8), orderedEquals(pngSignature));
    });
  });

  test('album ranking sorts descending and keeps album order for ties', () {
    expect(
      rankAlbumPhotos(
        ['most', 'unliked', 'second', 'tied'],
        {'most': 8, 'second': 3, 'tied': 8},
      ),
      [0, 3, 2, 1],
    );
  });

  testWidgets('detail likes update shared ranking and can be removed', (
    tester,
  ) async {
    var ownLike = false;
    final client = MockClient((request) async {
      const photoId = 'img_5425';
      if (request.method == 'PATCH') {
        expect(request.url.path, endsWith('/album/likes/$photoId'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['visitorId'], matches(RegExp(r'^[a-f0-9]{32}$')));
        ownLike = body['liked'] as bool;
      }
      final like = {
        'photoId': photoId,
        'liked': ownLike,
        'count': ownLike ? 3 : 2,
      };
      return http.Response(
        jsonEncode({
          'data': request.method == 'GET' ? [like] : like,
        }),
        200,
      );
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: FullAlbumPage(
            imagePaths: [
              'assets/images/couple/full/img_5425.webp',
              'assets/images/couple/full/img_5427.webp',
            ],
            thumbnailPaths: [
              'assets/images/couple/thumbnails/img_5425.webp',
              'assets/images/couple/thumbnails/img_5427.webp',
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final firstPhoto = find.text('🥇 Ảnh 1');
      expect(find.text('Thống kê lượt yêu thích'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.ensureVisible(firstPhoto);
      await tester.pumpAndSettle();
      await tester.tap(firstPhoto);
      await tester.pumpAndSettle();
      Finder inDetail(Finder finder) =>
          find.descendant(of: find.byType(Dialog), matching: finder);
      expect(inDetail(find.byTooltip('Tải ảnh 1')), findsOneWidget);
      await tester.tap(inDetail(find.byIcon(Icons.favorite_border_rounded)));
      await tester.pumpAndSettle();
      expect(inDetail(find.byIcon(Icons.favorite_rounded)), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng ảnh'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Thống kê lượt yêu thích'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Ảnh 1 được yêu thích nhất'), findsOneWidget);
      final zero = find.text('0 lượt tim');
      final three = find.text('3 lượt tim');
      expect(tester.getCenter(three).dy, lessThan(tester.getCenter(zero).dy));
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tap(firstPhoto);
      await tester.pumpAndSettle();
      await tester.tap(inDetail(find.byIcon(Icons.favorite_rounded)));
      await tester.pumpAndSettle();
      expect(ownLike, isFalse);
    }, () => client);
  });
}
