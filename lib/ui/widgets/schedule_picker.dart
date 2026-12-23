import 'package:material_ui/material_ui.dart';

import '../lucide_icons.dart';
import '../responsive.dart';
import '../theme.dart';
import 'linear_ui.dart';
import 'design_icon.dart';
import 'page_heading.dart';

/// Общий поиск и выбор группы или преподавателя.
class SchedulePicker<T> extends StatefulWidget {
  const SchedulePicker({
    super.key,
    required this.entries,
    required this.label,
    required this.onSelected,
    required this.title,
    required this.hint,
    required this.caption,
    this.onBack,
    this.teacher = false,
    required this.loading,
    required this.retry,
    this.selected,
    this.error,
    this.saving = false,
  });

  final List<T> entries;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final String title;
  final String hint;
  final String caption;
  final VoidCallback? onBack;
  final bool teacher;
  final bool loading;
  final VoidCallback retry;
  final T? selected;
  final String? error;
  final bool saving;

  @override
  State<SchedulePicker<T>> createState() => _SchedulePickerState<T>();
}

class _SchedulePickerState<T> extends State<SchedulePicker<T>> {
  final search = TextEditingController();
  T? pending;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String normalize(String value) =>
      value.toLowerCase().replaceAll('ё', 'е').trim();

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final layout = ScreenLayout.of(context);
    final margin = layout.horizontalMargin;
    final query = normalize(search.text);
    final filtered = widget.entries
        .where((entry) => normalize(widget.label(entry)).contains(query))
        .toList()
      ..sort((a, b) =>
          normalize(widget.label(a)).compareTo(normalize(widget.label(b))));
    final selected = pending ?? widget.selected;
    final active = selected != null && widget.entries.contains(selected);
    final header = Row(children: [
      if (widget.onBack != null)
        RoundAction(
            label: 'Назад', onPressed: widget.saving ? null : widget.onBack),
      const Spacer(),
      if (widget.onBack != null)
        RoundAction(
            label: 'Обновить список',
            icon: LucideIcons.refreshCw,
            onPressed: widget.loading ? null : widget.retry),
    ]);
    final pageHeading = PageHeading(
        caption: widget.caption,
        title: widget.title,
        action: widget.onBack != null
            ? null
            : RoundAction(
                label: 'Обновить список',
                icon: LucideIcons.refreshCw,
                onPressed: widget.loading ? null : widget.retry));
    return ResponsiveBody(
        maxWidth: 920,
        child: Column(children: [
          Expanded(
            child: LayoutBuilder(builder: (context, constraints) {
              final columns =
                  (constraints.maxWidth / (widget.teacher ? 320 : 245))
                      .floor()
                      .clamp(1, layout.groupGridColumns);
              final rowHeight = (widget.teacher ? 78 : 58) +
                  (MediaQuery.textScalerOf(context).scale(16) - 16)
                          .clamp(0, 48) *
                      2;
              return CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                        margin, widget.onBack == null ? 0 : 8, margin, 14),
                    sliver: SliverToBoxAdapter(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          if (widget.onBack != null) header,
                          pageHeading,
                          TextField(
                            controller: search,
                            onChanged: (_) => setState(() {}),
                            style:
                                TextStyle(fontSize: 15, color: p.textPrimary),
                            decoration: InputDecoration(
                              hintText: widget.hint,
                              hintStyle: TextStyle(
                                  color: p.textSecondary, fontSize: 15),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 17),
                              fillColor: p.surface,
                              filled: true,
                              enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide.none,
                                  borderRadius: BorderRadius.circular(22)),
                              suffixIcon: search.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Очистить поиск',
                                      icon: const Icon(LucideIcons.x, size: 17),
                                      onPressed: () => setState(search.clear)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(children: [
                            Expanded(
                                child: Text(
                                    widget.teacher
                                        ? widget.onBack == null
                                            ? 'Все преподаватели'
                                            : 'Преподаватели'
                                        : 'Группы',
                                    style: TextStyle(
                                        color: p.textPrimary,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800))),
                            if (widget.teacher && filtered.isNotEmpty)
                              Text(filtered.length.toString(),
                                  style: TextStyle(
                                      color: p.accent,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                          ]),
                          if (widget.loading)
                            const LinearProgressIndicator(minHeight: 1.5),
                        ])),
                  ),
                  if (widget.error != null)
                    SliverToBoxAdapter(
                        child: ScheduleLoadError(
                            message: widget.error!, retry: widget.retry))
                  else if (filtered.isEmpty && !widget.loading)
                    const SliverToBoxAdapter(
                        child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Ничего не найдено',
                                textAlign: TextAlign.center)))
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(margin, 0, margin, 16),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            mainAxisExtent: rowHeight.toDouble(),
                            crossAxisSpacing: 10,
                            mainAxisSpacing: widget.teacher ? 10 : 8),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final entry = filtered[i];
                          final isSelected = selected == entry;
                          final label = widget.label(entry);
                          return Semantics(
                              selected: isSelected,
                              button: true,
                              child: Material(
                                color: isSelected ? p.accentSubtle : p.surface,
                                clipBehavior: Clip.antiAlias,
                                borderRadius: BorderRadius.circular(
                                    widget.teacher ? 23 : 20),
                                child: InkWell(
                                    onTap: widget.saving
                                        ? null
                                        : () {
                                            FocusScope.of(context).unfocus();
                                            if (widget.teacher) {
                                              widget.onSelected(entry);
                                            } else {
                                              setState(() => pending = entry);
                                            }
                                          },
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: widget.teacher ? 14 : 18),
                                      child: Row(children: [
                                        if (widget.teacher) ...[
                                          CircleAvatar(
                                              radius: 22,
                                              backgroundColor: p.accentSubtle,
                                              child: Text(
                                                  teacherInitials(label),
                                                  style: TextStyle(
                                                      color: p.accent,
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700))),
                                          const SizedBox(width: 12),
                                        ],
                                        Expanded(
                                            child: Text(label,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: widget.teacher
                                                        ? 14
                                                        : 16,
                                                    fontWeight: FontWeight.w700,
                                                    color: isSelected
                                                        ? p.accent
                                                        : p.textPrimary))),
                                        const SizedBox(width: 8),
                                        if (isSelected)
                                          DecoratedBox(
                                              decoration: BoxDecoration(
                                                  color: p.accent,
                                                  borderRadius: BorderRadius
                                                      .circular(20)),
                                              child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      vertical: 6,
                                                      horizontal: 12),
                                                  child: Text('Выбрана',
                                                      style: TextStyle(
                                                          color: p.inverse,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 12))))
                                        else
                                          DesignIcon('arrow',
                                              size: 22, color: p.accent),
                                      ]),
                                    )),
                              ));
                        },
                      ),
                    ),
                ],
              );
            }),
          ),
          if (!widget.teacher && MediaQuery.viewInsetsOf(context).bottom == 0)
            Padding(
                padding: EdgeInsets.fromLTRB(margin, 10, margin, 16),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 56),
                      backgroundColor: p.accent,
                      foregroundColor: p.inverse,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22))),
                  onPressed: active && !widget.saving
                      ? () => widget.onSelected(selected)
                      : null,
                  child: Text(widget.saving ? 'Сохранение…' : 'Продолжить',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                )),
        ]));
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
