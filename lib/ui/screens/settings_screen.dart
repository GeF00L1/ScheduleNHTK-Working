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
import '../widgets/page_heading.dart';
import '../widgets/design_icon.dart';
import 'changes_screen.dart';
import 'group_pick_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = LinearPalette.of(context);
    final group = ref.watch(selectedGroupProvider).value;
    final settings =
        ref.watch(settingsProvider).valueOrNull ?? const AppSettingsData();
    final syncInfo = ref.watch(lastSyncInfoProvider);
    final lastSync = syncInfo.valueOrNull;
    final syncStatus = ref.watch(syncStatusProvider);
    final layout = ScreenLayout.of(context);
    final marginH = layout.horizontalMargin;

    return Scaffold(
        body: SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          ResponsiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                    padding: EdgeInsets.symmetric(horizontal: marginH),
                    child: PageHeading(
                        caption: 'Расписание НХТК',
                        title: 'Настройки',
                        action: RoundAction(
                            label: 'История изменений расписания',
                            icon: LucideIcons.history,
                            onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                    builder: (_) => const ChangesScreen()))))),
                Container(
                    margin: EdgeInsets.symmetric(horizontal: marginH),
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    decoration: BoxDecoration(
                        color: p.accentSubtle,
                        borderRadius: BorderRadius.circular(30)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  children: [
                                    Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                            color: p.accent,
                                            borderRadius:
                                                BorderRadius.circular(20)),
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(LucideIcons.users,
                                                  size: 16, color: p.inverse),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                  child: Text('Моя группа',
                                                      style: TextStyle(
                                                          color: p.inverse,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 13)))
                                            ])),
                                    TextButton(
                                        style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero),
                                        onPressed: () => Navigator.of(context)
                                            .push(MaterialPageRoute<String>(
                                                builder: (_) =>
                                                    const GroupPickScreen(
                                                        fromSettings: true))),
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text('Сменить',
                                                  style: TextStyle(
                                                      color: p.accent,
                                                      fontWeight:
                                                          FontWeight.w700)),
                                              const SizedBox(width: 6),
                                              DesignIcon('arrow',
                                                  size: 18, color: p.accent)
                                            ])),
                                  ])),
                          Text(group ?? 'Не выбрана',
                              style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800)),
                          Divider(
                              height: 26,
                              color: p.accent.withValues(alpha: .26)),
                          Row(children: [
                            Icon(
                                (lastSync?.ok ?? false)
                                    ? LucideIcons.cloudCheck
                                    : LucideIcons.cloudOff,
                                color: p.accent,
                                size: 21),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text('Расписание и объявления',
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: p.textPrimary)),
                                  Text(
                                      syncInfo.hasError
                                          ? 'Не удалось прочитать время обновления'
                                          : lastSync?.ms == null
                                              ? 'Ещё не обновлялись'
                                              : formatDateTimeCollege(
                                                  lastSync!.ms!),
                                      style: TextStyle(
                                          fontSize: 13, color: p.textSecondary))
                                ])),
                            IconButton(
                                tooltip: 'Обновить расписание и объявления',
                                color: p.accent,
                                onPressed: syncStatus.running
                                    ? null
                                    : () => ref
                                        .read(syncStatusProvider.notifier)
                                        .runSync(force: true),
                                icon: syncStatus.running
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2))
                                    : const Icon(LucideIcons.refreshCw,
                                        size: 20)),
                          ]),
                          if (lastSync?.error != null)
                            Text(lastSync!.error!,
                                style: TextStyle(
                                    color: p.textSecondary, fontSize: 13))
                        ])),
                _SectionTitle('Основные', marginH: marginH),
                LinearSurface(
                  margin:
                      EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: _SettingsRow(
                    icon: LucideIcons.clock,
                    title: 'Расписание',
                    subtitle: 'Автообновление',
                    trailing: LinearDropdown<SyncInterval>(
                      value: settings.syncInterval,
                      selectedLabel: settings.syncInterval.minutes == null
                          ? 'При запуске'
                          : '${settings.syncInterval.minutes} мин',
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
                ),
                LinearSurface(
                  margin:
                      EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: _SettingsRow(
                    icon: settings.themeOption == ThemeOption.light
                        ? LucideIcons.sun
                        : (settings.themeOption == ThemeOption.dark
                            ? LucideIcons.moon
                            : LucideIcons.monitor),
                    title: 'Оформление',
                    subtitle: 'Тема интерфейса',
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
                _SectionTitle('Уведомления', marginH: marginH),
                LinearSurface(
                  margin:
                      EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: settings.notificationsEnabled
                            ? LucideIcons.bell
                            : LucideIcons.bellOff,
                        title: 'Все уведомления',
                        subtitle: 'Объявления и изменения',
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
                          title: 'Напоминание',
                          subtitle: 'До начала пары',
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
                _SectionTitle('Обновление', marginH: marginH),
                AppUpdateCard(marginH: marginH),
                _SectionTitle('Данные и справка', marginH: marginH),
                LinearSurface(
                  margin:
                      EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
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
                        onTap: () =>
                            _openUrl(context, 'https://t.me/schedulenhtk'),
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
    ));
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
    this.trailing,
    this.onTap,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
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
        horizontal: 14,
        vertical: widget.compact ? 9 : 14,
      ),
      child: Row(
        children: [
          if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: 21,
              color: p.accent,
            ),
            Container(
                width: 3,
                height: 42,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    color: p.accent, borderRadius: BorderRadius.circular(4))),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: widget.compact ? 14 : 16,
                    fontWeight: FontWeight.w700,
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
            ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .31),
                child: widget.trailing!),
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
      padding: EdgeInsets.fromLTRB(marginH, 21, marginH, 7),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: p.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}
