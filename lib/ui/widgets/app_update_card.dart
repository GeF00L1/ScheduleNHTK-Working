/// Компактная карточка проверки и установки обновлений в стиле Linear.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../update/update_controller.dart';
import '../lucide_icons.dart';
import '../theme.dart';
import 'linear_ui.dart';

class AppUpdateCard extends ConsumerWidget {
  const AppUpdateCard({
    super.key,
    required this.marginH,
  });

  final double marginH;

  static String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);
    final state = ref.watch(appUpdateProvider);
    final controller = ref.read(appUpdateProvider.notifier);
    final release = state.availableUpdate;

    return LinearSurface(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 4),
      padding: const EdgeInsets.all(14),
      borderColor:
          state.hasUpdate ? p.accent.withValues(alpha: 0.55) : p.borderSubtle,
      leftStripeColor: state.hasUpdate ? p.accent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildStatusIcon(state, p),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Обновление приложения',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Установлена версия ${state.installedVersion.humanLabel}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildStatusBody(context, state, p),
          if (state.phase == UpdatePhase.downloading) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: state.progress,
                minHeight: 3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _downloadProgressText(state),
              style: theme.textTheme.labelSmall?.copyWith(
                color: p.accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          if (release?.notes != null &&
              release!.notes!.isNotEmpty &&
              state.phase != UpdatePhase.downloading) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.elevatedSurface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: p.borderSubtle, width: 1),
              ),
              child: Text(
                release.notes!,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: p.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (state.hasUpdate &&
                  state.phase != UpdatePhase.downloading) ...[
                FilledButton.icon(
                  onPressed: state.isBusy ? null : controller.startUpdate,
                  icon: Icon(
                    state.downloadedApkPath != null
                        ? LucideIcons.smartphone
                        : LucideIcons.download,
                    size: 14,
                  ),
                  label: const Text('Обновить приложение'),
                ),
              ],
              if (state.phase == UpdatePhase.downloading)
                OutlinedButton.icon(
                  onPressed: controller.cancelDownload,
                  icon: const Icon(LucideIcons.x, size: 14),
                  label: const Text('Отмена'),
                )
              else
                OutlinedButton.icon(
                  onPressed: state.isBusy ? null : controller.checkForUpdate,
                  icon: state.phase == UpdatePhase.checking
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(strokeWidth: 1.8),
                        )
                      : const Icon(LucideIcons.refreshCw, size: 13.5),
                  label: const Text('Проверить обновления'),
                ),
              if (state.hasUpdate && state.phase != UpdatePhase.downloading)
                TextButton.icon(
                  onPressed: controller.openInBrowser,
                  icon: const Icon(LucideIcons.externalLink, size: 13.5),
                  label: const Text('Скачать в браузере'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIcon(UpdateState state, LinearPalette p) {
    if (state.phase == UpdatePhase.checking) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 1.8),
      );
    }
    if (state.phase == UpdatePhase.error) {
      return Icon(LucideIcons.circleAlert, color: p.statusDanger, size: 18);
    }
    if (state.hasUpdate) {
      return Icon(LucideIcons.sparkles, color: p.accent, size: 18);
    }
    if (state.phase == UpdatePhase.upToDate) {
      return Icon(LucideIcons.packageCheck, color: p.statusLive, size: 18);
    }
    return Icon(LucideIcons.package, color: p.textSecondary, size: 18);
  }

  Widget _buildStatusBody(
    BuildContext context,
    UpdateState state,
    LinearPalette p,
  ) {
    final theme = Theme.of(context);
    final release = state.availableUpdate;

    switch (state.phase) {
      case UpdatePhase.idle:
        return Text(
          'Проверьте выход свежей сборки приложения в один клик.',
          style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
        );
      case UpdatePhase.checking:
        return Text(
          'Проверяем наличие последней версии на сервере…',
          style: theme.textTheme.bodySmall?.copyWith(color: p.textSecondary),
        );
      case UpdatePhase.upToDate:
        return Text(
          'У вас установлена актуальная последняя версия приложения.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: p.statusLive,
            fontWeight: FontWeight.w500,
          ),
        );
      case UpdatePhase.updateAvailable:
        final sizePart =
            release?.formattedSize != null ? ' · ${release!.formattedSize}' : '';
        return Text(
          'Доступна новая версия ${release!.version.humanLabel}$sizePart',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: p.accent,
            fontWeight: FontWeight.w600,
          ),
        );
      case UpdatePhase.downloading:
        return Text(
          'Загружаем пакет обновления ${release?.version.semver ?? ''}…',
          style: theme.textTheme.bodySmall?.copyWith(color: p.textPrimary),
        );
      case UpdatePhase.awaitingPermission:
        return Text(
          'Разрешите установку обновлений из этого приложения в настройках Android, '
          'после чего установка запустится автоматически.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: p.statusWarning,
            fontWeight: FontWeight.w500,
          ),
        );
      case UpdatePhase.readyToInstall:
        return Text(
          'Пакет ${release?.version.semver ?? ''} скачан. Подтвердите установку '
          'или нажмите «Обновить приложение».',
          style: theme.textTheme.bodySmall?.copyWith(
            color: p.accent,
            fontWeight: FontWeight.w500,
          ),
        );
      case UpdatePhase.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (release != null) ...[
              Text(
                'Доступна новая версия ${release.version.humanLabel}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: p.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
            ],
            Text(
              state.errorMessage ?? 'Произошла ошибка при проверке обновлений.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.statusDanger,
              ),
            ),
          ],
        );
    }
  }

  String _downloadProgressText(UpdateState state) {
    final pct = state.progress != null
        ? '${(state.progress! * 100).round()}% · '
        : '';
    if (state.totalBytes > 0) {
      return 'Скачано: $pct${_mb(state.downloadedBytes)} из ${_mb(state.totalBytes)} МБ';
    }
    return 'Скачано: ${_mb(state.downloadedBytes)} МБ';
  }
}
