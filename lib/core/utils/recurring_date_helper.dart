import '../../models/transaction_type.dart';

class RecurringDateHelper {
  RecurringDateHelper._();

  static int daysInMonth(int year, int month) {
    final nextMonth = month == 12 ? DateTime(year + 1, 1, 1) : DateTime(year, month + 1, 1);
    return nextMonth.subtract(const Duration(days: 1)).day;
  }

  /// Advances [currentRun] by one [frequency] period while keeping
  /// [startDate]'s day-of-month as anchor (preventing month-end date drift:
  /// e.g. 31 Jan -> 28 Feb -> 31 Mar).
  static DateTime advanceDate({
    required DateTime startDate,
    required DateTime currentRun,
    required RecurringFrequency frequency,
  }) {
    final anchorDay = startDate.day;
    switch (frequency) {
      case RecurringFrequency.daily:
        return DateTime(currentRun.year, currentRun.month, currentRun.day + 1);
      case RecurringFrequency.weekly:
        return DateTime(currentRun.year, currentRun.month, currentRun.day + 7);
      case RecurringFrequency.monthly:
        final nextMonth = currentRun.month == 12 ? 1 : currentRun.month + 1;
        final nextYear = currentRun.month == 12 ? currentRun.year + 1 : currentRun.year;
        final maxDay = daysInMonth(nextYear, nextMonth);
        final day = anchorDay > maxDay ? maxDay : anchorDay;
        return DateTime(nextYear, nextMonth, day);
      case RecurringFrequency.yearly:
        final nextYear = currentRun.year + 1;
        final maxDay = daysInMonth(nextYear, startDate.month);
        final day = anchorDay > maxDay ? maxDay : anchorDay;
        return DateTime(nextYear, startDate.month, day);
    }
  }

  /// Computes all due run dates from [nextRunDate] up to [today] (inclusive)
  /// along with the updated next run date after catch-up.
  static ({List<DateTime> dueDates, DateTime newNextRunDate}) computeCatchUp({
    required DateTime startDate,
    required DateTime nextRunDate,
    required RecurringFrequency frequency,
    required DateTime today,
    int maxIterations = 366,
  }) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    var cursor = DateTime(nextRunDate.year, nextRunDate.month, nextRunDate.day);
    final dueDates = <DateTime>[];

    var count = 0;
    while (!cursor.isAfter(normalizedToday) && count < maxIterations) {
      dueDates.add(cursor);
      cursor = advanceDate(
        startDate: startDate,
        currentRun: cursor,
        frequency: frequency,
      );
      count++;
    }

    return (dueDates: dueDates, newNextRunDate: cursor);
  }
}
