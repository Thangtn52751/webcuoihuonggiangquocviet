import 'dart:convert';

import 'package:http/http.dart' as http;

typedef AlbumLike = ({String photoId, int count, bool liked});

class InvitationApi {
  InvitationApi._();

  static const _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://webcuoi-khac-chinh.vercel.app/api',
  );
  static const slug = String.fromEnvironment(
    'INVITATION_SLUG',
    defaultValue: 'minimalism-nau-demo',
  );
  static const albumSlug = String.fromEnvironment(
    'ALBUM_INVITATION_SLUG',
    defaultValue: 'quoc-viet-huong-giang',
  );
  static final _client = http.Client();

  static Uri _uri(String suffix, {String invitationSlug = slug}) => Uri.parse(
    '$_baseUrl/invitations/${Uri.encodeComponent(invitationSlug)}$suffix',
  );

  static Future<List<AlbumLike>> loadAlbumLikes(String visitorId) async {
    final response = await _client
        .get(
          _uri(
            '/album/likes',
            invitationSlug: albumSlug,
          ).replace(queryParameters: {'visitorId': visitorId}),
        )
        .timeout(const Duration(seconds: 10));
    final data = _decodeResponse(response)['data'] as List<dynamic>;
    return data
        .map((entry) => _albumLike(entry as Map<String, dynamic>))
        .toList();
  }

  static Future<AlbumLike> setAlbumLike(
    String photoId,
    String visitorId,
    bool liked,
  ) async {
    final response = await _client
        .patch(
          _uri(
            '/album/likes/${Uri.encodeComponent(photoId)}',
            invitationSlug: albumSlug,
          ),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'visitorId': visitorId, 'liked': liked}),
        )
        .timeout(const Duration(seconds: 10));
    return _albumLike(
      _decodeResponse(response)['data'] as Map<String, dynamic>,
    );
  }

  static AlbumLike _albumLike(Map<String, dynamic> data) => (
    photoId: data['photoId'] as String,
    count: data['count'] as int,
    liked: data['liked'] as bool,
  );

  static Future<Map<String, dynamic>> submitRsvp({
    required String guestName,
    required bool attending,
    required int guestCount,
    String note = '',
  }) async {
    final response = await _client
        .post(
          _uri('/rsvps'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'guestName': guestName,
            'attendance': attending ? 'attending' : 'not-attending',
            'guestCount': attending ? guestCount : 0,
            'note': note,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return _decodeResponse(response);
  }

  static Future<List<Map<String, dynamic>>> loadGuestbook() async {
    final response = await _client
        .get(_uri('/guestbook?page=1&limit=20'))
        .timeout(const Duration(seconds: 10));
    final result = _decodeResponse(response);
    final entries = result['data'];
    if (entries is! List) return const [];
    return entries
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> loadFamilyMaps() async {
    final response = await _client
        .get(_uri('/map/families'))
        .timeout(const Duration(seconds: 10));
    final result = _decodeResponse(response);
    final data = result['data'];
    final locations = data is Map ? data['locations'] : null;
    if (locations is! List) return const [];
    return locations
        .whereType<Map>()
        .map((location) => Map<String, dynamic>.from(location))
        .toList();
  }

  static Future<Map<String, dynamic>> addGuestbookEntry({
    required String name,
    required String message,
  }) async {
    final response = await _client
        .post(
          _uri('/guestbook'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'name': name, 'message': message}),
        )
        .timeout(const Duration(seconds: 10));
    return _decodeResponse(response);
  }

  static Map<String, dynamic> _decodeResponse(http.Response response) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw InvitationApiException('Máy chủ trả về dữ liệu không hợp lệ.');
    }

    final body = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw InvitationApiException(
        body['message']?.toString() ?? 'Không thể kết nối máy chủ.',
      );
    }
    return body;
  }
}

class InvitationApiException implements Exception {
  const InvitationApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
