/// Riverpod-провайдеры приложения.
library;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/network/schedule_client.dart';
import 'core/tz.dart';
import 'notifications/notification_service.dart';
import 'notifications/announcement_service.dart';
import 'schedule/models.dart';
import 'schedule/schedule_parser.dart';
import 'storage/db.dart';
import 'storage/schedule_repository.dart';
import 'storage/settings.dart';
import 'storage/sync_service.dart';
import 'widgets/widget_bridge.dart';
import 'widgets/widget_snapshot.dart';

// ----- Базовые сервисы -----

final dbProvider = Provider<AppDb>((ref) {
  final db = AppDb();
  ref.onDispose(db.close);
  return db;
});

final scheduleRepoProvider = Provider<ScheduleRepository>(
    (ref) => ScheduleRepository(ref.watch(dbProvider)));

final scheduleClientProvider = Provider<ScheduleClient>((ref) {
  final client = ScheduleClient();
  ref.onDispose(client.close);
  return client;
});

final settingsServiceProvider =
    Provider<SettingsService>((ref) => SettingsService());

// ----- Учебная группа (без логина и пароля) -----

final selectedGroupProvider =
    AsyncNotifierProvider<GroupController, String?>(GroupController.new);

class GroupController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    ensureTimezones();
    final profile = await ref.watch(dbProvider).profile();
    return _normalizeGroup(profile?.groupCode);
  }

  /// Выбор или смена учебной группы.
  Future<void> setGroup(String code) async {
    final cleaned = _normalizeGroup(code);
    if (cleaned == null) return;
    final db = ref.read(dbProvider);
    await db.saveProfile(
      fullName: null,
      login: null,
      groupCode: cleaned,
      authMethod: null,
    );
    state = AsyncData(cleaned);
  }

  static String? _normalizeGroup(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll('\u00AD', '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService.instance);

final announcementRefreshProvider = StateProvider<int>((ref) => 0);

final announcementServiceProvider = Provider<AnnouncementService>(
  (ref) => AnnouncementService(ref.watch(dbProvider)),
);

final syncServiceProvider = Provider<SyncService>((ref) => SyncService(
      db: ref.watch(dbProvider),
      repo: ref.watch(scheduleRepoProvider),
      client: ref.watch(scheduleClientProvider),
    ));

/// Координатор синхронизации + виджеты + уведомления.
final appCoordinatorProvider = Provider<AppCoordinator>((ref) {
  return AppCoordinator(
    db: ref.watch(dbProvider),
    repo: ref.watch(scheduleRepoProvider),
    sync: ref.watch(syncServiceProvider),
    settingsService: ref.watch(settingsServiceProvider),
    notifications: ref.watch(notificationServiceProvider),
  );
});

// ----- Настройки -----

final settingsProvider =
    AsyncNotifierProvider<SettingsController, AppSettingsData>(
        SettingsController.new);

class SettingsController extends AsyncNotifier<AppSettingsData> {
  @override
  Future<AppSettingsData> build() =>
      ref.watch(settingsServiceProvider).load();

  Future<void> setThemeOption(ThemeOption v) async {
    await ref.read(settingsServiceProvider).saveTheme(v);
    state = AsyncData(
        (state.value ?? const AppSettingsData()).copyWith(themeOption: v));
  }

  Future<void> setSyncInterval(SyncInterval v) async {
    await ref.read(settingsServiceProvider).saveSyncInterval(v);
    state = AsyncData(
        (state.value ?? const AppSettingsData()).copyWith(syncInterval: v));
  }

  Future<void> saveNotificationSettings(AppSettingsData s) async {
    await ref.read(settingsServiceProvider).saveNotifications(
          enabled: s.notificationsEnabled,
          remindMinutes: s.remindMinutesBefore,
          room: s.notifyRoomChange,
          time: s.notifyTimeChange,
          subject: s.notifySubjectChange,
          teachers: s.notifyTeachersChange,
          added: s.notifyAdded,
          removed: s.notifyRemoved,
        );
    state = AsyncData(s);
  }
}

// ----- Состояние синхронизации для UI -----

class SyncUiState {
  const SyncUiState({
    required this.running,
    this.lastError,
    this.lastSuccessMs,
    this.periodTitle,
  });
  final bool running;
  final String? lastError;
  final int? lastSuccessMs;
  final String? periodTitle;
}

/// Ручное и стартовое состояние синхронизации (для карточки на главном экране).
final syncStatusProvider =
    NotifierProvider<SyncStatusController, SyncUiState>(
        SyncStatusController.new);

class SyncStatusController extends Notifier<SyncUiState> {
  @override
  SyncUiState build() {
    return const SyncUiState(running: false);
  }

  Future<SyncOutcome> runSync({bool force = false}) async {
    state = SyncUiState(running: true, lastError: state.lastError);
    if (force) ref.read(announcementRefreshProvider.notifier).state++;
    final coordinator = ref.read(appCoordinatorProvider);
    final outcome = await coordinator.runSync(force: force);
    final db = ref.read(dbProvider);
    final last = await db.getSyncValue(SyncKeys.lastSyncMs);
    final title = await db.getSyncValue(SyncKeys.periodTitle);
    state = SyncUiState(
      running: false,
      lastError: outcome.ok ? null : outcome.error,
      lastSuccessMs: outcome.ok ? int.tryParse(last ?? '') : null,
      periodTitle: title,
    );
    return outcome;
  }

  Future<void> reloadFromDb() async {
    final db = ref.read(dbProvider);
    final last = await db.getSyncValue(SyncKeys.lastSyncMs);
    final error = await db.getSyncValue(SyncKeys.lastError);
    final title = await db.getSyncValue(SyncKeys.periodTitle);
    state = SyncUiState(
      running: false,
      lastError: (error ?? '').isEmpty ? null : error,
      lastSuccessMs: int.tryParse(last ?? ''),
      periodTitle: title,
    );
  }
}

// ----- Данные расписания -----

/// Поток занятий на день: параметры (группа, ключ дня yyyy-MM-dd).
final dayLessonsProvider = StreamProvider.autoDispose
    .family<List<Lesson>, (String, String)>((ref, args) {
  return ref
      .watch(scheduleRepoProvider)
      .watchLessonsForDay(args.$1, args.$2);
});

/// Поток занятий за неделю: параметры (группа, ключ понедельника).
final weekLessonsProvider = StreamProvider.autoDispose
    .family<List<Lesson>, (String, String)>((ref, args) {
  final from = collegeMidnightMsOfDayKey(args.$2);
  final to = collegeMidnightMsOfDayKey(dayKeyPlus(args.$2, 7));
  return ref
      .watch(scheduleRepoProvider)
      .watchLessonsBetween(args.$1, from, to);
});

/// Информация о текущем опубликованном периоде расписания.
final periodInfoProvider = FutureProvider<PeriodInfo?>((ref) async {
  ref.watch(syncStatusProvider);
  final db = ref.watch(dbProvider);
  final title = await db.getSyncValue(SyncKeys.periodTitle);
  if (title == null || title.isEmpty) return null;
  return PeriodInfo(
    title: title,
    start: ScheduleParser.parsePeriodStartFromText(title),
    end: ScheduleParser.parsePeriodEndFromText(title),
  );
});

/// История изменений расписания.
final recentChangesProvider =
    FutureProvider<List<ChangeRecord>>((ref) async {
  ref.watch(syncStatusProvider);
  return ref.watch(scheduleRepoProvider).recentChanges(limit: 40);
});

/// Информация о последней синхронизации (из БД).
final lastSyncInfoProvider =
    FutureProvider<({int? ms, bool ok, String? error})>((ref) async {
  ref.watch(syncStatusProvider);
  final db = ref.watch(dbProvider);
  final msStr = await db.getSyncValue(SyncKeys.lastSyncMs);
  final ok = await db.getSyncValue(SyncKeys.lastSyncOk);
  final err = await db.getSyncValue(SyncKeys.lastError);
  return (
    ms: int.tryParse(msStr ?? ''),
    ok: ok == '1',
    error: (err == null || err.isEmpty) ? null : err,
  );
});

// ----- Связь (любой Wi-Fi, мобильные данные, VPN, Ethernet) -----

bool _hasActiveConnection(List<ConnectivityResult> results) {
  if (results.isEmpty) return false;
  return results.any((r) => r != ConnectivityResult.none);
}

String _connectionSignature(List<ConnectivityResult> results) {
  final active = results
      .where((r) => r != ConnectivityResult.none)
      .map((r) => r.name)
      .toList()
    ..sort();
  return active.join(',');
}

/// true — есть активное подключение (любой Wi-Fi, мобильные данные, VPN и др.).
final connectivityProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  try {
    yield _hasActiveConnection(await connectivity.checkConnectivity());
  } catch (_) {
    yield true;
  }
  await for (final results in connectivity.onConnectivityChanged) {
    yield _hasActiveConnection(results);
  }
});

/// Сигнатура активного типа подключения (для автосинхронизации при смене сети).
final networkSignatureProvider = StreamProvider<String>((ref) async* {
  final connectivity = Connectivity();
  try {
    yield _connectionSignature(await connectivity.checkConnectivity());
  } catch (_) {
    yield 'unknown';
  }
  await for (final results in connectivity.onConnectivityChanged) {
    yield _connectionSignature(results);
  }
});

/// Тикер времени (для обратного отсчёта до пары).
final nowTickerProvider = StreamProvider<int>((ref) {
  return Stream<int>.periodic(
      const Duration(seconds: 1), (_) => nowInCollegeTzMs());
});

// ---------------------------------------------------------------------------
// Координатор
// ---------------------------------------------------------------------------

class AppCoordinator {
  AppCoordinator({
    required this.db,
    required this.repo,
    required this.sync,
    required this.settingsService,
    required this.notifications,
  });

  final AppDb db;
  final ScheduleRepository repo;
  final SyncService sync;
  final SettingsService settingsService;
  final NotificationService notifications;

  Future<SyncOutcome> runSync({
    bool force = false,
    bool fromBackground = false,
  }) async {
    final outcome = await sync.sync(force: force);
    if (outcome.ok) {
      // Сбои обновления виджетов/уведомлений не должны портить успешную
      // синхронизацию данных.
      try {
        await _afterSync(outcome, fromBackground: fromBackground);
      } catch (_) {
        // Виджеты обновятся при следующем цикле (нативный воркер/перезапуск).
      }
    }
    return outcome;
  }

  Future<void> _afterSync(SyncOutcome outcome,
      {required bool fromBackground}) async {
    final profile = await db.profile();
    final group = profile?.groupCode;
    final now = nowInCollegeTzMs();

    if (group != null && group.isNotEmpty) {
      final todayKey = dayKeyOf(now);
      final today = await repo.lessonsForDay(group, todayKey);
      final upcoming =
          await repo.lessonsBetween(group, now, now + 14 * 86400000);

      final snapshot = buildWidgetSnapshot(
        group: group,
        fullName: null,
        lastSyncMs: now,
        today: today,
        upcoming: upcoming,
      );
      await WidgetBridge.updateAll(snapshot);

      final settings = await settingsService.load();
      if (settings.notificationsEnabled) {
        await notifications.refreshReminders(
          upcoming: upcoming,
          remindMinutesBefore: settings.remindMinutesBefore,
          nowMs: now,
        );
      } else {
        await notifications.cancelAll();
      }

      // Уведомления об изменениях — только из основного изолята.
      if (!fromBackground) {
        for (final c in _filterChanges(outcome.changes, settings)) {
          await notifications.showChange(
            title: c.kind.title,
            body: c.oldText.isEmpty ? c.newText : '${c.oldText}\n→ ${c.newText}',
          );
        }
      }
    }
  }

  List<ChangeRecord> _filterChanges(
      List<ChangeRecord> changes, AppSettingsData s) {
    bool allow(ChangeRecord c) {
      switch (c.kind) {
        case ChangeKind.roomChanged:
          return s.notifyRoomChange;
        case ChangeKind.timeChanged:
          return s.notifyTimeChange;
        case ChangeKind.subjectChanged:
          return s.notifySubjectChange;
        case ChangeKind.teachersChanged:
          return s.notifyTeachersChange;
        case ChangeKind.added:
          return s.notifyAdded;
        case ChangeKind.removed:
          return s.notifyRemoved;
      }
    }

    return changes.where(allow).toList();
  }
}
