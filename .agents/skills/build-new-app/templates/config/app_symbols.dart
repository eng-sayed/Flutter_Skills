part of 'config_imports.dart';

/// Locale-independent glyphs (not translatable text), kept out of lang.json
/// because the strings generator rejects keys whose English part is a symbol.
abstract final class AppSymbols {
  static const String noValue = '—';
  static const String plus = '+';
  static const String slash = '/';
  static const String checkMark = '✓';
  static const String percent = '%';
  static const String rankPrefix = '#';
}
