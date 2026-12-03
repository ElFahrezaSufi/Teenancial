import 'package:flutter_test/flutter_test.dart';
import 'package:teenancial/utils/app_logger.dart';

void main() {
  tearDown(() {
    AppLogger.resetForTesting();
  });

  group('AppLogger', () {
    test('sanitize menyamarkan alamat email dan pola Google/Gemini API key', () {
      const raw =
          'Gagal masuk untuk pengguna budi.santoso@gmail.com dengan key AIzaSyAbCdEfGhIjKlMnOpQrStUvWxYz12345';
      final sanitized = AppLogger.sanitize(raw);

      expect(sanitized, isNot(contains('budi.santoso@gmail.com')));
      expect(sanitized, isNot(contains('AIzaSyAbCdEfGhIjKlMnOpQrStUvWxYz12345')));
      expect(sanitized, contains('[email]'));
      expect(sanitized, contains('[api-key]'));
    });

    test('info, warning, dan error memformat tag & level secara konsisten', () {
      final lines = <String>[];
      AppLogger.setPrinterForTesting(lines.add);

      AppLogger.info('GeminiService', 'HTTP 200 (15ms)');
      AppLogger.warning(
        'NotificationService',
        'Izin belum aktif',
        error: Exception('denied'),
      );
      AppLogger.error(
        'AuthRepository',
        'Gagal verifikasi akun siswa@school.id',
        error: StateError('invalid'),
      );

      expect(lines.length, 3);
      expect(lines[0], '[Teenancial][INFO][GeminiService] HTTP 200 (15ms)');
      expect(
        lines[1],
        contains('[Teenancial][WARN][NotificationService] Izin belum aktif'),
      );
      expect(
        lines[2],
        contains('[Teenancial][ERROR][AuthRepository] Gagal verifikasi akun [email]'),
      );
    });

    test('onErrorSink hanya dipanggil saat reportToSink bernilai true', () {
      final captured = <String>[];
      AppLogger.setPrinterForTesting((_) {});
      AppLogger.onErrorSink = (tag, message, error, stackTrace) {
        captured.add('$tag:$message');
      };

      AppLogger.error(
        'Bootstrap',
        'Gagal init untuk user@example.com',
        reportToSink: true,
      );
      AppLogger.error(
        'FlutterError',
        'Sudah dikirim fatal secara terpisah',
        reportToSink: false,
      );

      expect(captured, ['Bootstrap:Gagal init untuk [email]']);
    });

    test('exception di dalam onErrorSink tidak memicu crash pada pemanggil', () {
      AppLogger.setPrinterForTesting((_) {});
      AppLogger.onErrorSink = (_, __, ___, ____) {
        throw StateError('sink broken');
      };

      expect(
        () => AppLogger.error('TestTag', 'Tetap aman'),
        returnsNormally,
      );
    });
  });
}
