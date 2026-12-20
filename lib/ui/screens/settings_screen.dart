/// Экран настроек в стиле Linear: компактные сгруппированные таблицы, выпадающие меню, тумблеры и диалоги.
library;

import 'package:material_ui/material_ui.dart';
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
import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets/app_update_card.dart';
import '../widgets/linear_ui.dart';
import 'changes_screen.dart';
import 'group_pick_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = LinearPalette.of(context);
    final group = ref.watch(selectedGroupProvider).value;
    final settings =
        ref.watch(settingsProvider).value ?? const AppSettingsData();
    final lastSync = ref.watch(lastSyncInfoProvider).value;
    final syncStatus = ref.watch(syncStatusProvider);
    final layout = ScreenLayout.of(context);
    final marginH = layout.horizontalMargin;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        title: Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ScreenLayout.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: marginH),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text('Настройки'),
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 28),
        children: [
          ResponsiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionTitle('Учебная группа', marginH: marginH),
                LinearSurface(
                  margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: _SettingsRow(
                    icon: LucideIcons.users,
                    title: 'Текущая группа',
                    subtitle: group ?? 'Не выбрана',
                    trailing: OutlinedButton(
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
                LinearSurface(
                  margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: LucideIcons.refreshCw,
                        leadingOverride: syncStatus.running
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child:
                                    CircularProgressIndicator(strokeWidth: 1.8),
                              )
                            : null,
                        title: 'Обновить расписание и объявления',
                        onTap: syncStatus.running
                            ? null
                            : () => ref
                                .read(syncStatusProvider.notifier)
                                .runSync(force: true),
                        trailing: Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: p.textTertiary,
                        ),
                      ),
                      Divider(height: 1, color: p.divider),
                      _SettingsRow(
                        icon: LucideIcons.clock,
                        title: 'Фоновое обновление',
                        subtitle: 'Периодичность проверки расписания',
                        trailing: LinearDropdown<SyncInterval>(
                          value: settings.syncInterval,
                          options: [
                            for (final v in SyncInterval.values)
                              LinearMenuOption<SyncInterval>(
                                value: v,
                                label: v.title,
                                subtitle: v == SyncInterval.startupOnly
                                    ? 'Фоновое обновление отключено'
                                    : null,
                              ),
                          ],
                          onChanged: (selected) async {
                            await ref
                                .read(settingsProvider.notifier)
                                .setSyncInterval(selected);
                            await registerOrUpdatePeriodicSync(
                              ref.read(settingsProvider).value ?? settings,
                            );
                          },
                        ),
                      ),
                      Divider(height: 1, color: p.divider),
                      _SettingsRow(
                        icon: (lastSync?.ok ?? false)
                            ? LucideIcons.cloudCheck
                            : LucideIcons.cloudOff,
                        iconColor:
                            (lastSync?.ok ?? false) ? p.statusLive : null,
                        title: 'Последняя синхронизация',
                        subtitle: lastSync == null || lastSync.ms == null
                            ? 'Ещё не выполнялась'
                            : '${formatDateTimeCollege(lastSync.ms!)}'
                                '${lastSync.error != null ? '\nОшибка: ${lastSync.error}' : ''}',
                      ),
                    ],
                  ),
                ),

                _SectionTitle('Обновление', marginH: marginH),
                AppUpdateCard(marginH: marginH),

                _SectionTitle('Уведомления', marginH: marginH),
                LinearSurface(
                  margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: settings.notificationsEnabled
                            ? LucideIcons.bell
                            : LucideIcons.bellOff,
                        title: 'Уведомления',
                        subtitle: 'Объявления, напоминания о парах и изменениях расписания',
                        trailing: LinearSwitch(
                          value: settings.notificationsEnabled,
                          onChanged: (v) async {
                            final next =
                                settings.copyWith(notificationsEnabled: v);
                            await ref
                                .read(settingsProvider.notifier)
                                .saveNotificationSettings(next);
                            if (!v) {
                              await NotificationService.instance.cancelAll();
                            }
                          },
                        ),
                      ),
                      if (settings.notificationsEnabled) ...[
                        Divider(height: 1, color: p.divider),
                        _SettingsRow(
                          icon: LucideIcons.alarmClock,
                          title: 'Напоминать до начала пары',
                          trailing: LinearDropdown<int>(
                            value: settings.remindMinutesBefore,
                            options: const [
                              LinearMenuOption(value: 5, label: 'За 5 мин'),
                              LinearMenuOption(value: 10, label: 'За 10 мин'),
                              LinearMenuOption(value: 15, label: 'За 15 мин'),
                              LinearMenuOption(value: 20, label: 'За 20 мин'),
                              LinearMenuOption(value: 30, label: 'За 30 мин'),
                            ],
                            onChanged: (v) async {
                              await ref
                                  .read(settingsProvider.notifier)
                                  .saveNotificationSettings(
                                    settings.copyWith(remindMinutesBefore: v),
                                  );
                            },
                          ),
                        ),
                        Divider(height: 1, color: p.divider),
                        _notifToggleRow(
                          context,
                          'Изменение аудитории',
                          settings.notifyRoomChange,
                          (v) => settings.copyWith(notifyRoomChange: v),
                          ref,
                        ),
                        Divider(height: 1, color: p.divider),
                        _notifToggleRow(
                          context,
                          'Изменение времени',
                          settings.notifyTimeChange,
                          (v) => settings.copyWith(notifyTimeChange: v),
                          ref,
                        ),
                        Divider(height: 1, color: p.divider),
                        _notifToggleRow(
                          context,
                          'Изменение предмета',
                          settings.notifySubjectChange,
                          (v) => settings.copyWith(notifySubjectChange: v),
                          ref,
                        ),
                        Divider(height: 1, color: p.divider),
                        _notifToggleRow(
                          context,
                          'Изменение преподавателя',
                          settings.notifyTeachersChange,
                          (v) => settings.copyWith(notifyTeachersChange: v),
                          ref,
                        ),
                        Divider(height: 1, color: p.divider),
                        _notifToggleRow(
                          context,
                          'Добавленное занятие',
                          settings.notifyAdded,
                          (v) => settings.copyWith(notifyAdded: v),
                          ref,
                        ),
                        Divider(height: 1, color: p.divider),
                        _notifToggleRow(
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
                LinearSurface(
                  margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: _SettingsRow(
                    icon: settings.themeOption == ThemeOption.light
                        ? LucideIcons.sun
                        : (settings.themeOption == ThemeOption.dark
                            ? LucideIcons.moon
                            : LucideIcons.monitor),
                    title: 'Тема интерфейса',
                    subtitle: 'Палитра поверхностей и контраста',
                    trailing: LinearDropdown<ThemeOption>(
                      value: settings.themeOption,
                      options: const [
                        LinearMenuOption(
                          value: ThemeOption.dark,
                          label: 'Тёмная',
                          icon: LucideIcons.moon,
                        ),
                        LinearMenuOption(
                          value: ThemeOption.light,
                          label: 'Светлая',
                          icon: LucideIcons.sun,
                        ),
                        LinearMenuOption(
                          value: ThemeOption.system,
                          label: 'Системная',
                          icon: LucideIcons.monitor,
                        ),
                      ],
                      onChanged: (v) {
                        ref.read(settingsProvider.notifier).setThemeOption(v);
                      },
                    ),
                  ),
                ),

                _SectionTitle('Данные и справка', marginH: marginH),
                LinearSurface(
                  margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: LucideIcons.history,
                        title: 'История изменений расписания',
                        trailing: Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: p.textTertiary,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ChangesScreen(),
                          ),
                        ),
                      ),
                      Divider(height: 1, color: p.divider),
                      _SettingsRow(
                        icon: LucideIcons.database,
                        title: 'Экспорт базы данных',
                        subtitle: 'Сохранить копию локального кеша SQLite',
                        trailing: Icon(
                          LucideIcons.share2,
                          size: 14,
                          color: p.textTertiary,
                        ),
                        onTap: () => _exportDb(context, ref),
                      ),
                      Divider(height: 1, color: p.divider),
                      _SettingsRow(
                        icon: LucideIcons.globe,
                        title: 'Официальный сайт расписания',
                        subtitle: AppConstants.scheduleDisplayHost,
                        trailing: Icon(
                          LucideIcons.externalLink,
                          size: 14,
                          color: p.textTertiary,
                        ),
                        onTap: () => _openUrl(
                          context,
                          '${AppConstants.scheduleBaseUrl}/',
                        ),
                      ),
                      Divider(height: 1, color: p.divider),
                      _SettingsRow(
                        icon: LucideIcons.link,
                        title: 'Telegram-канал',
                        subtitle: '@schedulenhtk',
                        trailing: Icon(
                          LucideIcons.externalLink,
                          size: 14,
                          color: p.textTertiary,
                        ),
                        onTap: () => _openUrl(context, 'https://t.me/schedulenhtk'),
                      ),
                      Divider(height: 1, color: p.divider),
                      _SettingsRow(
                        icon: LucideIcons.info,
                        title: 'О приложении',
                        subtitle: 'Версия ${AppConstants.appVersionName}',
                        trailing: Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: p.textTertiary,
                        ),
                        onTap: () => _showAboutLinear(context),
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

  Widget _notifToggleRow(
    BuildContext context,
    String title,
    bool value,
    AppSettingsData Function(bool) copy,
    WidgetRef ref,
  ) {
    return _SettingsRow(
      title: title,
      compact: true,
      trailing: LinearSwitch(
        value: value,
        onChanged: (v) async {
          await ref
              .read(settingsProvider.notifier)
              .saveNotificationSettings(copy(v));
        },
      ),
      onTap: () async {
        await ref
            .read(settingsProvider.notifier)
            .saveNotificationSettings(copy(!value));
      },
    );
  }

  Future<void> _showAboutLinear(BuildContext context) {
    final p = LinearPalette.of(context);
    final theme = Theme.of(context);

    return showLinearDialog<void>(
      context: context,
      title: 'Расписание НХТК',
      subtitle: 'Версия ${AppConstants.appVersion}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Клиент расписания занятий НХТК им. Д. И. Менделеева с системными '
            'виджетами, таймерами пар и перемен и локальным офлайн-кешем.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.elevatedSurface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: p.borderSubtle, width: 1),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.globe, size: 14, color: p.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Источник данных: ${AppConstants.scheduleDisplayHost} '
                    '(работает через любой Wi-Fi и мобильную сеть).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Закрыть'),
        ),
      ],
    );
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
            content: Text('Не удалось подготовить копию базы данных.'),
          ),
        );
      }
    }
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(normalizeUrlString(url));
    if (uri == null) return;
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      if (await launchUrl(uri, mode: LaunchMode.inAppBrowserView)) return;
      throw StateError('Cannot open URL');
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть ссылку.')),
        );
      }
    }
  }
}

class _SettingsRow extends StatefulWidget {
  const _SettingsRow({
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.leadingOverride,
    this.trailing,
    this.onTap,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Widget? leadingOverride;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool compact;

  @override
  State<_SettingsRow> createState() => _SettingsRowState();
}

class _SettingsRowState extends State<_SettingsRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);
    final interactive = widget.onTap != null;

    Widget row = AnimatedContainer(
      duration: AppTheme.fastDuration,
      color: interactive && _hovered ? p.hoverSurface : Colors.transparent,
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: widget.compact ? 8.5 : 10,
      ),
      child: Row(
        children: [
          if (widget.leadingOverride != null) ...[
            SizedBox(
              width: 18,
              child: Center(child: widget.leadingOverride),
            ),
            const SizedBox(width: 10),
          ] else if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: 15.5,
              color: widget.iconColor ?? p.textSecondary,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
                if (widget.subtitle != null) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    widget.subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.trailing != null) ...[
            const SizedBox(width: 10),
            widget.trailing!,
          ],
        ],
      ),
    );

    if (!interactive) return row;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: row,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.marginH});
  final String title;
  final double marginH;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(marginH + 2, 14, marginH + 2, 5),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: p.textSecondary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
