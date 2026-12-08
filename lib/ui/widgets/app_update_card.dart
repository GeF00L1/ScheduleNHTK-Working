/// Карточка проверки последнего обновления и установки новой версии приложения.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../update/update_controller.dart';
import 'lesson_card.dart';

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
    final scheme = theme.colorScheme;
    final state = ref.watch(appUpdateProvider);
    final controller = ref.read(appUpdateProvider.notifier);
    final release = state.availableUpdate;

    final highlightBorder = state.hasUpdate
        ? BorderSide(color: scheme.primary, width: 1.6)
        : BorderSide(color: scheme.outlineVariant.withOpacity(0.4));

    return Card(
      margin: EdgeInsets.symmetric(horizontal: marginH, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: highlightBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusIcon(state, scheme),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Обновление приложения',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Текущая версия: ${state.installedVersion.humanLabel}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildStatusBody(context, state),
            if (state.phase == UpdatePhase.downloading) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: state.progress,
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _downloadProgressText(state),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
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
                  color: scheme.surfaceContainerHighest.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  release.notes!,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (state.hasUpdate &&
                    state.phase != UpdatePhase.downloading) ...[
                  FilledButton.icon(
                    onPressed: state.isBusy ? null : controller.startUpdate,
                    icon: Icon(
                      state.downloadedApkPath != null
                          ? Icons.install_mobile_rounded
                          : Icons.system_update_alt_rounded,
                      size: 18,
                    ),
                    label: const Text('Обновить приложение'),
                  ),
                ],
                if (state.phase == UpdatePhase.downloading)
                  OutlinedButton.icon(
                    onPressed: controller.cancelDownload,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Отмена'),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: state.isBusy ? null : controller.checkForUpdate,
                    icon: state.phase == UpdatePhase.checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Проверить обновления'),
                  ),
                if (state.hasUpdate && state.phase != UpdatePhase.downloading)
                  TextButton.icon(
                    onPressed: controller.openInBrowser,
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Скачать в браузере'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon(UpdateState state, ColorScheme scheme) {
    if (state.phase == UpdatePhase.checking) {
      return const Padding(
        padding: EdgeInsets.all(2),
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.2),
        ),
      );
    }
    if (state.hasUpdate) {
      return Icon(Icons.new_releases_rounded, color: scheme.primary, size: 26);
    }
    if (state.phase == UpdatePhase.upToDate) {
      return const Icon(
        Icons.verified_rounded,
        color: AppThemeColors.green,
        size: 26,
      );
    }
    if (state.phase == UpdatePhase.error) {
      return Icon(Icons.error_outline_rounded, color: scheme.error, size: 26);
    }
    return Icon(
      Icons.system_update_rounded,
      color: scheme.onSurfaceVariant,
      size: 26,
    );
  }

  Widget _buildStatusBody(BuildContext context, UpdateState state) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final release = state.availableUpdate;

    switch (state.phase) {
      case UpdatePhase.idle:
        return Text(
          'Нажмите «Проверить обновления», чтобы узнать о выходе новой версии.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        );
      case UpdatePhase.checking:
        return Text(
          'Проверяем наличие последней версии на сервере…',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        );
      case UpdatePhase.upToDate:
        return Text(
          'У вас установлена актуальная последняя версия приложения.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppThemeColors.green,
            fontWeight: FontWeight.w600,
          ),
        );
      case UpdatePhase.updateAvailable:
        final sizePart =
            release?.formattedSize != null ? ' · ${release!.formattedSize}' : '';
        return Text(
          'Доступна новая версия ${release!.version.humanLabel}$sizePart',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w700,
          ),
        );
      case UpdatePhase.downloading:
        return Text(
          'Загружаем установочный пакет версии ${release?.version.semver ?? ''}…',
          style: theme.textTheme.bodyMedium,
        );
      case UpdatePhase.awaitingPermission:
        return Text(
          'Разрешите установку обновлений из этого приложения в настройках Android, '
          'после чего установка запустится автоматически (или нажмите «Обновить приложение» ещё раз).',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppThemeColors.amber,
            fontWeight: FontWeight.w600,
          ),
        );
      case UpdatePhase.readyToInstall:
        return Text(
          'Обновление ${release?.version.semver ?? ''} скачано. '
          'Подтвердите установку в системном окне Android или нажмите «Обновить приложение».',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
          ),
        );
      case UpdatePhase.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (release != null) ...[
              Text(
                'Доступна новая версия ${release.version.humanLabel}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              state.errorMessage ?? 'Произошла ошибка при проверке обновлений.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.error,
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
