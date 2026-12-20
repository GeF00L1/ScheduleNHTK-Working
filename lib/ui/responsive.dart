/// Адаптивные параметры экрана для узких телефонов, обычных смартфонов,
/// горизонтальной ориентации, складных экранов и планшетов.
library;

import 'package:material_ui/material_ui.dart';

class ScreenLayout {
  const ScreenLayout._(this.width);

  final double width;

  static ScreenLayout of(BuildContext context) =>
      ScreenLayout._(MediaQuery.sizeOf(context).width);

  /// Узкий экран (< 360dp).
  bool get isCompact => width < 360;

  /// Широкий экран: планшет, складной смартфон или альбомная ориентация (>= 600dp).
  bool get isExpanded => width >= 600;

  /// Боковая панель навигации вместо нижней (>= 700dp).
  bool get useNavigationRail => width >= 700;

  /// Развёрнутые подписи в боковой панели (>= 960dp).
  bool get extendedRail => width >= 960;

  /// Адаптивный горизонтальный отступ карточек.
  double get horizontalMargin {
    if (isCompact) return 16;
    if (isExpanded) return 24;
    return 20;
  }

  /// Число колонок для сетки групп на широких экранах.
  int get groupGridColumns {
    if (width >= 900) return 3;
    if (width >= 560) return 2;
    return 1;
  }

  static const double maxContentWidth = 820;
}

/// Центрирует содержимое и ограничивает его максимальную ширину на широких экранах.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = ScreenLayout.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
