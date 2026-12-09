/// Регистрация периодической фоновой синхронизации (Android WorkManager и iOS BGTaskScheduler).
library;

import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../core/constants.dart';
import '../storage/settings.dart';

Future<void> registerOrUpdatePeriodicSync(AppSettingsData settings) async {
  final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final taskId =
      isIos ? AppConstants.iosSyncTaskName : AppConstants.syncTaskName;
  final minutes = settings.syncInterval.minutes;
  if (minutes == null) {
    await Workmanager().cancelByUniqueName(taskId);
    return;
  }
  await Workmanager().registerPeriodicTask(
    taskId,
    taskId,
    frequency: Duration(minutes: minutes),
    constraints: Constraints(networkType: NetworkType.connected),
    initialDelay: Duration(minutes: minutes),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
  );
}
