/// Канонические публичные объявления из notifications.json основного репозитория.
library;

import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/constants.dart';
import '../storage/db.dart';
import '../storage/settings.dart';
import 'notification_service.dart';

const announcementSourceUrl =
    'https://raw.githubusercontent.com/GeF00L1/ScheduleNHTK-Working/main/notifications.json';
const announcementApiUrl = '${AppConstants.githubApiBaseUrl}/repos/'
    '${AppConstants.githubOwner}/${AppConstants.githubRepo}/contents/notifications.json?ref=main';
const announcementRefreshInterval = Duration(minutes: 10);

class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.startsAt,
    required this.expiresAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime startsAt;
  final DateTime expiresAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'startsAt': startsAt.toUtc().toIso8601String(),
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };

  static Announcement? tryParse(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    const keys = {'id', 'title', 'body', 'startsAt', 'expiresAt'};
    if (value.keys.any((key) => !keys.contains(key)) || value.length != keys.length) {
      return null;
    }
    final id = value['id'];
    final title = value['title'];
    final body = value['body'];
    final startRaw = value['startsAt'];
    final endRaw = value['expiresAt'];
    if (id is! String || !RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$').hasMatch(id)) {
      return null;
    }
    if (title is! String || title.trim().isEmpty || title.length > 120 || _hasControls(title)) {
      return null;
    }
    if (body is! String || body.trim().isEmpty || body.length > 1000 || _hasControls(body)) {
      return null;
    }
    final startsAt = _parseUtc(startRaw);
    final expiresAt = _parseUtc(endRaw);
    if (startsAt == null || expiresAt == null || !expiresAt.isAfter(startsAt)) {
      return null;
    }
    return Announcement(
      id: id,
      title: title.trim(),
      body: body.trim(),
      startsAt: startsAt,
      expiresAt: expiresAt,
    );
  }

  static bool _hasControls(String value) =>
      RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]').hasMatch(value);

  static DateTime? _parseUtc(Object? value) {
    if (value is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,3})?Z$')
            .hasMatch(value)) {
      return null;
    }
    return DateTime.tryParse(value)?.toUtc();
  }
}

class AnnouncementService {
  AnnouncementService(this._db, {Dio? dio, Future<void> Function(int,String,String)? show})
    : _show = show ?? NotificationService.instance.showAnnouncement, _dio = dio ?? Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15)));

  final Future<void> Function(int,String,String) _show;
  final AppDb _db;
  final Dio _dio;
  static const _payloadKey = 'announcementPayloadV1';
  static const _etagKey = 'announcementEtagV1';
  static const _checkedAtKey = 'announcementCheckedAtV1';
  static const _dismissedKey = 'announcementDismissedV1';

  Future<List<Announcement>> refresh({bool force = false}) async {
    final now = DateTime.now().toUtc();
    final cachedRaw = await _db.getSyncValue(_payloadKey);
    final cached = _parseDocument(cachedRaw);
    final checkedAtRaw = await _db.getSyncValue(_checkedAtKey);
    final checkedAt = int.tryParse(checkedAtRaw ?? '') ?? 0;
    if (!force && now.millisecondsSinceEpoch - checkedAt < announcementRefreshInterval.inMilliseconds) {
      return _activeAndUndismissed(cached, now);
    }

    // Manual sync reads the same branch and file that the publisher updates.
    // The raw CDN can cache the old file for several minutes after a commit.
    final sources = force
        ? [announcementApiUrl, announcementSourceUrl]
        : [announcementSourceUrl, announcementApiUrl];
    for (final url in sources) {
      try {
        final raw = url == announcementSourceUrl;
        final etag = raw ? await _db.getSyncValue(_etagKey) : null;
        final response = await _dio.get<String>(
          url,
          options: Options(
            responseType: ResponseType.plain,
            headers: {
              if (!raw) 'Accept': 'application/vnd.github.raw+json',
              if (!force && cachedRaw != null && etag != null && etag.isNotEmpty)
                'If-None-Match': etag,
            },
            validateStatus: (status) => status == 304 || status == 200,
          ),
        );
        final posts = response.statusCode == 304
            ? cached
            : validateDocument(jsonDecode(response.data!));
        await _db.transaction(() async {
          if (response.statusCode != 304) {
            await _db.setSyncValue(_payloadKey, response.data!);
            await _db.setSyncValue(_etagKey, raw ? response.headers.value('etag') ?? '' : '');
          }
          await _db.setSyncValue(_checkedAtKey, '${now.millisecondsSinceEpoch}');
        });
        return await _activeAndUndismissed(posts, now);
      } on DioException {
        continue;
      } on FormatException {
        continue;
      }
    }
    // A failed request must not suppress a retry after connectivity returns.
    return _activeAndUndismissed(cached, now);
  }

  Future<void> notifyNew(List<Announcement> items) async {
    if (items.isEmpty || !(await SettingsService().load()).notificationsEnabled) return;
    for (final item in items) {
      final key = 'announcementSent.${item.id}';
      if (!await _db.claimAnnouncement(key)) continue;
      // Stable IDs let Android replace concurrent foreground/background deliveries.
      final id = item.id.codeUnits.fold<int>(0, (a, b) => (31 * a + b) & 0x3fffffff);
      try {
        await _show(id, item.title, item.body);
      } catch (_) {
        await _db.releaseAnnouncement(key);
      }
    }
  }

  Future<void> dismiss(String id) async {
    final raw = await _db.getSyncValue(_dismissedKey);
    final ids = <String>{};
    try {
      final decoded = jsonDecode(raw ?? '[]');
      if (decoded is List) ids.addAll(decoded.whereType<String>());
    } catch (_) {}
    ids.add(id);
    await _db.setSyncValue(_dismissedKey, jsonEncode(ids.toList().reversed.take(200).toList()));
  }

  Future<List<Announcement>> _activeAndUndismissed(
    List<Announcement> announcements,
    DateTime now,
  ) async {
    final raw = await _db.getSyncValue(_dismissedKey);
    final dismissed = <String>{};
    try {
      final decoded = jsonDecode(raw ?? '[]');
      if (decoded is List) dismissed.addAll(decoded.whereType<String>());
    } catch (_) {}
    return announcements
        .where((item) => !dismissed.contains(item.id) &&
            !item.startsAt.isAfter(now) && item.expiresAt.isAfter(now))
        .toList();
  }

  List<Announcement> _parseDocument(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      return validateDocument(jsonDecode(raw));
    } catch (_) {
      return const [];
    }
  }

  static List<Announcement> validateDocument(Object? value) {
    if (value is! Map<String, dynamic> ||
        value.keys.any((key) => !{'schemaVersion', 'announcements'}.contains(key)) ||
        value['schemaVersion'] != 1 ||
        value['announcements'] is! List) {
      throw const FormatException('Некорректная схема notifications.json');
    }
    final entries = <Announcement>[];
    final ids = <String>{};
    for (final raw in value['announcements'] as List) {
      final item = Announcement.tryParse(raw);
      if (item == null || !ids.add(item.id)) {
        throw const FormatException('Некорректное объявление');
      }
      entries.add(item);
    }
    return entries;
  }
}
