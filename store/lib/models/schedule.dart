import 'json.dart';

class ScheduleDay {
  const ScheduleDay(this.name, this.prefix);
  final String name, prefix;
  static const all = [
    ScheduleDay('Domingo', 's'),
    ScheduleDay('Lunes', 'm'),
    ScheduleDay('Martes', 't'),
    ScheduleDay('Miércoles', 'w'),
    ScheduleDay('Jueves', 'th'),
    ScheduleDay('Viernes', 'f'),
    ScheduleDay('Sábado', 'st'),
  ];
  List<String> get fields => [
    '${prefix}_open_time',
    '${prefix}_close_time',
    'a_${prefix}_open_time',
    'a_${prefix}_close_time',
  ];
  static Json onlyTimes(Json values) => {
    for (final day in all)
      for (final key in day.fields) key: string(values[key]),
  };
  static String? validate(Json values) {
    final clock = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
    for (final day in all) {
      final f = day.fields;
      for (final index in [0, 2]) {
        final start = string(values[f[index]]),
            end = string(values[f[index + 1]]);
        if (start.isEmpty && end.isEmpty) continue;
        if (!clock.hasMatch(start) || !clock.hasMatch(end)) {
          return '${day.name}: completa la apertura y el cierre con formato HH:mm.';
        }
        if (start == end) {
          return '${day.name}: apertura y cierre deben ser diferentes.';
        }
      }
    }
    return null;
  }
}
