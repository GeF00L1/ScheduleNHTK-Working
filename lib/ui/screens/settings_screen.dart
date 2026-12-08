/// Экран настроек.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/network/idna.dart';
import '../../core/tz.dart';
import '../../notifications/notification_service.dart';
import '../../providers.dart';
import '../../storage/settings.dart';
import '../../sync/periodic.dart';
import '../responsive.dart';
import '../widgets/app_update_card.dart';
import 'changes_screen.dart';
import 'group_pick_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(selectedGroupProvider).value;
    final settings =
        ref.watch(settingsProvider).value ?? const AppSettingsData();
    final lastSync = ref.watch(lastSyncInfoProvider).value;
    final syncStatus = ref.watch(syncStatusProvider);
    final marginH = ScreenLayout.of(context).horizontalMargin;

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          ResponsiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionTitle('Учебная группа', marginH: marginH),
                Card(
                  margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
                  child: ListTile(
                    leading: const Icon(Icons.groups_rounded),
                    title: const Text('Текущая группа'),
                    subtitle: Text(group ?? 'Не выбрана'),
                    trailing: TextButton(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<String>(
                            builder: (_) =>
                                const GroupPickScreen(fromSettings: true),
                          ),
                        );
                      },
                      child: const Text('Сменить'),
                    ),
                  ),
                ),

                _SectionTitle('Синхронизация', marginH: marginH),
                Card(
                  margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
                  child: Column(
              children: [
                ListTile(
                  leading: syncStatus.running
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2))
                      : const Icon(Icons.refresh_rounded),
                  title: const Text('Обновить расписание сейчас'),
                  onTap: syncStatus.running
                      ? null
                      : () => ref
                          .read(syncStatusProvider.notifier)
                          .runSync(force: true),
                ),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Интервал фонового обновления'),
                  subtitle: Text(settings.syncInterval.title),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickInterval(context, ref, settings),
                ),
                ListTile(
                  leading: Icon(
                    (lastSync?.ok ?? false)
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                  ),
                  title: const Text('Последняя синхронизация'),
                  subtitle: lastSync == null || lastSync.ms == null
                      ? const Text('Ещё не выполнялась')
                      : Text(
                          '${formatDateTimeCollege(lastSync.ms!)}'
                          '${lastSync.error != null ? '\nОшибка: ${lastSync.error}' : ''}',
                        ),
                ),
              ],
            ),
          ),

          _SectionTitle('Обновление', marginH: marginH),
          AppUpdateCard(marginH: marginH),

          _SectionTitle('Уведомления', marginH: marginH),
          Card(
            margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('Уведомления'),
                  subtitle: const Text('Напоминания и изменения расписания'),
                  value: settings.notificationsEnabled,
                  onChanged: (v) async {
                    final next = settings.copyWith(notificationsEnabled: v);
                    await ref
                        .read(settingsProvider.notifier)
                        .saveNotificationSettings(next);
                    if (!v) {
                      await NotificationService.instance.cancelAll();
                    }
                  },
                ),
                if (settings.notificationsEnabled) ...[
                  ListTile(
                    leading: const Icon(Icons.alarm_rounded),
                    title: const Text('Напоминать о начале пары'),
                    subtitle: const Text('За сколько минут'),
                    trailing: DropdownButton<int>(
                      value: settings.remindMinutesBefore,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 5, child: Text('5 минут')),
                        DropdownMenuItem(value: 10, child: Text('10 минут')),
                        DropdownMenuItem(value: 15, child: Text('15 минут')),
                        DropdownMenuItem(value: 20, child: Text('20 минут')),
                        DropdownMenuItem(value: 30, child: Text('30 минут')),
                      ],
                      onChanged: (v) async {
                        if (v == null) return;
                        await ref
                            .read(settingsProvider.notifier)
                            .saveNotificationSettings(
                                settings.copyWith(remindMinutesBefore: v));
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  _notifSwitch(
                    context,
                    'Изменение аудитории',
                    settings.notifyRoomChange,
                    (v) => settings.copyWith(notifyRoomChange: v),
                    ref,
                  ),
                  _notifSwitch(
                    context,
                    'Изменение времени',
                    settings.notifyTimeChange,
                    (v) => settings.copyWith(notifyTimeChange: v),
                    ref,
                  ),
                  _notifSwitch(
                    context,
                    'Изменение предмета',
                    settings.notifySubjectChange,
                    (v) => settings.copyWith(notifySubjectChange: v),
                    ref,
                  ),
                  _notifSwitch(
                    context,
                    'Изменение преподавателя',
                    settings.notifyTeachersChange,
                    (v) => settings.copyWith(notifyTeachersChange: v),
                    ref,
                  ),
                  _notifSwitch(
                    context,
                    'Добавленное занятие',
                    settings.notifyAdded,
                    (v) => settings.copyWith(notifyAdded: v),
                    ref,
                  ),
                  _notifSwitch(
                    context,
                    'Отмена занятия',
                    settings.notifyRemoved,
                    (v) => settings.copyWith(notifyRemoved: v),
                    ref,
                  ),
                ],
              ],
            ),
          ),

          _SectionTitle('Оформление', marginH: marginH),
          Card(
            margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
            child: Column(
              children: [
                for (final option in ThemeOption.values)
                  RadioListTile<ThemeOption>(
                    value: option,
                    groupValue: settings.themeOption,
                    title: Text(option.title),
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(settingsProvider.notifier).setThemeOption(v);
                      }
                    },
                  ),
              ],
            ),
          ),

          _SectionTitle('Данные', marginH: marginH),
          Card(
            margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('История изменений расписания'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ChangesScreen(),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.save_alt_rounded),
                  title: const Text('Экспорт базы данных (для отладки)'),
                  onTap: () => _exportDb(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.link_rounded),
                  title: const Text('Сайт расписания колледжа'),
                  subtitle: const Text(AppConstants.scheduleDisplayHost),
                  onTap: () =>
                      _openUrl(context, '${AppConstants.scheduleBaseUrl}/'),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('О приложении'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Расписание НХТК',
                    applicationVersion: AppConstants.appVersionName,
                    applicationIcon:
                        const Icon(Icons.school_rounded, size: 40),
                    children: const [
                      Text(
                        'Расписание занятий НХТК им. Д. И. Менделеева '
                        'с адаптивными системными виджетами и напоминаниями.\n\n'
                        'Данные загружаются напрямую с официального сайта '
                        'расписания колледжа при любом подключении к интернету '
                        '(любой Wi-Fi или мобильные данные).',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _notifSwitch(
    BuildContext context,
    String title,
    bool value,
    AppSettingsData Function(bool) copy,
    WidgetRef ref,
  ) {
    return SwitchListTile(
      dense: true,
      title: Text(title),
      value: value,
      onChanged: (v) async {
        await ref
            .read(settingsProvider.notifier)
            .saveNotificationSettings(copy(v));
      },
    );
  }

  Future<void> _pickInterval(
      BuildContext context, WidgetRef ref, AppSettingsData settings) async {
    final selected = await showModalBottomSheet<SyncInterval>(
      context: context,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Интервал фоновой синхронизации',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            for (final v in SyncInterval.values)
              RadioListTile<SyncInterval>(
                value: v,
                groupValue: settings.syncInterval,
                title: Text(v.title),
                subtitle: v == SyncInterval.startupOnly
                    ? const Text('Фоновое обновление отключено')
                    : null,
                onChanged: (val) => Navigator.pop(context, val),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (selected != null) {
      await ref.read(settingsProvider.notifier).setSyncInterval(selected);
      await registerOrUpdatePeriodicSync(
          ref.read(settingsProvider).value ?? settings);
    }
  }

  Future<void> _exportDb(BuildContext context, WidgetRef ref) async {
    try {
      final db = ref.read(dbProvider);
      final copy = await db.exportCopy('nhtk_schedule_export.sqlite');
      await Share.shareXFiles(
        [XFile(copy.path)],
        text: 'База данных приложения «Расписание НХТК»',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Не удалось подготовить копию базы данных.')),
        );
      }
    }
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(normalizeUrlString(url));
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть ссылку.')),
        );
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.marginH});
  final String title;
  final double marginH;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(marginH + 4, 18, marginH + 4, 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
