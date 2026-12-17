/// Small readers for API responses.
extension JsonMap on Map<String, dynamic> {
  String text(String key) => this[key] as String? ?? '';

  String? optionalText(String key) => this[key] as String?;

  int number(String key) => (this[key] as num?)?.toInt() ?? 0;

  bool flag(String key) => this[key] == true;

  DateTime time(String key) =>
      DateTime.tryParse(text(key))?.toLocal() ?? DateTime(1970);

  List<Map<String, dynamic>> list(String key) =>
      (this[key] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();

  Map<String, dynamic> object(String key) =>
      this[key] as Map<String, dynamic>? ?? const {};
}

/// `YYYY-MM-DD`, the API's format for calendar dates.
String isoDay(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

/// The date at local midnight, or `null`.
DateTime? parseDay(String? value) {
  final parsed = value == null ? null : DateTime.tryParse(value);
  return parsed == null
      ? null
      : DateTime(parsed.year, parsed.month, parsed.day);
}

/// A value of [values] by its name, or [fallback].
T byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}
