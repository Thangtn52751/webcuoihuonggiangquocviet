import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

Future<ui.Image> _decode(String path, {int? width}) async {
  final data = await rootBundle.load(path);
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    targetWidth: width,
    allowUpscaling: false,
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

Future<Uint8List> _encode(ui.Image image) async {
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('PNG encoding failed');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

Future<Uint8List> encodePhotoPng(String path) async =>
    _encode(await _decode(path));

Future<Uint8List> encodeAlbumPng(List<String> thumbnails) async {
  const columns = 6;
  const margin = 36.0;
  const gap = 12.0;
  const tileWidth = 204.0;
  const tileHeight = 240.0;
  const header = 132.0;
  const width = margin * 2 + columns * tileWidth + (columns - 1) * gap;
  final rows = (thumbnails.length / columns).ceil();
  final height = (header + rows * (tileHeight + gap) + margin).ceil();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final images = <ui.Image>[];
  try {
    canvas.drawColor(const Color(0xFFFBF6EF), BlendMode.src);
    _label(canvas, 'Quốc Việt & Hương Giang', const Offset(margin, 29), 46);
    _label(
      canvas,
      'Album ảnh cưới · ${thumbnails.length} ảnh',
      const Offset(margin, 88),
      23,
    );

    final paint = Paint()..filterQuality = FilterQuality.medium;
    for (var index = 0; index < thumbnails.length; index++) {
      final image = await _decode(thumbnails[index], width: tileWidth.toInt());
      images.add(image);
      final rect = Rect.fromLTWH(
        margin + (index % columns) * (tileWidth + gap),
        header + (index ~/ columns) * (tileHeight + gap),
        tileWidth,
        tileHeight,
      );
      final imageSize = Size(image.width.toDouble(), image.height.toDouble());
      final fitted = applyBoxFit(BoxFit.cover, imageSize, rect.size);
      final crop = Alignment.center.inscribe(
        fitted.source,
        Offset.zero & imageSize,
      );
      canvas.drawImageRect(image, crop, rect, paint);
    }

    final picture = recorder.endRecording();
    try {
      return await _encode(await picture.toImage(width.toInt(), height));
    } finally {
      picture.dispose();
    }
  } finally {
    if (recorder.isRecording) recorder.endRecording().dispose();
    for (final image in images) {
      image.dispose();
    }
  }
}

void _label(Canvas canvas, String text, Offset offset, double size) {
  final label = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: const Color(0xFF5C4135),
        fontFamily: 'CormorantGaramond',
        fontSize: size,
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  label.paint(canvas, offset);
  label.dispose();
}
