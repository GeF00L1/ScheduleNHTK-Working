/// Мост между Flutter и системными виджетами.
///
/// Android: снапшот пишется в файл `filesDir/widget_snapshot.json`;
/// нативные виджеты (RemoteViews) читают его. Обновление каналом — мгновенно,
/// фоновый воркер Kotlin (15 мин) подхватывает файл в остальное время.
///
/// iOS: нативная часть (AppDelegate) пишет JSON в контейнер App Group и
/// запрашивает reload таймлайнов WidgetKit.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';

class WidgetBridge {
  WidgetBridge._();

  static const MethodChannel _channel = MethodChannel(AppConstants.widgetChannel);

  /// Файл снапшота (тот же путь, что нативная часть читает на Android:
  /// context.filesDir). path_provider getApplicationSupportDirectory
  /// на Android указывает ровно на filesDir.
  static Future<File> snapshotFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/${AppConstants.widgetSnapshotFile}');
  }

  /// Записать снапшот в файл (работает в любом изоляте, включая фоновый).
  static Future<void> writeSnapshotFile(Map<String, Object?> snapshot) async {
    final file = await snapshotFile();
    await file.writeAsString(jsonEncode(snapshot), flush: true);
  }

  /// Отправить снапшот и обновить виджеты немедленно (только основной изолят).
  static Future<void> pushSnapshot(Map<String, Object?> snapshot) async {
    try {
      await _channel.invokeMethod<void>(
        'updateSnapshot',
        {'json': jsonEncode(snapshot)},
      );
    } on MissingPluginException {
      // Фоновый изолят: нативный воркер подхватит файл позже.
    } on PlatformException {
      // Не критично: виджеты обновятся по воркеру.
    }
  }

  /// Полный цикл: файл + мгновенное обновление.
  static Future<void> updateAll(Map<String, Object?> snapshot) async {
    await writeSnapshotFile(snapshot);
    await pushSnapshot(snapshot);
  }
}
