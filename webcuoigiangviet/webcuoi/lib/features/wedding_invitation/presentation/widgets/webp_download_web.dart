import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

Future<bool> downloadWebpAsset(String assetPath, String fileName) async {
  try {
    final data = await rootBundle.load(assetPath);
    final imageBytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    return downloadImageBytes(imageBytes, fileName, mimeType: 'image/webp');
  } catch (_) {
    return false;
  }
}

bool downloadImageBytes(
  Uint8List bytes,
  String fileName, {
  required String mimeType,
}) {
  try {
    final parts = <web.BlobPart>[bytes.toJS].toJS;
    final blob = web.Blob(parts, web.BlobPropertyBag(type: mimeType));
    final objectUrl = web.URL.createObjectURL(blob);
    final link = web.document.createElement('a') as web.HTMLAnchorElement;
    link.href = objectUrl;
    link.download = fileName;
    link.style.display = 'none';
    web.document.body?.appendChild(link);
    link.click();
    link.remove();
    unawaited(
      Future<void>.delayed(
        const Duration(seconds: 1),
        () => web.URL.revokeObjectURL(objectUrl),
      ),
    );
    return true;
  } catch (_) {
    return false;
  }
}
