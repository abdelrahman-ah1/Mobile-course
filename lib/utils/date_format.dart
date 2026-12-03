import 'package:material_ui/material_ui.dart';

/// A short, friendly label for a due date: "Today", "Tomorrow", "Yesterday",
/// "Dec 5", or "Dec 5, 2027" for other years.
String formatDueDate(BuildContext context, DateTime date) {
  final now = DateTime.now();
  // Compare calendar days in UTC so daylight-saving changes cannot skew the
  // difference.
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

  switch (days) {
    case 0:
      return 'Today';
    case 1:
      return 'Tomorrow';
    case -1:
      return 'Yesterday';
  }

  final localizations = MaterialLocalizations.of(context);
  return date.year == now.year
      ? localizations.formatShortMonthDay(date)
      : localizations.formatShortDate(date);
}
