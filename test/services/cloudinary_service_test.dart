import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teenancial/services/cloudinary_service.dart';
import 'package:teenancial/services/connectivity_service.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('teenancial_cloudinary_test_');
    ConnectivityService.instance.resetForTesting();
  });

  tearDown(() {
    ConnectivityService.instance.resetForTesting();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  File createTempFile(String name, {int sizeBytes = 32}) {
    final file = File('${tempDir.path}${Platform.pathSeparator}$name');
    file.writeAsBytesSync(List<int>.filled(sizeBytes, 1));
    return file;
  }

  group('CloudinaryService.extractExtension & validateImageFile', () {
    test('extractExtension menormalisasi path Windows/Unix dan huruf kapital', () {
      expect(CloudinaryService.extractExtension(r'C:\Users\foto.JPG'), 'jpg');
      expect(CloudinaryService.extractExtension('/storage/emulated/0/img.WebP'), 'webp');
      expect(CloudinaryService.extractExtension('avatar.png'), 'png');
      expect(CloudinaryService.extractExtension('tanpa_ekstensi'), '');
      expect(CloudinaryService.extractExtension('.jpg'), '');
    });

    test('validateImageFile menolak file yang tidak ditemukan', () async {
      final missing = File('${tempDir.path}${Platform.pathSeparator}hilang.jpg');
      await expectLater(
        CloudinaryService.validateImageFile(missing),
        throwsA(isA<CloudinaryValidationException>()),
      );
    });

    test('validateImageFile menolak ekstensi non-gambar', () async {
      final pdf = createTempFile('dokumen.pdf', sizeBytes: 128);
      await expectLater(
        CloudinaryService.validateImageFile(pdf),
        throwsA(
          isA<CloudinaryValidationException>().having(
            (e) => e.message,
            'message',
            contains('Format gambar tidak didukung'),
          ),
        ),
      );
    });

    test('validateImageFile menolak file kosong (0 byte)', () async {
      final empty = createTempFile('kosong.png', sizeBytes: 0);
      await expectLater(
        CloudinaryService.validateImageFile(empty),
        throwsA(
          isA<CloudinaryValidationException>().having(
            (e) => e.message,
            'message',
            contains('kosong'),
          ),
        ),
      );
    });

    test('validateImageFile menolak file melebihi batas 5 MB', () async {
      final huge = createTempFile(
        'terlalu_besar.jpg',
        sizeBytes: CloudinaryService.maxFileSizeBytes + 1,
      );
      await expectLater(
        CloudinaryService.validateImageFile(huge),
        throwsA(
          isA<CloudinaryValidationException>().having(
            (e) => e.message,
            'message',
            contains('5 MB'),
          ),
        ),
      );
    });

    test('validateImageFile menerima JPG/PNG/WEBP berukuran valid', () async {
      for (final name in ['a.jpg', 'b.jpeg', 'c.png', 'd.webp']) {
        final file = createTempFile(name, sizeBytes: 1024);
        await expectLater(CloudinaryService.validateImageFile(file), completes);
      }
    });
  });

  group('CloudinaryService.uploadImage', () {
    test('melempar OfflineException ketika perangkat offline', () async {
      final file = createTempFile('foto.jpg', sizeBytes: 128);
      ConnectivityService.instance.markOfflineFromError();

      const service = CloudinaryService();
      await expectLater(
        service.uploadImage(file),
        throwsA(isA<OfflineException>()),
      );
    });

    test('mengembalikan secure_url saat Cloudinary merespons HTTP 200', () async {
      final file = createTempFile('target.png', sizeBytes: 256);
      final mockClient = MockClient.streaming((request, bodyStream) async {
        expect(request.method, 'POST');
        await bodyStream.drain<void>();
        final body = jsonEncode({
          'secure_url': 'https://res.cloudinary.com/demo/image/upload/v1/target.png',
        });
        return http.StreamedResponse(
          Stream<List<int>>.value(utf8.encode(body)),
          200,
        );
      });

      final service = CloudinaryService(client: mockClient);
      final url = await service.uploadImage(file);
      expect(
        url,
        'https://res.cloudinary.com/demo/image/upload/v1/target.png',
      );
    });

    test('melempar Exception saat respons HTTP gagal atau tidak memuat secure_url', () async {
      final file = createTempFile('avatar.webp', sizeBytes: 128);
      final errorClient = MockClient.streaming((request, bodyStream) async {
        await bodyStream.drain<void>();
        return http.StreamedResponse(
          Stream<List<int>>.value(utf8.encode('{"error":"bad request"}')),
          400,
        );
      });

      final service = CloudinaryService(client: errorClient);
      await expectLater(
        service.uploadImage(file),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'toString',
            contains('kode: 400'),
          ),
        ),
      );
    });

    test('menandai offline dan melempar OfflineException saat timeout', () async {
      final file = createTempFile('slow.jpg', sizeBytes: 64);
      final slowClient = MockClient.streaming((request, bodyStream) async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        return http.StreamedResponse(const Stream<List<int>>.empty(), 200);
      });

      final service = CloudinaryService(
        client: slowClient,
        timeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        service.uploadImage(file),
        throwsA(isA<OfflineException>()),
      );
      expect(ConnectivityService.instance.isOffline, isTrue);
    });
  });
}
