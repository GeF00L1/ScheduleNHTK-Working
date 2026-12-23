import 'package:material_ui/material_ui.dart';

class DesignIcon extends StatelessWidget {
  const DesignIcon(this.name, {this.size = 24, this.color, super.key});
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/ui/$name.png',
        width: size,
        height: size,
        color: color ?? IconTheme.of(context).color,
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      );
}
