/// Регистрация периодической фоновой синхронизации (WorkManager).
library;

import 'package:workmanager/workmanager.dart';

import '../core/constants.dart';
import '../storage/settings.dart';

Future<void> registerOrUpdatePeriodicSync(AppSettingsData settings) async {
  final minutes = settings.syncInterval.minutes;
  if (minutes == null) {
    await Workmanager().cancelByUniqueName(AppConstants.syncTaskName);
    return;
  }
  await Workmanager().registerPeriodicTask(
    AppConstants.syncTaskName,
    AppConstants.syncTaskName,
    frequency: Duration(minutes: minutes),
    constraints: Constraints(networkType: NetworkType.connected),
    initialDelay: Duration(minutes: minutes),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
  );
}
