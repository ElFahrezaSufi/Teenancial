import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../config/app_constants.dart';
import '../utils/app_logger.dart';
import 'connectivity_service.dart';
import 'local_storage_service.dart';

/// Metadata rilis terbaru yang diambil dari GitHub Releases publik.
class AppReleaseInfo {
  final String version;
  final String tagName;
  final String releaseName;
  final String releaseNotes;
  final String releasePageUrl;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;

  const AppReleaseInfo({
    required this.version,
    required this.tagName,
    required this.releaseName,
    required this.releaseNotes,
    required this.releasePageUrl,
    this.apkDownloadUrl,
    this.apkSizeBytes,
  });

  /// Mengutamakan tautan unduh langsung `.apk` bila tersedia dan HTTPS valid,
  /// atau fallback ke halaman rilis GitHub.
  String get preferredOpenUrl {
    final direct = apkDownloadUrl?.trim() ?? '';
    if (direct.startsWith('https://')) return direct;
    return releasePageUrl;
  }

  String? get formattedApkSize {
    final bytes = apkSizeBytes;
    if (bytes == null || bytes <= 0) return null;
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

/// Layanan ringan untuk memeriksa pembaruan aplikasi Teenancial langsung dari
/// GitHub Releases publik tanpa memerlukan API key maupun server berbayar.
class AppUpdateService {
  static const MethodChannel _externalUrlChannel = MethodChannel(
    'com.example.teenancial/external_url',
  );
  static const Duration defaultTimeout = Duration(seconds: 8);

  final http.Client? _client;
  final ConnectivityService? _connectivity;
  final String _currentVersion;
  final Future<bool> Function(String url)? _urlOpener;
  final String? Function()? _dismissedVersionReader;
  final Future<void> Function(String version)? _dismissedVersionWriter;
  final Duration _timeout;

  bool _hasAutoCheckedThisSession = false;

  AppUpdateService({
    http.Client? client,
    ConnectivityService? connectivity,
    String? currentVersion,
    Future<bool> Function(String url)? urlOpener,
    String? Function()? dismissedVersionReader,
    Future<void> Function(String version)? dismissedVersionWriter,
    Duration timeout = defaultTimeout,
  })  : _client = client,
        _connectivity = connectivity,
        _currentVersion = currentVersion ?? AppConstants.appVersion,
        _urlOpener = urlOpener,
        _dismissedVersionReader = dismissedVersionReader,
        _dismissedVersionWriter = dismissedVersionWriter,
        _timeout = timeout;

  static final AppUpdateService instance = AppUpdateService();

  bool get hasAutoCheckedThisSession => _hasAutoCheckedThisSession;
  String get currentVersion => normalizeVersion(_currentVersion);

  /// Menghapus awalan `v`/`V` dan metadata `+build` dari string versi.
  static String normalizeVersion(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('v') || trimmed.startsWith('V')) {
      trimmed = trimmed.substring(1);
    }
    final plusIndex = trimmed.indexOf('+');
    if (plusIndex != -1) {
      trimmed = trimmed.substring(0, plusIndex);
    }
    return trimmed.trim();
  }

  /// Membandingkan dua string semver (`a` vs `b`).
  /// Mengembalikan `< 0` bila `a < b`, `0` bila sama, `> 0` bila `a > b`.
  /// Rilis stabil (`1.0.1`) dianggap lebih baru dibanding pra-rilis (`1.0.1-beta.1`).
  static int compareVersions(String a, String b) {
    final normA = normalizeVersion(a);
    final normB = normalizeVersion(b);
    if (normA == normB) return 0;

    final splitA = normA.split('-');
    final splitB = normB.split('-');
    final coreA = splitA.first.split('.');
    final coreB = splitB.first.split('.');
    final maxLen = coreA.length > coreB.length ? coreA.length : coreB.length;

    for (int i = 0; i < maxLen; i++) {
      final numA = i < coreA.length ? (int.tryParse(coreA[i]) ?? 0) : 0;
      final numB = i < coreB.length ? (int.tryParse(coreB[i]) ?? 0) : 0;
      if (numA != numB) return numA.compareTo(numB);
    }

    final hasPreA = splitA.length > 1;
    final hasPreB = splitB.length > 1;
    if (!hasPreA && hasPreB) return 1;
    if (hasPreA && !hasPreB) return -1;
    if (hasPreA && hasPreB) {
      return splitA.sublist(1).join('-').compareTo(splitB.sublist(1).join('-'));
    }
    return 0;
  }

  static bool isNewerVersion({
    required String current,
    required String latest,
  }) {
    final normLatest = normalizeVersion(latest);
    if (normLatest.isEmpty) return false;
    return compareVersions(normLatest, current) > 0;
  }

  /// Memeriksa rilis terbaru di GitHub Releases.
  /// - Pada mode otomatis (`forceCheck: false`): berjalan maksimal 1x per sesi,
  ///   diam saat offline/gagal jaringan, dan menghormati versi yang pernah
  ///   ditutup pengguna lewat "Nanti Saja".
  /// - Pada mode manual (`forceCheck: true`, `ignoreDismissed: true`): melempar
  ///   [OfflineException] atau [Exception] ramah bila gagal agar UI dapat
  ///   memberikan umpan balik jelas.
  Future<AppReleaseInfo?> checkForUpdate({
    bool ignoreDismissed = false,
    bool forceCheck = false,
  }) async {
    if (!forceCheck && _hasAutoCheckedThisSession) {
      return null;
    }

    final connectivity = _connectivity ?? ConnectivityService.instance;
    if (connectivity.isOffline) {
      if (forceCheck) {
        throw const OfflineException(
          'Tidak ada koneksi internet. Hubungkan ke internet untuk memeriksa pembaruan.',
        );
      }
      return null;
    }

    if (!forceCheck) {
      _hasAutoCheckedThisSession = true;
    }

    final http.Client activeClient = _client ?? http.Client();
    final bool ownsClient = _client == null;

    try {
      final response = await activeClient
          .get(
            Uri.parse(AppConstants.githubLatestReleaseApiUrl),
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Teenancial-Android/$currentVersion',
            },
          )
          .timeout(_timeout);

      if (response.statusCode == 404) {
        return null;
      }
      if (response.statusCode != 200) {
        AppLogger.warning(
          'AppUpdateService',
          'GitHub Releases HTTP ${response.statusCode}',
        );
        if (forceCheck) {
          throw Exception(
            'Gagal memeriksa pembaruan dari GitHub (kode: ${response.statusCode}).',
          );
        }
        return null;
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      if (decoded['draft'] == true || decoded['prerelease'] == true) {
        return null;
      }

      final rawTag = (decoded['tag_name'] as String?)?.trim() ?? '';
      final normalizedLatest = normalizeVersion(rawTag);
      if (normalizedLatest.isEmpty ||
          !isNewerVersion(current: _currentVersion, latest: normalizedLatest)) {
        return null;
      }

      final dismissed = _dismissedVersionReader != null
          ? _dismissedVersionReader()
          : LocalStorageService.instance.dismissedUpdateVersion;
      if (!ignoreDismissed &&
          dismissed != null &&
          normalizeVersion(dismissed) == normalizedLatest) {
        return null;
      }

      String? apkUrl;
      int? apkSize;
      final assets = decoded['assets'];
      if (assets is Iterable) {
        for (final asset in assets) {
          if (asset is! Map) continue;
          final assetName = (asset['name'] as String?)?.toLowerCase() ?? '';
          final downloadUrl =
              (asset['browser_download_url'] as String?)?.trim() ?? '';
          if (assetName.endsWith('.apk') && downloadUrl.startsWith('https://')) {
            apkUrl = downloadUrl;
            final rawSize = asset['size'];
            if (rawSize is num) {
              apkSize = rawSize.toInt();
            }
            break;
          }
        }
      }

      final rawHtmlUrl = (decoded['html_url'] as String?)?.trim() ?? '';
      final releasePageUrl = rawHtmlUrl.startsWith('https://')
          ? rawHtmlUrl
          : AppConstants.githubReleasesPageUrl;
      final rawName = (decoded['name'] as String?)?.trim() ?? '';
      final rawBody = (decoded['body'] as String?)?.trim() ?? '';

      return AppReleaseInfo(
        version: normalizedLatest,
        tagName: rawTag.isNotEmpty ? rawTag : 'v$normalizedLatest',
        releaseName: rawName.isNotEmpty ? rawName : 'Teenancial v$normalizedLatest',
        releaseNotes: _cleanReleaseNotes(rawBody),
        releasePageUrl: releasePageUrl,
        apkDownloadUrl: apkUrl,
        apkSizeBytes: apkSize,
      );
    } on TimeoutException {
      if (forceCheck) {
        throw const OfflineException(
          'Waktu pemeriksaan pembaruan habis. Periksa koneksi internetmu lalu coba lagi.',
        );
      }
      return null;
    } on SocketException {
      if (forceCheck) {
        throw const OfflineException(
          'Tidak ada koneksi internet. Hubungkan ke internet untuk memeriksa pembaruan.',
        );
      }
      return null;
    } catch (e, stack) {
      AppLogger.warning(
        'AppUpdateService',
        'Pemeriksaan pembaruan dilewati',
        error: e,
        stackTrace: stack,
      );
      if (forceCheck) rethrow;
      return null;
    } finally {
      if (ownsClient) {
        activeClient.close();
      }
    }
  }

  /// Menyimpan versi yang ditunda pengguna agar dialog otomatis tidak muncul
  /// berulang kali pada sesi berikutnya untuk versi yang sama.
  Future<void> dismissVersion(String version) {
    final normalized = normalizeVersion(version);
    if (_dismissedVersionWriter != null) {
      return _dismissedVersionWriter(normalized);
    }
    return LocalStorageService.instance.setDismissedUpdateVersion(normalized);
  }

  /// Membuka URL HTTPS unduhan APK atau halaman GitHub Releases di browser Android.
  Future<bool> openDownloadUrl(String url) async {
    final trimmed = url.trim();
    if (!trimmed.startsWith('https://')) return false;

    if (_urlOpener != null) {
      return _urlOpener(trimmed);
    }
    if (kIsWeb) return false;

    try {
      final opened = await _externalUrlChannel.invokeMethod<bool>(
        'openUrl',
        {'url': trimmed},
      );
      return opened ?? false;
    } catch (e, stack) {
      AppLogger.warning(
        'AppUpdateService',
        'Gagal membuka tautan pembaruan di browser',
        error: e,
        stackTrace: stack,
      );
      return false;
    }
  }

  static String _cleanReleaseNotes(String rawBody) {
    if (rawBody.isEmpty) {
      return 'Perbaikan bug dan peningkatan performa aplikasi.';
    }
    final cleanedLines = <String>[];
    for (final line in rawBody.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      // Abaikan heading boilerplate cara pemasangan di body rilis otomatis
      if (trimmed.startsWith('### Rilis Android Teenancial') ||
          trimmed.startsWith('**Cara Memasang di Android:**') ||
          trimmed.startsWith('1. Unduh file `Teenancial-') ||
          trimmed.startsWith('2. Buka file `.apk`') ||
          trimmed.startsWith('3. (Opsional) Cocokkan integritas')) {
        continue;
      }
      final plain = trimmed
          .replaceAll(RegExp(r'^#{1,6}\s*'), '')
          .replaceAll('**', '')
          .replaceAll('`', '');
      if (plain.isNotEmpty) {
        cleanedLines.add(plain);
      }
      if (cleanedLines.length >= 6) break;
    }
    if (cleanedLines.isEmpty) {
      return 'Perbaikan bug dan peningkatan performa aplikasi.';
    }
    return cleanedLines.join('\n');
  }

  @visibleForTesting
  void resetSessionForTesting() {
    _hasAutoCheckedThisSession = false;
  }
}
