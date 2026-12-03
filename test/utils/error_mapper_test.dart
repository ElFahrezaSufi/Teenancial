import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teenancial/config/gemini_config.dart';
import 'package:teenancial/services/cloudinary_service.dart';
import 'package:teenancial/services/connectivity_service.dart';
import 'package:teenancial/utils/error_mapper.dart';

void main() {
  group('ErrorMapper', () {
    test(
      'menyeragamkan user-not-found, wrong-password, dan invalid-credential (anti-enumerasi)',
      () {
        final msgNotFound = ErrorMapper.message(
          FirebaseAuthException(code: 'user-not-found'),
        );
        final msgWrongPass = ErrorMapper.message(
          FirebaseAuthException(code: 'wrong-password'),
        );
        final msgInvalidCred = ErrorMapper.message(
          FirebaseAuthException(code: 'invalid-credential'),
        );

        expect(msgNotFound, 'Email atau password salah. Silakan periksa kembali.');
        expect(msgWrongPass, msgNotFound);
        expect(msgInvalidCred, msgNotFound);
      },
    );

    test('memetakan kode FirebaseAuth, Firestore, Offline, Timeout, Gemini, dan Cloudinary', () {
      expect(
        ErrorMapper.message(FirebaseAuthException(code: 'invalid-email')),
        'Format email tidak valid.',
      );
      expect(
        ErrorMapper.message(FirebaseAuthException(code: 'too-many-requests')),
        contains('Terlalu banyak percobaan'),
      );
      expect(
        ErrorMapper.message(
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
        ),
        contains('tidak memiliki izin'),
      );
      expect(
        ErrorMapper.message(const OfflineException('Sedang offline.')),
        'Sedang offline.',
      );
      expect(
        ErrorMapper.message(TimeoutException('timeout')),
        contains('Koneksi internet lambat'),
      );
      expect(
        ErrorMapper.message(
          const GeminiApiException(GeminiErrorType.rateLimited, 'Kuota penuh.'),
        ),
        'Kuota penuh.',
      );
      expect(
        ErrorMapper.message(
          const CloudinaryValidationException('Ukuran gambar terlalu besar.'),
        ),
        'Ukuran gambar terlalu besar.',
      );
    });
  });
}
