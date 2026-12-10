import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/pages/wedding_cover_page.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/ceremony_info/ceremony_info_section.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/footer/invitation_footer_section.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/party_section/wedding_party_section.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/party_section/widgets/party_section_actions.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/party_section/widgets/wedding_calendar_card.dart';
import 'package:webcuoi/features/wedding_invitation/presentation/sections/party_section/widgets/wedding_event_information.dart';
import 'package:webcuoi/main.dart';

void main() {
  testWidgets('footer uses the matching artwork and aspect ratio', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const artwork = [
      ('footerMobile_PC.webp', Size(390, 574)),
      ('footerPC_BG.webp', Size(1440, 644)),
    ];
    for (final (fileName, size) in artwork) {
      tester.view.physicalSize = Size(size.width, 800);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: InvitationFooterSection()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final image = find.image(
        AssetImage('assets/images/decorations/$fileName'),
      );
      expect(image, findsOneWidget);
      final renderedSize = tester.getSize(image);
      expect(renderedSize.width, closeTo(size.width, 0.01));
      expect(renderedSize.height, closeTo(size.height, 0.01));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('app starts on the wedding cover without loading audio first', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(WeddingCoverPage), findsOneWidget);
    expect(find.text('Mở thiệp'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'cover details stay in order and the button can scroll into view',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 260);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: const MyApp(),
        ),
      );
      final name = find.text('Hương Giang');
      final divider = find.image(
        const AssetImage('assets/icons/ic_split.webp'),
      );
      final greeting = find.text('Thân Mời');
      expect(find.text('13 tháng 12, 2026'), findsNothing);
      final button = find.widgetWithText(TextButton, 'Mở thiệp');
      expect(
        tester.getBottomLeft(name).dy,
        lessThan(tester.getTopLeft(divider).dy),
      );
      expect(
        tester.getBottomLeft(divider).dy,
        lessThan(tester.getTopLeft(greeting).dy),
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));

      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('ceremony and party sections fit common mobile widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;

    for (final width in [
      320.0,
      360.0,
      375.0,
      390.0,
      393.0,
      414.0,
      430.0,
      768.0,
      1024.0,
      1440.0,
    ]) {
      tester.view.physicalSize = Size(width, 1000);
      final scale = width < 600 ? 0.72 : 1.0;
      await _expectNoOverflow(tester, CeremonyInfoSection(scale: scale), width);
      await _expectNoOverflow(tester, WeddingPartySection(scale: scale), width);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets(
    'mobile party keeps its information, calendar and actions together',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final width in [320.0, 375.0, 390.0, 414.0, 430.0]) {
        for (final textScale in [1.0, 1.3]) {
          tester.view.physicalSize = Size(width, 1200);
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: WeddingPartySection(scale: 0.72),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final contextLabel = '$width px, text scale $textScale';
          expect(tester.takeException(), isNull, reason: contextLabel);

          final information = tester.getRect(
            find.byType(WeddingEventInformation),
          );
          final calendar = tester.getRect(find.byType(WeddingCalendarCard));
          final actions = tester.getRect(find.byType(PartySectionActions));
          expect(
            calendar.top - information.bottom,
            inInclusiveRange(16.0, 28.0),
            reason: 'No large empty gap before the calendar: $contextLabel',
          );
          expect(
            calendar.height / calendar.width,
            greaterThanOrEqualTo(0.65),
            reason: 'Calendar cells must remain readable: $contextLabel',
          );
          expect(
            actions.top - calendar.bottom,
            inInclusiveRange(8.0, 16.0),
            reason: 'Actions must stay next to the calendar: $contextLabel',
          );
          final artwork = tester.getRect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName.endsWith(
                    'Group_5.webp',
                  ),
            ),
          );
          expect(
            actions.bottom,
            lessThan(artwork.bottom - artwork.height * 68 / 1077),
            reason: 'Both actions must be inside the card: $contextLabel',
          );
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('ceremony card focuses on the couple and wedding date', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final width in [320.0, 375.0, 390.0, 430.0]) {
      tester.view.physicalSize = Size(width, 1000);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CeremonyInfoSection(scale: 0.72),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$width px');

      expect(find.text('THÔNG TIN LỄ CƯỚI'), findsNothing);
      expect(find.text('Nhà trai'), findsNothing);
      expect(find.text('Nhà gái'), findsNothing);
      expect(find.textContaining('Nguyễn Khắc Phác'), findsNothing);
      expect(find.textContaining('Nguyễn Thị Chung'), findsNothing);
      expect(find.text('Vũ Thị Khoa'), findsNothing);
      final bride = tester.getRect(find.text('NHÀ GÁI'));
      final groom = tester.getRect(find.text('NHÀ TRAI'));
      expect(bride.top, groom.top);
      expect(bride.right, lessThan(groom.left));
      expect(find.text('11:00'), findsNWidgets(2));
      expect(find.text('16'), findsOneWidget);
      expect(find.text('17'), findsOneWidget);
      expect(find.text('THÁNG 01 · 2027'), findsNWidgets(2));
      final artwork = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(
                'info_Card1.webp',
              ),
        ),
      );
      final cardCenter = artwork.left + artwork.width * 366 / 627;
      for (final label in ['Quốc Việt', 'Hương Giang']) {
        expect(find.text(label), findsOneWidget);
        expect(
          tester.getRect(find.text(label)).center.dx,
          closeTo(cardCenter, 0.1),
          reason: '$label at $width px',
        );
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _expectNoOverflow(
  WidgetTester tester,
  Widget section,
  double width,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: Center(child: section)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final exception = tester.takeException();
  expect(
    exception,
    isNull,
    reason: 'Layout overflow in ${section.runtimeType} at $width px',
  );
}
