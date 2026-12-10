import 'package:web/web.dart' as web;

import 'album_visitor_stub.dart' as session;
import 'invitation_api.dart';

String? _visitorId;

String albumVisitorId() => _visitorId ??= _loadVisitorId();

String _loadVisitorId() {
  const key = 'webcuoi.album.visitor.${InvitationApi.albumSlug}';
  final fallback = session.albumVisitorId();
  try {
    final storage = web.window.localStorage;
    final saved = storage.getItem(key) ?? '';
    if (RegExp(r'^[a-f0-9]{32}$').hasMatch(saved)) return saved;
    storage.setItem(key, fallback);
  } catch (_) {
    // Keep one session ID when the browser blocks storage.
  }
  return fallback;
}
