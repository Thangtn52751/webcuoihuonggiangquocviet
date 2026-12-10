import 'dart:math';

final _visitorId = List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

String albumVisitorId() => _visitorId;
