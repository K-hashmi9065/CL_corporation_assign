import 'package:equatable/equatable.dart';

class DoseSchedule extends Equatable {
  final DateTime time;
  final String dose;
  final int notificationId;

  const DoseSchedule({
    required this.time,
    required this.dose,
    required this.notificationId,
  });

  @override
  List<Object?> get props => [time, dose, notificationId];
}

class Medicine extends Equatable {
  final String id;
  final String name;
  final List<DoseSchedule> schedules;

  const Medicine({
    required this.id,
    required this.name,
    required this.schedules,
  });

  @override
  List<Object?> get props => [id, name, schedules];

  /// Helper to get the next upcoming schedule relative to [currentTime]
  /// If all schedules for the day are passed, returns the first schedule (for tomorrow)
  DoseSchedule getNextSchedule({DateTime? currentTime}) {
    if (schedules.isEmpty) {
      throw Exception('Medicine has no schedules');
    }

    final now = currentTime ?? DateTime.now();
    final sortedSchedules = List<DoseSchedule>.from(schedules)
      ..sort((a, b) {
        int aMinutes = a.time.hour * 60 + a.time.minute;
        int bMinutes = b.time.hour * 60 + b.time.minute;
        return aMinutes.compareTo(bMinutes);
      });

    for (var schedule in sortedSchedules) {
      final scheduleTime = DateTime(
        now.year,
        now.month,
        now.day,
        schedule.time.hour,
        schedule.time.minute,
      );
      if (scheduleTime.isAfter(now)) {
        return schedule;
      }
    }

    // If no future schedule today, return the first one (earliest in day)
    return sortedSchedules.first;
  }
}
