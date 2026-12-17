/// Helper pembacaan kolom SQLite yang ketat terhadap tipe dan nullability.
library;

String requireString(Map<String, Object?> row, String column) {
  final value = row[column];
  if (value is! String) {
    throw FormatException('Kolom $column harus bertipe TEXT: $value');
  }
  return value;
}

String? optionalString(Map<String, Object?> row, String column) {
  final value = row[column];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw FormatException('Kolom $column harus bertipe TEXT atau NULL: $value');
  }
  return value;
}

int requireInt(Map<String, Object?> row, String column) {
  final value = row[column];
  if (value is int) {
    return value;
  }
  if (value is num && value == value.roundToDouble()) {
    return value.toInt();
  }
  throw FormatException('Kolom $column harus bertipe INTEGER: $value');
}

int? optionalInt(Map<String, Object?> row, String column) {
  final value = row[column];
  if (value == null) {
    return null;
  }
  return requireInt(<String, Object?>{column: value}, column);
}

double? optionalDouble(Map<String, Object?> row, String column) {
  final value = row[column];
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  throw FormatException('Kolom $column harus bertipe REAL: $value');
}

bool requireBoolFromInt(Map<String, Object?> row, String column) {
  final value = requireInt(row, column);
  if (value != 0 && value != 1) {
    throw FormatException('Kolom boolean $column harus 0 atau 1: $value');
  }
  return value == 1;
}
