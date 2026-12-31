/// Корневой виджет приложения, оболочка с компактной боковой/нижней навигацией в духе Linear.
library;

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/tz.dart';
import '../providers.dart';
import '../storage/settings.dart';
import '../update/update_controller.dart';
import '../notifications/announcement_overlay.dart';
import 'lucide_icons.dart';
import 'responsive.dart';
import 'screens/group_pick_screen.dart';
import 'screens/home_screen.dart';
import 'widgets/atom.dart';
import 'widgets/design_icon.dart';
import 'screens/schedule_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/teachers_screen.dart';
import 'screens/study_assistant.dart';
import 'theme.dart';
import 'widgets/linear_ui.dart';
import 'widgets/winter_decoration.dart';

class NhtkScheduleApp extends ConsumerWidget {
  const NhtkScheduleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final themeOption = settings.value?.themeOption ?? ThemeOption.dark;

    return MaterialApp(
      title: 'Расписание НХТК',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeOption.mode,
      themeAnimationDuration: AppTheme.fastDuration,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: LinearPalette.of(context).background,
            systemNavigationBarIconBrightness:
                dark ? Brightness.light : Brightness.dark,
          ),
          child: Stack(fit: StackFit.expand, children: [
            child ?? const SizedBox.shrink(),
            const _SeasonalSnow(),
            const AnnouncementOverlay(),
          ]),
        );
      },
      home: const RootGate(),
    );
  }
}

class _SeasonalSnow extends ConsumerWidget {
  const _SeasonalSnow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(nowTickerProvider.select((value) {
      final now = collegeTime(value.valueOrNull ?? nowInCollegeTzMs());
      return showsWinterDecoration(now.month, now.day);
    }));
    return enabled ? const WinterSnow() : const SizedBox.shrink();
  }
}

class RootGate extends ConsumerWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedGroup = ref.watch(selectedGroupProvider);

    return selectedGroup.when(
      loading: () => const _Splash(),
      error: (e, _) => _SplashError(
        onRetry: () => ref.invalidate(selectedGroupProvider),
      ),
      data: (group) {
        if (group == null || group.isEmpty) {
          return const GroupPickScreen();
        }
        return const MainShell();
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.borderStrong, width: 1),
              ),
              child: Icon(
                LucideIcons.calendarDays,
                size: 19,
                color: p.accent,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Расписание НХТК',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashError extends StatelessWidget {
  const _SplashError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: LinearSurface(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.circleAlert,
                      size: 22, color: p.statusDanger),
                  const SizedBox(height: 10),
                  Text(
                    'Не удалось запустить приложение',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Проверьте память устройства и попробуйте снова.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(LucideIcons.refreshCw, size: 14),
                    label: const Text('Повторить'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemSpec {
  const _NavItemSpec(this.icon, this.label);
  final String icon;
  final String label;

  Widget glyph(Color color, {required bool active, bool small = false}) =>
      icon == 'ai'
          ? NhtkAtom(size: small ? 28 : 40, active: active)
          : DesignIcon(icon, size: small ? 20 : 24, color: color);
}

const List<_NavItemSpec> _kNavItems = [
  _NavItemSpec('home', 'Главная'),
  _NavItemSpec('schedule', 'Расписание'),
  _NavItemSpec('ai', 'НХТК AI'),
  _NavItemSpec('teachers', 'Преподаватели'),
  _NavItemSpec('settings', 'Настройки'),
];

/// Оболочка: компактная боковая панель на широких экранах и лаконичная нижняя панель на мобильных.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _index = 0;
  final Set<int> _visited = {0};

  void _select(int index) {
    if (_index == index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _visited.add(index);
      _index = index;
    });
  }

  String? _lastNetworkSig;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _quietSync();
    });
    ref.listenManual(networkSignatureProvider, (prev, next) {
      final sig = next.value;
      if (sig == null) return;
      final prevSig = _lastNetworkSig;
      _lastNetworkSig = sig;
      if (sig.isEmpty || prevSig == null || sig == prevSig) return;
      final wasOffline = prevSig.isEmpty;
      final hadError = ref.read(syncStatusProvider).lastError != null;
      if (wasOffline || hadError) {
        _quietSync();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(syncStatusProvider.notifier).reloadFromDb();
      ref.read(appUpdateProvider.notifier).onAppResumed();
    }
  }

  Future<void> _quietSync() async {
    final status = ref.read(syncStatusProvider);
    if (status.running) return;
    try {
      await ref.read(syncStatusProvider.notifier).runSync();
    } catch (_) {
      // Ошибки отображаются ненавязчиво при ручном действии или в настройках.
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = ScreenLayout.of(context);
    final group = ref.watch(selectedGroupProvider).value;

    final pages = [
      HomeScreen(onSchedule: () => _select(1)),
      const ScheduleScreen(),
      const StudyAssistant(),
      const TeachersScreen(),
      const SettingsScreen(),
    ];
    final stack = IndexedStack(
      index: _index,
      children: [
        for (var i = 0; i < pages.length; i++)
          if (_visited.contains(i))
            TickerMode(
                enabled: i == _index,
                child: ExcludeFocus(excluding: i != _index, child: pages[i]))
          else
            const SizedBox.shrink(),
      ],
    );

    if (layout.useNavigationRail) {
      return Scaffold(
        body: Row(
          children: [
            _LinearSidebar(
              selectedIndex: _index,
              extended: layout.extendedRail,
              group: group,
              onSelect: _select,
            ),
            Expanded(child: stack),
          ],
        ),
      );
    }

    return Scaffold(
      body: stack,
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : _LinearBottomBar(
              selectedIndex: _index,
              onSelect: _select,
            ),
    );
  }
}

/// Компактная боковая панель в стиле Linear (на планшетах, раскладушках и в горизонтальном режиме).
class _LinearSidebar extends StatelessWidget {
  const _LinearSidebar({
    required this.selectedIndex,
    required this.extended,
    required this.group,
    required this.onSelect,
  });

  final int selectedIndex;
  final bool extended;
  final String? group;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final sidebarWidth = extended ? 220.0 : 184.0;

    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: p.background,
        border: Border(right: BorderSide(color: p.divider, width: 1)),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Оригинальный минималистичный блок пространства (без чужих логотипов)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.elevatedSurface,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: p.borderStrong, width: 1),
                      ),
                      child: Icon(
                        LucideIcons.calendarDays,
                        size: 12.5,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'НХТК',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    if (group != null)
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<String>(
                              builder: (_) =>
                                  const GroupPickScreen(fromSettings: true),
                            ),
                          );
                        },
                        child: LinearBadge(
                          label: group!,
                          tabularFigures: true,
                        ),
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.divider),
              const SizedBox(height: 10),
              for (var i = 0; i < _kNavItems.length; i++) ...[
                _SidebarTile(
                  spec: _kNavItems[i],
                  active: i == selectedIndex,
                  onTap: () => onSelect(i),
                ),
                const SizedBox(height: 2),
              ],
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarTile extends StatefulWidget {
  const _SidebarTile({
    required this.spec,
    required this.active,
    required this.onTap,
  });

  final _NavItemSpec spec;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final active = widget.active;
    final bg = active
        ? p.elevatedSurface
        : (_hovered ? p.surface : Colors.transparent);
    final fg = active ? p.textPrimary : p.textSecondary;
    final iconColor = active ? p.accent : p.textSecondary;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppTheme.fastDuration,
          curve: Curves.easeOut,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? p.borderSubtle : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              widget.spec.glyph(iconColor, active: active, small: true),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.spec.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        color: fg,
                        fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating five-item navigation. The OS still owns the safe insets.
class _LinearBottomBar extends StatelessWidget {
  const _LinearBottomBar({required this.selectedIndex, required this.onSelect});
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final compact = MediaQuery.sizeOf(context).width < 360;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: compact ? 74 : 82,
          child: Row(children: [
            for (var i = 0; i < _kNavItems.length; i++)
              Expanded(child: Builder(builder: (context) {
                final item = _kNavItems[i];
                final active = selectedIndex == i;
                final color = active ? p.accent : p.textSecondary;
                return Semantics(
                  button: true,
                  selected: active,
                  label: item.label,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    borderRadius: BorderRadius.circular(23),
                    child: ExcludeSemantics(
                        child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                            height: 40,
                            child: Center(
                                child: AnimatedContainer(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              width:
                                  item.icon == 'ai' ? 40 : (compact ? 47 : 55),
                              height: item.icon == 'ai' ? 40 : 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                color: active && item.icon != 'ai'
                                    ? p.accentSubtle
                                    : Colors.transparent,
                              ),
                              child: item.glyph(color, active: active),
                            ))),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(item.label,
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 9.5,
                                      color: color,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w500))),
                        ),
                      ],
                    )),
                  ),
                );
              })),
          ]),
        ),
      ),
    );
  }
}

/// Поставщик ключа дня «сегодня» (для главного экрана).
final todayKeyProvider = Provider<String>((ref) {
  final _ = ref.watch(nowTickerProvider).value;
  return dayKeyOf(nowInCollegeTzMs());
});
