import 'package:flutter/foundation.dart';

/// Tingkat keparahan log terstruktur Teenancial.
enum AppLogLevel {
  info('INFO'),
  warning('WARN'),
  error('ERROR');

  final String label;
  const AppLogLevel(this.label);
}

typedef AppLogErrorSink = void Function(
  String tag,
  String message,
  Object? error,
  StackTrace? stackTrace,
);

typedef AppLogPrinter = void Function(String line);

/// Logger terstruktur terpusat dengan sanitasi PII ringan (alamat email & API key)
/// serta hook sink opsional untuk meneruskan error non-fatal ke Crashlytics.
class AppLogger {
  const AppLogger._();

  static final RegExp _emailPattern = RegExp(
    r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
  );
  static final RegExp _apiKeyPattern = RegExp(r'AIza[0-9A-Za-z_-]{20,}');

  /// Hook opsional yang dipanggil setiap kali [error] dicatat dengan
  /// `reportToSink: true` (misalnya untuk mengirim error non-fatal ke Crashlytics).
  static AppLogErrorSink? onErrorSink;

  /// Printer output yang dapat diganti pada unit test (default: [debugPrint]).
  static AppLogPrinter _printer = _defaultPrinter;

  static void _defaultPrinter(String line) {
    if (kDebugMode) {
      debugPrint(line);
    }
  }

  /// Menyamarkan alamat email dan pola Google/Gemini API key agar tidak bocor
  /// ke log konsol maupun laporan crash.
  static String sanitize(String input) {
    return input
        .replaceAll(_emailPattern, '[email]')
        .replaceAll(_apiKeyPattern, '[api-key]');
  }

  static void info(String tag, String message) {
    _emit(AppLogLevel.info, tag, message);
  }

  static void warning(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _emit(
      AppLogLevel.warning,
      tag,
      message,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void error(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
    bool reportToSink = true,
  }) {
    final safeMessage = sanitize(message);
    _emit(
      AppLogLevel.error,
      tag,
      safeMessage,
      error: error,
      stackTrace: stackTrace,
    );

    if (reportToSink && onErrorSink != null) {
      try {
        onErrorSink!(tag, safeMessage, error, stackTrace);
      } catch (_) {}
    }
  }

  static void _emit(
    AppLogLevel level,
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final safeTag = tag.trim().isEmpty ? 'App' : tag.trim();
    final safeMessage = sanitize(message);
    final buffer = StringBuffer('[Teenancial][${level.label}][$safeTag] $safeMessage');
    if (error != null) {
      buffer.write(' | error=${sanitize(error.toString())}');
    }
    if (stackTrace != null && level == AppLogLevel.error) {
      buffer.write('\n$stackTrace');
    }
    _printer(buffer.toString());
  }

  @visibleForTesting
  static void setPrinterForTesting(AppLogPrinter? printer) {
    _printer = printer ?? _defaultPrinter;
  }

  @visibleForTesting
  static void resetForTesting() {
    onErrorSink = null;
    _printer = _defaultPrinter;
  }
}
