/// Корневой виджет приложения, оболочка с компактной боковой/нижней навигацией в духе Linear.
library;

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/tz.dart';
import '../providers.dart';
import '../storage/settings.dart';
import '../storage/startup_teacher.dart';
import '../update/update_controller.dart';
import '../notifications/announcement_overlay.dart';
import 'lucide_icons.dart';
import 'responsive.dart';
import 'screens/group_pick_screen.dart';
import 'screens/changes_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/teachers_screen.dart';
import 'theme.dart';
import 'widgets/linear_ui.dart';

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
                systemNavigationBarColor: LinearPalette.of(context).surface,
                systemNavigationBarIconBrightness:
                    dark ? Brightness.light : Brightness.dark,
              ),
          child: Stack(fit: StackFit.expand, children: [
            child ?? const SizedBox.shrink(),
            const AnnouncementOverlay(),
          ]),
        );
      },
      home: const RootGate(),
    );
  }
}

class RootGate extends ConsumerWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startup = ref.watch(startupTeacherProvider);
    if (startup.isLoading) return const _Splash();
    final teacher = startup.valueOrNull;
    if (teacher != null) {
      return TeacherSchedule(teacher, key: ValueKey(teacher.link), isHome: true);
    }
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
                  Icon(LucideIcons.circleAlert, size: 22, color: p.statusDanger),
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
  const _NavItemSpec({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

const List<_NavItemSpec> _kNavItems = [
  _NavItemSpec(icon: LucideIcons.calendar, label: 'Расписание'),
  _NavItemSpec(icon: LucideIcons.refreshCw, label: 'Изменения'),
  _NavItemSpec(icon: LucideIcons.graduationCap, label: 'Педагоги'),
  _NavItemSpec(icon: LucideIcons.slidersHorizontal, label: 'Настройки'),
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

    final stack = IndexedStack(
      index: _index,
      children: const [
        ScheduleScreen(),
        ChangesScreen(),
        TeachersScreen(),
        SettingsScreen(),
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
              onSelect: (i) => setState(() => _index = i),
            ),
            Expanded(child: stack),
          ],
        ),
      );
    }

    return Scaffold(
      body: stack,
      bottomNavigationBar: _LinearBottomBar(
        selectedIndex: _index,
        onSelect: (i) => setState(() => _index = i),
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
                            MaterialPageRoute<void>(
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
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: active ? p.borderSubtle : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(widget.spec.icon, size: 15, color: iconColor),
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

/// Native platform navigation; the operating system owns status/gesture bars.
class _LinearBottomBar extends StatelessWidget {
  const _LinearBottomBar({required this.selectedIndex, required this.onSelect});
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final items = [
      for (final item in _kNavItems)
        BottomNavigationBarItem(icon: Icon(item.icon), label: item.label),
    ];
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return CupertinoTabBar(
        currentIndex: selectedIndex,
        onTap: onSelect,
        activeColor: p.accent,
        inactiveColor: p.textSecondary,
        backgroundColor: p.surface,
        items: items,
      );
    }
    return NavigationBar(
      selectedIndex: selectedIndex,
      labelBehavior: MediaQuery.sizeOf(context).width < 400
          ? NavigationDestinationLabelBehavior.onlyShowSelected
          : NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: onSelect,
      backgroundColor: p.surface,
      indicatorColor: p.accentSubtle,
      surfaceTintColor: Colors.transparent,
      destinations: [
        for (final item in _kNavItems)
          NavigationDestination(icon: Icon(item.icon), label: item.label),
      ],
    );
  }
}

/// Поставщик ключа дня «сегодня» (для главного экрана).
final todayKeyProvider = Provider<String>((ref) {
  final _ = ref.watch(nowTickerProvider).value;
  return dayKeyOf(nowInCollegeTzMs());
});
