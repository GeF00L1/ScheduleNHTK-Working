/// Базовые UI-компоненты в визуальном языке Linear:
/// минималистичные контейнеры, компактные бейджи, сегментные переключатели,
/// элегантные выпадающие меню, компактные тумблеры и строгие диалоговые окна.
library;

import 'package:material_ui/material_ui.dart';

import '../lucide_icons.dart';
import '../theme.dart';

/// Минималистичная карточка/контейнер с тонкой малоконтрастной границей,
/// малым скруглением (8px) и быстрой реакцией на нажатие (120ms) без градиентов и теней.
class LinearSurface extends StatefulWidget {
  const LinearSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.margin,
    this.onTap,
    this.elevated = false,
    this.borderColor,
    this.leftStripeColor,
    this.radius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final bool elevated;
  final Color? borderColor;
  final Color? leftStripeColor;
  final double? radius;

  @override
  State<LinearSurface> createState() => _LinearSurfaceState();
}

class _LinearSurfaceState extends State<LinearSurface> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final radius = widget.radius ?? AppTheme.radiusOf(context);
    final interactive = widget.onTap != null;
    final baseColor = widget.elevated ? p.elevatedSurface : p.surface;
    final bgColor = interactive && (_pressed || _hovered)
        ? p.hoverSurface
        : baseColor;
    final effectiveBorder = widget.borderColor ??
        (interactive && _hovered ? p.borderStrong : p.borderSubtle);

    Widget content = Padding(padding: widget.padding, child: widget.child);
    if (widget.leftStripeColor != null) {
      content = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 2.5,
              decoration: BoxDecoration(
                color: widget.leftStripeColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(radius),
                  bottomLeft: Radius.circular(radius),
                ),
              ),
            ),
            Expanded(child: content),
          ],
        ),
      );
    }

    Widget box = AnimatedContainer(
      duration: AppTheme.fastDuration,
      curve: Curves.easeOut,
      margin: widget.margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: effectiveBorder, width: 1),
      ),
      child: content,
    );

    if (!interactive) return box;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: box,
      ),
    );
  }
}

/// Компактный минималистичный бейдж (4–5px скругление, тонкая обводка).
class LinearBadge extends StatelessWidget {
  const LinearBadge({
    super.key,
    required this.label,
    this.icon,
    this.dotColor,
    this.foregroundColor,
    this.backgroundColor,
    this.borderColor,
    this.tabularFigures = false,
  });

  final String label;
  final IconData? icon;
  final Color? dotColor;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool tabularFigures;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final fg = foregroundColor ?? p.textSecondary;
    final bg = backgroundColor ?? p.elevatedSurface;
    final border = borderColor ?? p.borderSubtle;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w500,
                    fontFeatures: tabularFigures
                        ? const [FontFeature.tabularFigures()]
                        : null,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Элемент компактного сегментного переключателя.
class LinearSegment<T> {
  const LinearSegment({
    required this.value,
    required this.label,
    this.icon,
    this.tooltip,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? tooltip;
}

/// Компактный сегментный переключатель с плавным 120ms состоянием.
class LinearSegmentedControl<T> extends StatelessWidget {
  const LinearSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.iconOnly = false,
  });

  final List<LinearSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);

    return Container(
      height: 30,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: p.borderSubtle, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final seg in segments)
            _SegmentButton<T>(
              segment: seg,
              active: seg.value == selected,
              iconOnly: iconOnly,
              onTap: () => onChanged(seg.value),
            ),
        ],
      ),
    );
  }
}

class _SegmentButton<T> extends StatelessWidget {
  const _SegmentButton({
    required this.segment,
    required this.active,
    required this.iconOnly,
    required this.onTap,
  });

  final LinearSegment<T> segment;
  final bool active;
  final bool iconOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final fg = active ? p.textPrimary : p.textSecondary;

    Widget inner = AnimatedContainer(
      duration: AppTheme.fastDuration,
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(horizontal: iconOnly ? 8 : 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? p.elevatedSurface : Colors.transparent,
        borderRadius: BorderRadius.circular(4.5),
        border: active
            ? Border.all(color: p.borderStrong, width: 1)
            : Border.all(color: Colors.transparent, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (segment.icon != null) ...[
            Icon(segment.icon, size: 13.5, color: fg),
            if (!iconOnly) const SizedBox(width: 5),
          ],
          if (!iconOnly)
            Text(
              segment.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
            ),
        ],
      ),
    );

    if (segment.tooltip != null) {
      inner = Tooltip(message: segment.tooltip!, child: inner);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: inner,
    );
  }
}

/// Элемент выпадающего меню Linear.
class LinearMenuOption<T> {
  const LinearMenuOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
}

/// Элегантное выпадающее меню в стиле Linear (`#1C1D1F` elevated surface, тонкая обводка, галочка активного пункта).
class LinearDropdown<T> extends StatelessWidget {
  const LinearDropdown({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<LinearMenuOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final current = options.firstWhere(
      (o) => o.value == value,
      orElse: () => options.first,
    );

    return PopupMenuButton<T>(
      initialValue: value,
      tooltip: '',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      color: p.elevatedSurface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: p.borderStrong, width: 1),
      ),
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final opt in options)
          PopupMenuItem<T>(
            value: opt.value,
            height: opt.subtitle != null ? 44 : 34,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (opt.icon != null) ...[
                  Icon(
                    opt.icon,
                    size: 14,
                    color: opt.value == value ? p.accent : p.textSecondary,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        opt.label,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                              fontWeight: opt.value == value
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: p.textPrimary,
                            ),
                      ),
                      if (opt.subtitle != null)
                        Text(
                          opt.subtitle!,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: p.textSecondary,
                                  ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 14,
                  child: opt.value == value
                      ? Icon(LucideIcons.check, size: 14, color: p.accent)
                      : null,
                ),
              ],
            ),
          ),
      ],
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: p.elevatedSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: p.borderSubtle, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                current.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            const SizedBox(width: 5),
            Icon(LucideIcons.chevronDown, size: 13, color: p.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Компактный тумблер в стиле Linear (`34x20`, анимация 120ms, акцент `#5E6AD2`).
class LinearSwitch extends StatelessWidget {
  const LinearSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final enabled = onChanged != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: AnimatedContainer(
          duration: AppTheme.fastDuration,
          curve: Curves.easeOut,
          width: 34,
          height: 20,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: value ? p.accent : p.elevatedSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: value ? p.accent : p.borderStrong,
              width: 1,
            ),
          ),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: Color(0xFFF7F8F8),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Открывает минималистичное диалоговое окно в стиле Linear с плавной анимацией 130ms.
Future<T?> showLinearDialog<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required Widget child,
  List<Widget>? actions,
  double maxWidth = 460,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    transitionDuration: const Duration(milliseconds: 130),
    pageBuilder: (context, _, __) {
      final p = LinearPalette.of(context);
      return SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 24,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Material(
                color: p.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: p.borderStrong, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  if (subtitle != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitle,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: p.textSecondary),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Закрыть',
                              icon: const Icon(LucideIcons.x, size: 15),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: p.divider),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: child,
                      ),
                      if (actions != null && actions.isNotEmpty) ...[
                        Divider(height: 1, color: p.divider),
                        Container(
                          color: p.background.withValues(alpha: 0.45),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 8,
                            children: actions,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, anim, _, dialogChild) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
          child: dialogChild,
        ),
      );
    },
  );
}
