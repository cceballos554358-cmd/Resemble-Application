import 'package:intl/intl.dart';

class DateHelpers {
  static final DateFormat _shortDate = DateFormat('MMM dd, yyyy');
  static final DateFormat _dateTime = DateFormat('MMM dd, yyyy hh:mm a');
  static final DateFormat _timeOnly = DateFormat('hh:mm a');

  static String formatShort(DateTime date) {
    return _shortDate.format(date);
  }

  static String formatDateTime(DateTime date) {
    return _dateTime.format(date);
  }

  static String formatTime(DateTime date) {
    return _timeOnly.format(date);
  }

  static int calculateDays(DateTime start, DateTime end) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final diff = e.difference(s).inDays;
    return diff <= 0 ? 1 : diff;
  }

  /// Check whether two date ranges overlap
  static bool doDatesOverlap({
    required DateTime startA,
    required DateTime endA,
    required DateTime startB,
    required DateTime endB,
  }) {
    final sA = DateTime(startA.year, startA.month, startA.day);
    final eA = DateTime(endA.year, endA.month, endA.day);
    final sB = DateTime(startB.year, startB.month, startB.day);
    final eB = DateTime(endB.year, endB.month, endB.day);

    return sA.isBefore(eB.add(const Duration(days: 1))) &&
        eA.isAfter(sB.subtract(const Duration(days: 1)));
  }
}
