import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'announcement_service.dart';

class AnnouncementOverlay extends ConsumerStatefulWidget {
  const AnnouncementOverlay({super.key});

  @override
  ConsumerState<AnnouncementOverlay> createState() => _AnnouncementOverlayState();
}

class _AnnouncementOverlayState extends ConsumerState<AnnouncementOverlay>
    with WidgetsBindingObserver {
  Timer? _timer;
  List<Announcement> _items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _timer = Timer.periodic(announcementRefreshInterval, (_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  bool _running = false;
  bool _pendingForce = false;

  Future<void> _refresh({bool force = false}) async {
    if (_running) {
      _pendingForce |= force;
      return;
    }
    _running = true;
    try {
      final service = ref.read(announcementServiceProvider);
      final items = await service.refresh(force: force);
      if (mounted) setState(() => _items = items);
      await service.notifyNew(items);
    } catch (_) {
      // Сетевые и хранилищные ошибки не должны мешать расписанию.
    } finally {
      _running = false;
      if (_pendingForce && mounted) {
        _pendingForce = false;
        unawaited(_refresh(force: true));
      }
    }
  }

  Future<void> _dismiss(String id) async {
    await ref.read(announcementServiceProvider).dismiss(id);
    if (mounted) setState(() => _items = _items.where((item) => item.id != id).toList());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(announcementRefreshProvider, (_, __) => _refresh(force: true));
    if (_items.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;
    return Positioned(
      top: 0,
      left: 8,
      right: 8,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 580,
              maxHeight: MediaQuery.sizeOf(context).height * 0.55,
            ),
            child: SingleChildScrollView(child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in _items)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: colorScheme.surface,
                    elevation: 8,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.campaign_outlined, color: colorScheme.primary, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(item.title, style: Theme.of(context).textTheme.titleSmall),
                                const SizedBox(height: 3),
                                Text(item.body, style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Закрыть объявление',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _dismiss(item.id),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            )),
          ),
        ),
      ),
    );
  }
}
