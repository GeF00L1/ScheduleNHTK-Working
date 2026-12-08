/// Корневой виджет приложения, оболочка с навигацией и точки входа экранов.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/tz.dart';
import '../providers.dart';
import '../storage/settings.dart';
import '../update/update_controller.dart';
import 'responsive.dart';
import 'screens/group_pick_screen.dart';
import 'screens/home_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';

class NhtkScheduleApp extends ConsumerWidget {
  const NhtkScheduleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final themeOption = settings.value?.themeOption ?? ThemeOption.system;

    return MaterialApp(
      title: 'Расписание НХТК',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeOption.mode,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RootGate(),
    );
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.school_rounded, size: 64, color: scheme.primary),
            const SizedBox(height: 16),
            Text('Расписание НХТК',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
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
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 56),
              const SizedBox(height: 12),
              Text(
                'Не удалось запустить приложение.\nПопробуйте ещё раз.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Повторить'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Оболочка: нижняя навигация «Главная / Расписание / Настройки».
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
    // Синхронизация при запуске
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _quietSync();
    });
    // Автосинхронизация при появлении сети или переключении (Wi-Fi ↔ мобильные данные)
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
      // Ошибки уже отображаются в карточке синхронизации.
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = ScreenLayout.of(context);
    final stack = IndexedStack(
      index: _index,
      children: const [
        HomeScreen(),
        ScheduleScreen(),
        SettingsScreen(),
      ],
    );

    if (layout.useNavigationRail) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              child: NavigationRail(
                extended: layout.extendedRail,
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                labelType: layout.extendedRail
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: Text('Главная'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month_rounded),
                    label: Text('Расписание'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: Text('Настройки'),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: stack),
          ],
        ),
      );
    }

    return Scaffold(
      body: stack,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Главная',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Расписание',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Настройки',
          ),
        ],
      ),
    );
  }
}

/// Поставщик ключа дня «сегодня» (для главного экрана).
final todayKeyProvider = Provider<String>((ref) {
  final _ = ref.watch(nowTickerProvider).value;
  return dayKeyOf(nowInCollegeTzMs());
});
