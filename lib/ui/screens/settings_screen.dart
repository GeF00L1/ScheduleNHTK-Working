/// Экран настроек.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/tz.dart';
import '../../notifications/notification_service.dart';
import '../../providers.dart';
import '../../storage/settings.dart';
import '../../sync/periodic.dart';
import 'changes_screen.dart';
import 'group_pick_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final auth = ref.watch(authProvider).value;
    final settings = ref.watch(settingsProvider).value ?? const AppSettingsData();
    final lastSync = ref.watch(lastSyncInfoProvider).value;
    final syncStatus = ref.watch(syncStatusProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _SectionTitle('Аккаунт'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(auth?.fullName ?? '—'),
                  subtitle: Text(auth?.login ?? 'Личный кабинет Moodle'),
                ),
                ListTile(
                  leading: const Icon(Icons.groups_rounded),
                  title: const Text('Учебная группа'),
                  subtitle: Text(auth?.groupCode ?? '—'),
                  trailing: TextButton(
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const GroupPickScreen(fromSettings: true)));
                    },
                    child: const Text('Сменить'),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.sync_lock_rounded),
                  title: const Text('Повторная авторизация'),
                  subtitle: Text(
                    auth?.authMethod == 'session'
                        ? 'Вход через веб-сессию'
                        : 'Вход через мобильный токен',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _revalidate(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Выйти из аккаунта'),
                  onTap: () => _confirmLogout(context, ref),
                ),
              ],
            ),
          ),

          _SectionTitle('Синхронизация'),
          Card(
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
                      : () =>
                          ref.read(syncStatusProvider.notifier).runSync(force: true),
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

          _SectionTitle('Уведомления'),
          Card(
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

          _SectionTitle('Оформление'),
          Card(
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

          _SectionTitle('Данные'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('История изменений расписания'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ChangesScreen()),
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
                  subtitle: const Text('расписание.нхтк.рф'),
                  onTap: () => _openUrl(context, 'https://расписание.нхтк.рф/'),
                ),
                ListTile(
                  leading: const Icon(Icons.link_rounded),
                  title: const Text('Платформа Moodle колледжа'),
                  subtitle: const Text('do.nhtk-edu.ru'),
                  onTap: () => _openUrl(context, 'https://do.nhtk-edu.ru/'),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('О приложении'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Расписание НХТК',
                    applicationVersion: '1.0.0',
                    applicationIcon:
                        const Icon(Icons.school_rounded, size: 40),
                    children: const [
                      Text(
                        'Персональное расписание занятий НХТК им. Д. И. Менделеева '
                        'с системными виджетами и напоминаниями.\n\n'
                        'Данные берутся с официального сайта расписания колледжа.',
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

  Future<void> _revalidate(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Проверяем авторизацию...')),
    );
    final ok = await ref.read(authProvider.notifier).revalidate();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Авторизация действительна.'
            : 'Не удалось подтвердить вход. Попробуйте выйти и войти заново.'),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        content: const Text(
          'Сохранённое расписание и настройки останутся на устройстве, '
          'но данные авторизации будут удалены.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  Future<void> _pickInterval(
      BuildContext context, WidgetRef ref, AppSettingsData settings) async {
    final selected = await showModalBottomSheet<SyncInterval>(
      context: context,
      showDragHandle: true,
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
      final copy =
          await db.exportCopy('nhtk_schedule_export.sqlite');
      await Share.shareXFiles(
        [XFile(copy.path)],
        text: 'База данных приложения «Расписание НХТК»',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Не удалось подготовить копию базы данных.')),
        );
      }
    }
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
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
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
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
