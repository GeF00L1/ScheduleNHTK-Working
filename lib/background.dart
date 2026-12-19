/// Фоновая задача WorkManager: периодическая синхронизация расписания.
library;

import 'package:workmanager/workmanager.dart';

import 'core/tz.dart';
import 'notifications/notification_service.dart';
import 'providers.dart';
import 'notifications/announcement_service.dart';
import 'storage/schedule_repository.dart';
import 'storage/settings.dart';
import 'storage/sync_service.dart';
import 'core/network/schedule_client.dart';
import 'storage/db.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    AppDb? db;
    ScheduleClient? client;
    try {
      ensureTimezones();
      db = AppDb();
      final repo = ScheduleRepository(db);
      client = ScheduleClient();
      final sync = SyncService(db: db, repo: repo, client: client);
      final coordinator = AppCoordinator(
        db: db,
        repo: repo,
        sync: sync,
        settingsService: SettingsService(),
        notifications: NotificationService.instance,
      );
      try {
        await NotificationService.instance.init(requestPermissions: false);
        final announcements = AnnouncementService(db);
        await announcements.notifyNew(await announcements.refresh());
      } catch (_) {
        // Отказ в уведомлениях не должен прерывать загрузку расписания.
      }
      await coordinator.runSync(fromBackground: true);
      return true;
    } catch (_) {
      return false;
    } finally {
      try {
        await db?.close();
        client?.close();
      } catch (_) {}
    }
  });
}
