library;

DateTime? parseApiDate(Object? value) {
  if (value is DateTime) return DateTime(value.year, value.month, value.day);
  if (value is! String || value.trim().isEmpty) return null;

  final input = value.trim();
  final isoDate = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[Tt ].*)?$',
  ).firstMatch(input);
  if (isoDate != null) {
    final date = _validDate(
      int.parse(isoDate.group(1)!),
      int.parse(isoDate.group(2)!),
      int.parse(isoDate.group(3)!),
    );
    if (date == null) return null;
    if (input.length > 10 && DateTime.tryParse(input) == null) return null;
    return date;
  }

  final dayFirstDate = RegExp(
    r'^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$',
  ).firstMatch(input);
  if (dayFirstDate != null) {
    return _validDate(
      int.parse(dayFirstDate.group(3)!),
      int.parse(dayFirstDate.group(2)!),
      int.parse(dayFirstDate.group(1)!),
    );
  }

  final yearFirstDate = RegExp(
    r'^(\d{4})[./](\d{1,2})[./](\d{1,2})$',
  ).firstMatch(input);
  if (yearFirstDate != null) {
    return _validDate(
      int.parse(yearFirstDate.group(1)!),
      int.parse(yearFirstDate.group(2)!),
      int.parse(yearFirstDate.group(3)!),
    );
  }

  final timestamp = DateTime.tryParse(input);
  return timestamp == null
      ? null
      : DateTime(timestamp.year, timestamp.month, timestamp.day);
}

DateTime? _validDate(int year, int month, int day) {
  if (month < 1 || month > 12 || day < 1) return null;
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
}
