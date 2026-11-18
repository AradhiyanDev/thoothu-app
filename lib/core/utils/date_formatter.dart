import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static final _dayMonth = DateFormat('d MMM');
  static final _dayMonthYear = DateFormat('d MMM yyyy');
  static final _full = DateFormat('EEEE, d MMMM yyyy');
  static final _time = DateFormat('h:mm a');
  static final _monthYear = DateFormat('MMMM yyyy');

  static String relative(DateTime date, {DateTime? now}) {
    final value = date.toLocal();
    final reference = (now ?? DateTime.now()).toLocal();
    final difference = reference.difference(value);

    if (difference.isNegative) return _dayMonth.format(value);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24 && reference.day == value.day) {
      return '${difference.inHours == 1 ? '1 hour' : '${difference.inHours} hours'} ago';
    }

    final yesterday = DateTime(
      reference.year,
      reference.month,
      reference.day,
    ).subtract(const Duration(days: 1));
    if (value.year == yesterday.year &&
        value.month == yesterday.month &&
        value.day == yesterday.day) {
      return 'Yesterday';
    }

    if (value.year == reference.year) return _dayMonth.format(value);
    return _dayMonthYear.format(value);
  }

  static String letterDate(DateTime date) {
    final value = date.toLocal();
    return '${_dayMonthYear.format(value)} · ${_time.format(value)}';
  }

  static String fullDate(DateTime date) => _full.format(date.toLocal());

  static String monthYear(DateTime date) => _monthYear.format(date.toLocal());

  static String shortDate(DateTime date) =>
      _dayMonthYear.format(date.toLocal());
}
