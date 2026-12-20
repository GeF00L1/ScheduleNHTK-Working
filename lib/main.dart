import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'background.dart';
import 'core/tz.dart';
import 'notifications/notification_service.dart';
import 'storage/settings.dart';
import 'sync/periodic.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ensureTimezones();

  try {
    await Workmanager().initialize(callbackDispatcher);
    await registerOrUpdatePeriodicSync(await SettingsService().load());
  } catch (_) {
    // Фоновая синхронизация недоступна — не критично.
  }

  try {
    await NotificationService.instance.init();
  } catch (_) {
    // Уведомления недоступны — не критично.
  }

  runApp(const ProviderScope(child: NhtkScheduleApp()));
}
