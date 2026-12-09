/// Лаконичный набор иконок Lucide (ISC License), встроенный локально в `assets/fonts/lucide.ttf`.
/// Все константы объявлены как `static const IconData` для корректной работы tree-shaking при релизной сборке.
library;

import 'package:flutter/widgets.dart';

@staticIconProvider
abstract final class LucideIcons {
  const LucideIcons._();

  static const String _family = 'lucide';

  // Навигация и каркас
  static const IconData layoutDashboard = IconData(0xe1c1, fontFamily: _family);
  static const IconData layoutList = IconData(0xe1d9, fontFamily: _family);
  static const IconData calendar = IconData(0xe063, fontFamily: _family);
  static const IconData calendarDays = IconData(0xe2b9, fontFamily: _family);
  static const IconData calendarClock = IconData(0xe304, fontFamily: _family);
  static const IconData calendarCheck = IconData(0xe2b7, fontFamily: _family);
  static const IconData settings = IconData(0xe154, fontFamily: _family);
  static const IconData slidersHorizontal = IconData(0xe29a, fontFamily: _family);
  static const IconData panelLeft = IconData(0xe12a, fontFamily: _family);

  // Действия и стрелки
  static const IconData refreshCw = IconData(0xe145, fontFamily: _family);
  static const IconData rotateCw = IconData(0xe149, fontFamily: _family);
  static const IconData arrowLeftRight = IconData(0xe24a, fontFamily: _family);
  static const IconData chevronLeft = IconData(0xe06e, fontFamily: _family);
  static const IconData chevronRight = IconData(0xe06f, fontFamily: _family);
  static const IconData chevronDown = IconData(0xe06d, fontFamily: _family);
  static const IconData check = IconData(0xe06c, fontFamily: _family);
  static const IconData x = IconData(0xe1b2, fontFamily: _family);
  static const IconData search = IconData(0xe151, fontFamily: _family);
  static const IconData externalLink = IconData(0xe0b9, fontFamily: _family);
  static const IconData download = IconData(0xe0b2, fontFamily: _family);
  static const IconData share2 = IconData(0xe156, fontFamily: _family);

  // Расписание, занятия и таймеры
  static const IconData users = IconData(0xe1a4, fontFamily: _family);
  static const IconData user = IconData(0xe19f, fontFamily: _family);
  static const IconData graduationCap = IconData(0xe234, fontFamily: _family);
  static const IconData bookOpen = IconData(0xe05f, fontFamily: _family);
  static const IconData doorOpen = IconData(0xe3d6, fontFamily: _family);
  static const IconData mapPin = IconData(0xe111, fontFamily: _family);
  static const IconData clock = IconData(0xe087, fontFamily: _family);
  static const IconData alarmClock = IconData(0xe03a, fontFamily: _family);
  static const IconData timer = IconData(0xe1e0, fontFamily: _family);
  static const IconData hourglass = IconData(0xe296, fontFamily: _family);
  static const IconData coffee = IconData(0xe096, fontFamily: _family);
  static const IconData hash = IconData(0xe0ef, fontFamily: _family);
  static const IconData layers = IconData(0xe529, fontFamily: _family);
  static const IconData play = IconData(0xe13c, fontFamily: _family);
  static const IconData circlePlay = IconData(0xe080, fontFamily: _family);
  static const IconData circleDot = IconData(0xe345, fontFamily: _family);
  static const IconData ellipsisVertical = IconData(0xe0b7, fontFamily: _family);

  // Статусы, сеть, обновления и настройки
  static const IconData circleCheck = IconData(0xe226, fontFamily: _family);
  static const IconData shieldCheck = IconData(0xe1ff, fontFamily: _family);
  static const IconData circleAlert = IconData(0xe077, fontFamily: _family);
  static const IconData circlePlus = IconData(0xe081, fontFamily: _family);
  static const IconData circleX = IconData(0xe084, fontFamily: _family);
  static const IconData wifiOff = IconData(0xe1af, fontFamily: _family);
  static const IconData cloudCheck = IconData(0xe66e, fontFamily: _family);
  static const IconData cloudOff = IconData(0xe08d, fontFamily: _family);
  static const IconData cloudDownload = IconData(0xe089, fontFamily: _family);
  static const IconData bell = IconData(0xe059, fontFamily: _family);
  static const IconData bellOff = IconData(0xe05a, fontFamily: _family);
  static const IconData history = IconData(0xe1f5, fontFamily: _family);
  static const IconData archive = IconData(0xe041, fontFamily: _family);
  static const IconData database = IconData(0xe0ad, fontFamily: _family);
  static const IconData globe = IconData(0xe0e8, fontFamily: _family);
  static const IconData link = IconData(0xe102, fontFamily: _family);
  static const IconData info = IconData(0xe0f9, fontFamily: _family);
  static const IconData package = IconData(0xe129, fontFamily: _family);
  static const IconData packageCheck = IconData(0xe266, fontFamily: _family);
  static const IconData smartphone = IconData(0xe163, fontFamily: _family);
  static const IconData sparkles = IconData(0xe412, fontFamily: _family);
  static const IconData radar = IconData(0xe497, fontFamily: _family);
  static const IconData sun = IconData(0xe178, fontFamily: _family);
  static const IconData moon = IconData(0xe11e, fontFamily: _family);
  static const IconData monitor = IconData(0xe11d, fontFamily: _family);
}
