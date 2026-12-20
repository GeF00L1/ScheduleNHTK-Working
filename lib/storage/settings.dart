/// Настройки приложения: тема, синхронизация, уведомления.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Режим синхронизации.
enum SyncInterval {
  startupOnly, // только при запуске + вручную
  minutes15,
  minutes30,
  hours1,
  hours2;

  int? get minutes {
    switch (this) {
      case SyncInterval.startupOnly:
        return null;
      case SyncInterval.minutes15:
        return 15;
      case SyncInterval.minutes30:
        return 30;
      case SyncInterval.hours1:
        return 60;
      case SyncInterval.hours2:
        return 120;
    }
  }

  String get title {
    switch (this) {
      case SyncInterval.startupOnly:
        return 'При запуске и вручную';
      case SyncInterval.minutes15:
        return 'Каждые 15 минут';
      case SyncInterval.minutes30:
        return 'Каждые 30 минут';
      case SyncInterval.hours1:
        return 'Каждый час';
      case SyncInterval.hours2:
        return 'Каждые 2 часа';
    }
  }
}

/// Вариант оформления.
enum ThemeOption { system, light, dark }

extension ThemeOptionX on ThemeOption {
  String get title {
    switch (this) {
      case ThemeOption.system:
        return 'Как в системе';
      case ThemeOption.light:
        return 'Светлая тема';
      case ThemeOption.dark:
        return 'Тёмная тема';
    }
  }

  ThemeMode get mode {
    switch (this) {
      case ThemeOption.system:
        return ThemeMode.system;
      case ThemeOption.light:
        return ThemeMode.light;
      case ThemeOption.dark:
        return ThemeMode.dark;
    }
  }
}

/// Данные настроек.
class AppSettingsData {
  const AppSettingsData({
    this.themeOption = ThemeOption.dark,
    this.syncInterval = SyncInterval.minutes30,
    this.notificationsEnabled = true,
    this.remindMinutesBefore = 10,
    this.notifyRoomChange = true,
    this.notifyTimeChange = true,
    this.notifySubjectChange = false,
    this.notifyTeachersChange = true,
    this.notifyAdded = true,
    this.notifyRemoved = true,
  });

  final ThemeOption themeOption;
  final SyncInterval syncInterval;

  final bool notificationsEnabled;
  final int remindMinutesBefore;

  final bool notifyRoomChange;
  final bool notifyTimeChange;
  final bool notifySubjectChange;
  final bool notifyTeachersChange;
  final bool notifyAdded;
  final bool notifyRemoved;

  AppSettingsData copyWith({
    ThemeOption? themeOption,
    SyncInterval? syncInterval,
    bool? notificationsEnabled,
    int? remindMinutesBefore,
    bool? notifyRoomChange,
    bool? notifyTimeChange,
    bool? notifySubjectChange,
    bool? notifyTeachersChange,
    bool? notifyAdded,
    bool? notifyRemoved,
  }) {
    return AppSettingsData(
      themeOption: themeOption ?? this.themeOption,
      syncInterval: syncInterval ?? this.syncInterval,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      remindMinutesBefore: remindMinutesBefore ?? this.remindMinutesBefore,
      notifyRoomChange: notifyRoomChange ?? this.notifyRoomChange,
      notifyTimeChange: notifyTimeChange ?? this.notifyTimeChange,
      notifySubjectChange: notifySubjectChange ?? this.notifySubjectChange,
      notifyTeachersChange: notifyTeachersChange ?? this.notifyTeachersChange,
      notifyAdded: notifyAdded ?? this.notifyAdded,
      notifyRemoved: notifyRemoved ?? this.notifyRemoved,
    );
  }
}

/// Работа с SharedPreferences.
class SettingsService {
  static const _kTheme = 'linearThemeOption';
  static const _kSyncInterval = 'syncInterval';
  static const _kNotifEnabled = 'notificationsEnabled';
  static const _kRemindBefore = 'remindMinutesBefore';
  static const _kNotifyRoom = 'notifyRoomChange';
  static const _kNotifyTime = 'notifyTimeChange';
  static const _kNotifySubject = 'notifySubjectChange';
  static const _kNotifyTeachers = 'notifyTeachersChange';
  static const _kNotifyAdded = 'notifyAdded';
  static const _kNotifyRemoved = 'notifyRemoved';

  Future<AppSettingsData> load() async {
    final sp = await SharedPreferences.getInstance();
    final rawTheme = sp.getInt(_kTheme);
    final themeOpt = rawTheme != null &&
            rawTheme >= 0 &&
            rawTheme < ThemeOption.values.length
        ? ThemeOption.values[rawTheme]
        : ThemeOption.dark;
    return AppSettingsData(
      themeOption: themeOpt,
      syncInterval:
          SyncInterval.values[sp.getInt(_kSyncInterval) ?? SyncInterval.minutes30.index],
      notificationsEnabled: sp.getBool(_kNotifEnabled) ?? true,
      remindMinutesBefore: sp.getInt(_kRemindBefore) ?? 10,
      notifyRoomChange: sp.getBool(_kNotifyRoom) ?? true,
      notifyTimeChange: sp.getBool(_kNotifyTime) ?? true,
      notifySubjectChange: sp.getBool(_kNotifySubject) ?? false,
      notifyTeachersChange: sp.getBool(_kNotifyTeachers) ?? true,
      notifyAdded: sp.getBool(_kNotifyAdded) ?? true,
      notifyRemoved: sp.getBool(_kNotifyRemoved) ?? true,
    );
  }

  Future<void> saveTheme(ThemeOption v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_kTheme, v.index);
  }

  Future<void> saveSyncInterval(SyncInterval v) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_kSyncInterval, v.index);
  }

  Future<void> saveNotifications({
    required bool enabled,
    required int remindMinutes,
    required bool room,
    required bool time,
    required bool subject,
    required bool teachers,
    required bool added,
    required bool removed,
  }) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kNotifEnabled, enabled);
    await sp.setInt(_kRemindBefore, remindMinutes);
    await sp.setBool(_kNotifyRoom, room);
    await sp.setBool(_kNotifyTime, time);
    await sp.setBool(_kNotifySubject, subject);
    await sp.setBool(_kNotifyTeachers, teachers);
    await sp.setBool(_kNotifyAdded, added);
    await sp.setBool(_kNotifyRemoved, removed);
  }
}
