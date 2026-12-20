import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../schedule/models.dart';

/// Стартовое расписание преподавателя хранится отдельно от профиля группы.
final startupTeacherProvider =
    AsyncNotifierProvider<StartupTeacher, TeacherRef?>(StartupTeacher.new);

class StartupTeacher extends AsyncNotifier<TeacherRef?> {
  static const _key = 'startupTeacher';
  bool _saving = false;

  @override
  Future<TeacherRef?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_key);
    if (saved == null || saved.length != 2 || saved.first.trim().isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(saved.last);
    final site = Uri.parse(AppConstants.scheduleBaseUrl);
    if (uri == null ||
        uri.scheme != site.scheme ||
        uri.host != site.host ||
        uri.port != site.port ||
        uri.userInfo.isNotEmpty ||
        uri.path.isEmpty) {
      return null;
    }
    return TeacherRef(name: saved.first, link: saved.last);
  }

  Future<bool> select(TeacherRef? teacher) async {
    if (_saving) return false;
    _saving = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = teacher == null
          ? await prefs.remove(_key)
          : await prefs.setStringList(_key, [teacher.name, teacher.link!]);
      if (!ok) throw StateError('Не удалось сохранить выбор');
      state = AsyncData(teacher);
      return true;
    } finally {
      _saving = false;
    }
  }
}
