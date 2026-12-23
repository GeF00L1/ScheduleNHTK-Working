import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import 'design_icon.dart';

class PageHeading extends StatelessWidget {
  const PageHeading(
      {required this.caption,
      required this.title,
      this.action,
      this.onCaption,
      super.key});
  final String caption;
  final String title;
  final Widget? action;
  final VoidCallback? onCaption;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    final text =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: p.textSecondary, fontSize: 13, height: 1.4)),
      const SizedBox(height: 5),
      FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(title,
              maxLines: 1,
              style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 30,
                  height: 1.32))),
    ]);
    return Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 16),
        child: Row(children: [
          Expanded(
              child: onCaption == null
                  ? text
                  : InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: onCaption,
                      child: text)),
          if (action != null) ...[const SizedBox(width: 6), action!],
        ]));
  }
}

class RoundAction extends StatelessWidget {
  const RoundAction(
      {required this.label, required this.onPressed, this.icon, super.key});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = LinearPalette.of(context);
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: p.surface,
        foregroundColor: p.accent,
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
      ),
      icon: icon == null
          ? RotatedBox(
              quarterTurns: 2,
              child: DesignIcon('arrow', size: 21, color: p.textPrimary))
          : Icon(icon, size: 21),
    );
  }
}

String teacherInitials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty)
    .take(2)
    .map((p) => p.characters.first.toUpperCase())
    .join();
