import 'package:amaia/services/reminders/reminder.dart';

abstract final class ReminderFormat {
  static const Map<String, String> shortDays = {
    'lun': 'Lun',
    'mar': 'Mar',
    'mie': 'Mié',
    'jue': 'Jue',
    'vie': 'Vie',
    'sab': 'Sáb',
    'dom': 'Dom',
  };

  static const Map<String, String> longDays = {
    'lun': 'Lunes',
    'mar': 'Martes',
    'mie': 'Miércoles',
    'jue': 'Jueves',
    'vie': 'Viernes',
    'sab': 'Sábado',
    'dom': 'Domingo',
  };

  static const List<String> _months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static const List<String> _weekdays = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];

  static String frequency(List<String> days) {
    final sorted = ReminderDays.sorted(days);
    if (sorted.length == ReminderDays.all.length) return 'Todos los días';
    if (_sameDays(sorted, const ['lun', 'mar', 'mie', 'jue', 'vie'])) {
      return 'De lunes a viernes';
    }
    if (_sameDays(sorted, const ['sab', 'dom'])) return 'Sábados y domingos';
    return joinWithY(sorted.map((day) => shortDays[day] ?? day).toList());
  }

  static String longFrequency(List<String> days) {
    final sorted = ReminderDays.sorted(days);
    if (sorted.length == ReminderDays.all.length) return 'Todos los días';
    return 'Los ${joinWithY(sorted.map((day) => (longDays[day] ?? day).toLowerCase()).toList())}';
  }

  static String longDate(DateTime date) =>
      '${capitalize(_weekdays[date.weekday - 1])} ${date.day} de ${_months[date.month - 1]}'
      '${date.year == DateTime.now().year ? '' : ' de ${date.year}'}';

  static String isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}';

  static String time(int hour, int minute) => '${_two(hour)}:${_two(minute)}';

  static String moment(DateTime date) =>
      '${longDate(date)} · ${time(date.hour, date.minute)}';

  static String schedule(Reminder reminder) {
    final date = reminder.dateTime;
    if (reminder.isOneTime && date != null) {
      return '${longDate(date)} · ${reminder.time}';
    }
    return '${reminder.time} · ${frequency(reminder.days)}';
  }

  static String joinWithY(List<String> items) {
    if (items.length < 2) return items.join();
    return '${items.sublist(0, items.length - 1).join(', ')} y ${items.last}';
  }

  static String capitalize(String text) =>
      text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

  static bool _sameDays(List<String> a, List<String> b) =>
      a.length == b.length && a.every(b.contains);

  static String _two(int value) => value.toString().padLeft(2, '0');
}
