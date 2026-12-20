import 'package:material_ui/material_ui.dart';

import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import 'linear_ui.dart';

/// Общий поиск и выбор группы или преподавателя.
class SchedulePicker<T> extends StatefulWidget {
  const SchedulePicker({
    super.key,
    required this.entries,
    required this.label,
    required this.onSelected,
    required this.title,
    required this.hint,
    required this.icon,
    required this.loading,
    required this.retry,
    this.description,
    this.selected,
    this.error,
    this.saving = false,
  });

  final List<T> entries;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final String title;
  final String hint;
  final IconData icon;
  final bool loading;
  final VoidCallback retry;
  final String? description;
  final T? selected;
  final String? error;
  final bool saving;

  @override
  State<SchedulePicker<T>> createState() => _SchedulePickerState<T>();
}

class _SchedulePickerState<T> extends State<SchedulePicker<T>> {
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String normalize(String value) =>
      value.toLowerCase().replaceAll('ё', 'е').trim();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = LinearPalette.of(context);
    final layout = ScreenLayout.of(context);
    final margin = layout.horizontalMargin;
    if (widget.loading && widget.entries.isEmpty) {
      return const Center(
          child: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 1.8)));
    }
    if (widget.error != null) {
      return ScheduleLoadError(message: widget.error!, retry: widget.retry);
    }
    final query = normalize(search.text);
    final filtered = widget.entries
        .where((entry) => normalize(widget.label(entry)).contains(query))
        .toList()
      ..sort((a, b) =>
          normalize(widget.label(a)).compareTo(normalize(widget.label(b))));
    return ResponsiveBody(
      maxWidth: 920,
      child: LayoutBuilder(builder: (context, constraints) {
        final columns = (constraints.maxWidth / 245)
            .floor()
            .clamp(1, layout.groupGridColumns);
        final rowHeight = 28 + MediaQuery.textScalerOf(context).scale(16) * 1.4;
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(margin, 10, margin, 8),
              sliver: SliverToBoxAdapter(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.description != null) ...[
                    Text(widget.description!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: p.textSecondary)),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: search,
                    onChanged: (_) => setState(() {}),
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      prefixIcon: const Icon(LucideIcons.search, size: 15),
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Очистить поиск',
                              icon: const Icon(LucideIcons.x, size: 15),
                              onPressed: () => setState(search.clear),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Flexible(
                        child: Text(widget.title,
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: p.textSecondary))),
                    const SizedBox(width: 6),
                    LinearBadge(
                        label: '${filtered.length}', tabularFigures: true),
                  ]),
                  if (widget.loading)
                    const LinearProgressIndicator(minHeight: 1.5),
                ],
              )),
            ),
            if (filtered.isEmpty)
              SliverToBoxAdapter(
                  child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Ничего не найдено',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium),
              ))
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(margin, 0, margin, 20),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: rowHeight,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 6),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final entry = filtered[i];
                    return _EntryTile(
                      code: widget.label(entry),
                      icon: widget.icon,
                      isSelected: entry == widget.selected,
                      saving: widget.saving,
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        widget.onSelected(entry);
                      },
                    );
                  },
                ),
              ),
          ],
        );
      }),
    );
  }
}

class ScheduleLoadError extends StatelessWidget {
  const ScheduleLoadError(
      {super.key, required this.message, required this.retry});
  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    return Center(
        child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: LinearSurface(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(LucideIcons.wifiOff,
                size: 22, color: LinearPalette.of(context).textSecondary),
            const SizedBox(height: 10),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 14),
            FilledButton.icon(
                onPressed: retry,
                icon: const Icon(LucideIcons.refreshCw, size: 14),
                label: const Text('Повторить')),
          ]),
        ),
      ),
    ));
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.code,
    required this.icon,
    required this.isSelected,
    required this.saving,
    required this.onTap,
  });

  final String code;
  final IconData icon;
  final bool isSelected;
  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final theme = Theme.of(context);

    return LinearSurface(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      borderColor:
          isSelected ? p.accent.withValues(alpha: 0.6) : p.borderSubtle,
      elevated: isSelected,
      onTap: saving ? null : onTap,
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: isSelected ? p.accent : p.textTertiary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: p.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (saving && isSelected)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 1.8),
            )
          else
            Icon(
              isSelected ? LucideIcons.check : LucideIcons.chevronRight,
              size: 14,
              color: isSelected ? p.accent : p.textTertiary,
            ),
        ],
      ),
    );
  }
}
