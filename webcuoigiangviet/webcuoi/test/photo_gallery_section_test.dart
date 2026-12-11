import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/photo_gallery/photo_gallery_section.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/widgets/invitation_scroll_view.dart';

const _fullImages = [
  'assets/images/couple/full/img_5425.webp',
  'assets/images/couple/full/img_5427.webp',
  'assets/images/couple/full/img_5725.webp',
];
const _thumbnails = [
  'assets/images/couple/thumbnails/img_5425.webp',
  'assets/images/couple/thumbnails/img_5427.webp',
  'assets/images/couple/thumbnails/img_5725.webp',
];

void main() {
  testWidgets('mobile album centers one portrait between external arrows', (
    tester,
  ) async {
    for (final width in [320.0, 375.0, 390.0, 430.0, 570.0]) {
      await _pumpGallery(tester, width: width);
      final label = '$width px';
      final imageFinder = _thumbnailImages().hitTestable();
      expect(imageFinder, findsOneWidget, reason: label);
      final image = tester.getRect(imageFinder);
      final previous = tester.getRect(
        find.byKey(const ValueKey('gallery_previous')),
      );
      final next = tester.getRect(find.byKey(const ValueKey('gallery_next')));

      // PageView rounds its fractional viewport size to a logical pixel.
      expect(image.center.dx, closeTo(width / 2, 1), reason: label);
      expect(image.width, lessThanOrEqualTo(260), reason: label);
      expect(
        image.width / image.height,
        closeTo(13 / 18, 0.001),
        reason: label,
      );
      expect(previous.right, lessThanOrEqualTo(image.left), reason: label);
      expect(next.left, greaterThanOrEqualTo(image.right), reason: label);
      expect(previous.left, greaterThanOrEqualTo(0), reason: label);
      expect(next.right, lessThanOrEqualTo(width), reason: label);
      expect(previous.center.dy, closeTo(image.center.dy, 1), reason: label);
      expect(next.center.dy, closeTo(image.center.dy, 1), reason: label);
      expect(
        tester.getRect(find.text('1 / 3')).top,
        greaterThan(image.bottom),
        reason: label,
      );
      expect(tester.takeException(), isNull, reason: label);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('mobile album arrows move in both directions and wrap', (
    tester,
  ) async {
    await _pumpGallery(tester);
    await tester.tap(find.byKey(const ValueKey('gallery_previous')));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('gallery_next')));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('gallery_next')));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'mobile album swipes and advances every three seconds cyclically',
    (tester) async {
      await _pumpGallery(tester);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(_thumbnailImages().evaluate().length, lessThanOrEqualTo(3));

      await tester.drag(find.byType(PageView), const Offset(-180, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);

      await _advanceAutomatically(tester);
      expect(find.text('3 / 3'), findsOneWidget);
      await _advanceAutomatically(tester);
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'mobile album permits vertical page scrolling and pauses hidden',
    (tester) async {
      await _pumpGallery(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('1 / 3'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _advanceAutomatically(tester);
      expect(find.text('2 / 3'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(0, -700));
      await tester.pumpAndSettle();
      final position = Scrollable.of(tester.element(find.text('ALBUM ẢNH')))
          .position;
      expect(position.pixels, greaterThan(0));
      expect(find.byType(PageView), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('2 / 3'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('mobile album opens originals and synchronizes after lightbox', (
    tester,
  ) async {
    await _pumpGallery(tester);
    await tester.tap(_imageAt(_thumbnails.first).hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsWidgets);
    expect(_imageAt(_fullImages.first), findsWidgets);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('1 / 3'), findsNWidgets(2));
    await tester.drag(find.byType(PageView).last, const Offset(-390, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('album stays deferred and pauses outside a sliver viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InvitationScrollView(
            controller: controller,
            viewportWidth: 390,
            canvasWidth: 390,
            backgroundAsset: 'assets/images/backgrounds/mainBG.mobile.webp',
            children: const [
              SizedBox(height: 1200),
              PhotoGallerySection(
                scale: 0.72,
                imagePaths: _fullImages,
                thumbnailPaths: _thumbnails,
              ),
              SizedBox(height: 1600),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PageView, skipOffstage: false), findsNothing);
    tester.view.physicalSize = const Size(390, 1400);
    await tester.pumpAndSettle();
    expect(find.byType(PageView, skipOffstage: false), findsOneWidget);
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();
    expect(find.byType(PageView, skipOffstage: false), findsNothing);
    controller.jumpTo(1200);
    await tester.pumpAndSettle();
    expect(find.byType(PageView, skipOffstage: false), findsOneWidget);
    await _advanceAutomatically(tester);
    expect(find.text('2 / 3'), findsOneWidget);
    controller.jumpTo(2200);
    await tester.pumpAndSettle();
    expect(find.byType(PageView, skipOffstage: false), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('2 / 3', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Finder _imageAt(String path) => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName == path,
);

Finder _thumbnailImages() => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.contains('/thumbnails/'),
);

Future<void> _pumpGallery(WidgetTester tester, {double width = 390}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              PhotoGallerySection(
                scale: 0.72,
                imagePaths: _fullImages,
                thumbnailPaths: _thumbnails,
              ),
              SizedBox(height: 1600),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _advanceAutomatically(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}
