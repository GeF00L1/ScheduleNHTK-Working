/// Корневой виджет приложения, оболочка с навигацией и точки входа экранов.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../core/tz.dart';
import '../providers.dart';
import '../storage/settings.dart';
import 'screens/group_pick_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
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
    final auth = ref.watch(authProvider);

    return auth.when(
      loading: () => const _Splash(),
      error: (e, _) => _SplashError(onRetry: () => ref.invalidate(authProvider)),
      data: (state) {
        switch (state.status) {
          case AuthStatus.unauthenticated:
            return const LoginScreen();
          case AuthStatus.authenticated:
            if (!state.hasGroup) return const GroupPickScreen();
            return const MainShell();
          case AuthStatus.unknown:
            return const _Splash();
        }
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
              const Icon(Icons.wifi_off_rounded, size: 56),
              const SizedBox(height: 12),
              Text(
                'Не удалось запустить приложение.\nПроверьте подключение к интернету.',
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
  bool _wasOnline = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Синхронизация при запуске
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _quietSync();
    });
    // Автосинхронизация при появлении сети
    ref.listenManual(connectivityProvider, (prev, next) {
      final online = next.value ?? true;
      if (online && !_wasOnline) {
        _wasOnline = true;
        _quietSync();
      }
      if (!online) _wasOnline = false;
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
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          ScheduleScreen(),
          SettingsScreen(),
        ],
      ),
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
  // Следим за тикером лишь для пересчёта раз в минуту не нужно —
  // ключ меняется только в полночь, но пересчёт при каждом кадре дёшев.
  final _ = ref.watch(nowTickerProvider).value;
  return dayKeyOf(nowInCollegeTzMs());
});
