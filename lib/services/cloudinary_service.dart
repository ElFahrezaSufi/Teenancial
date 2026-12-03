import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_constants.dart';
import 'connectivity_service.dart';

/// Dilempar ketika file gambar gagal memenuhi batasan klien (format, ukuran,
/// atau keberadaan file) sebelum dikirim ke Cloudinary.
class CloudinaryValidationException implements Exception {
  final String message;

  const CloudinaryValidationException(this.message);

  @override
  String toString() => message;
}

class CloudinaryService {
  final http.Client? _client;
  final ConnectivityService? _connectivity;
  final Duration _uploadTimeout;

  const CloudinaryService({
    http.Client? client,
    ConnectivityService? connectivity,
    Duration timeout = defaultTimeout,
  })  : _client = client,
        _connectivity = connectivity,
        _uploadTimeout = timeout;

  static const CloudinaryService instance = CloudinaryService();

  static const Duration defaultTimeout = Duration(seconds: 20);
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const double pickerMaxDimension = 1080;
  static const int pickerImageQuality = 80;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  /// Mengekstrak ekstensi file dalam huruf kecil tanpa titik (mis. `jpg`).
  /// Mengembalikan string kosong bila file tidak memiliki ekstensi yang valid.
  static String extractExtension(String filePath) {
    final normalized = filePath.trim();
    if (normalized.isEmpty) return '';
    final segments = normalized.split(RegExp(r'[/\\]'));
    final fileName = segments.isNotEmpty ? segments.last : normalized;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex >= fileName.length - 1) {
      return '';
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  /// Memvalidasi keberadaan, format, dan batas ukuran file gambar di sisi klien
  /// sebelum diunggah ke Cloudinary.
  static Future<void> validateImageFile(File imageFile) async {
    if (!await imageFile.exists()) {
      throw const CloudinaryValidationException(
        'File gambar tidak ditemukan. Silakan pilih ulang gambar.',
      );
    }

    final ext = extractExtension(imageFile.path);
    if (!allowedExtensions.contains(ext)) {
      throw const CloudinaryValidationException(
        'Format gambar tidak didukung. Gunakan file JPG, PNG, atau WEBP.',
      );
    }

    final int fileSize = await imageFile.length();
    if (fileSize <= 0) {
      throw const CloudinaryValidationException(
        'File gambar kosong atau rusak. Silakan pilih gambar lain.',
      );
    }
    if (fileSize > maxFileSizeBytes) {
      throw const CloudinaryValidationException(
        'Ukuran gambar terlalu besar (maksimal 5 MB). Pilih gambar yang lebih kecil.',
      );
    }
  }

  Future<String> uploadImage(File imageFile) async {
    await validateImageFile(imageFile);

    final connectivity = _connectivity ?? ConnectivityService.instance;
    if (connectivity.isOffline) {
      throw const OfflineException(
        'Tidak ada koneksi internet. Hubungkan ke internet untuk mengunggah gambar.',
      );
    }

    final uri = Uri.parse(AppConstants.cloudinaryUploadUrl);
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    final http.Client activeClient = _client ?? http.Client();
    final bool ownsClient = _client == null;

    try {
      final response =
          await activeClient.send(request).timeout(_uploadTimeout);
      final responseBody =
          await response.stream.bytesToString().timeout(_uploadTimeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(responseBody);
        if (decoded is Map<String, dynamic>) {
          final secureUrl = decoded['secure_url'] as String?;
          if (secureUrl != null && secureUrl.isNotEmpty) {
            return secureUrl;
          }
        }
        throw Exception(
          'Respons Cloudinary tidak memuat URL gambar yang valid.',
        );
      }

      throw Exception(
        'Gagal mengunggah gambar ke Cloudinary (kode: ${response.statusCode}).',
      );
    } on TimeoutException {
      connectivity.markOfflineFromError();
      throw const OfflineException(
        'Waktu unggah gambar habis. Periksa koneksi internetmu dan coba lagi.',
      );
    } on SocketException {
      connectivity.markOfflineFromError();
      throw const OfflineException(
        'Tidak ada koneksi internet. Hubungkan ke internet untuk mengunggah gambar.',
      );
    } finally {
      if (ownsClient) {
        activeClient.close();
      }
    }
  }
}
