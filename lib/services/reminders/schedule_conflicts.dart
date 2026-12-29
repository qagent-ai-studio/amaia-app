import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/video_calls/video_call.dart';
import 'package:flutter/foundation.dart';

const Duration videoCallMargin = Duration(minutes: 30);

class ScheduleConflict {
  const ScheduleConflict.reminder(Reminder this.reminder) : videoCall = null;

  const ScheduleConflict.videoCall(VideoCall this.videoCall) : reminder = null;

  final Reminder? reminder;
  final VideoCall? videoCall;

  String get title => reminder?.title ?? videoCall!.title;

  int get minuteOfDay {
    final item = reminder;
    if (item != null) return _minuteOfDay(item.time);
    final start = videoCall!.localStart;
    return start.hour * 60 + start.minute;
  }
}

bool hasSameSchedule(Reminder a, Reminder b) =>
    a.kind == b.kind &&
    a.date == b.date &&
    a.time == b.time &&
    listEquals(ReminderDays.sorted(a.days), ReminderDays.sorted(b.days));

List<ScheduleConflict> findScheduleConflicts({
  required Reminder draft,
  required Iterable<Reminder> reminders,
  required Iterable<VideoCall> videoCalls,
  required DateTime now,
}) {
  if (draft.state != ReminderState.activo) return const [];
  return [
    for (final reminder in reminders)
      if (_counts(draft, reminder) && _remindersMatch(draft, reminder, now))
        ScheduleConflict.reminder(reminder),
    for (final call in videoCalls)
      if (_callMatches(draft, call, now)) ScheduleConflict.videoCall(call),
  ]..sort((a, b) {
      final byTime = a.minuteOfDay.compareTo(b.minuteOfDay);
      return byTime != 0 ? byTime : a.title.compareTo(b.title);
    });
}

bool _counts(Reminder draft, Reminder other) =>
    other.uuid != draft.uuid &&
    other.state == ReminderState.activo &&
    other.sync != ReminderSync.rejected &&
    !(draft.category == ReminderCategory.medicamento &&
        other.category == ReminderCategory.medicamento);

bool _remindersMatch(Reminder a, Reminder b, DateTime now) {
  if (a.time != b.time) return false;
  if (!a.isOneTime && !b.isOneTime) return a.days.any(b.days.contains);
  final oneTime = a.isOneTime ? a : b;
  final other = a.isOneTime ? b : a;
  final date = oneTime.dateTime;
  if (date == null || !date.isAfter(now)) return false;
  return other.isOneTime
      ? other.date == oneTime.date
      : other.days.contains(_day(date));
}

bool _callMatches(Reminder draft, VideoCall call, DateTime now) {
  final start = call.localStart;
  if (!start.isAfter(now)) return false;
  return _occurrencesNear(draft, start).any((occurrence) =>
      occurrence.isAfter(now) &&
      occurrence.difference(start).abs() < videoCallMargin);
}

Iterable<DateTime> _occurrencesNear(Reminder reminder, DateTime moment) {
  if (reminder.isOneTime) {
    final date = reminder.dateTime;
    return date == null ? const [] : [date];
  }
  final minutes = _minuteOfDay(reminder.time);
  return [
    for (final offset in const [-1, 0, 1])
      DateTime(moment.year, moment.month, moment.day + offset, minutes ~/ 60,
          minutes % 60),
  ].where((occurrence) => reminder.days.contains(_day(occurrence)));
}

String _day(DateTime date) => ReminderDays.all[date.weekday - 1];

int _minuteOfDay(String time) {
  final parts = time.split(':');
  final hour = int.tryParse(parts.first) ?? 0;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return hour * 60 + minute;
}
