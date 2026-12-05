import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teenancial/services/app_update_service.dart';
import 'package:teenancial/services/connectivity_service.dart';
import 'package:teenancial/widgets/common/app_update_dialog.dart';

void main() {
  setUp(() {
    ConnectivityService.instance.resetForTesting();
  });

  tearDown(() {
    ConnectivityService.instance.resetForTesting();
  });

  group('AppUpdateService semver comparison', () {
    test('compareVersions dan isNewerVersion membandingkan semver secara akurat', () {
      expect(AppUpdateService.normalizeVersion('v1.0.1+5'), '1.0.1');
      expect(
        AppUpdateService.isNewerVersion(current: '1.0.0', latest: 'v1.0.1'),
        isTrue,
      );
      expect(
        AppUpdateService.isNewerVersion(current: '1.0.9', latest: '1.1.0'),
        isTrue,
      );
      expect(
        AppUpdateService.isNewerVersion(current: '1.0.1', latest: 'v1.0.1'),
        isFalse,
      );
      expect(
        AppUpdateService.isNewerVersion(current: '1.2.0', latest: '1.1.9'),
        isFalse,
      );
      expect(
        AppUpdateService.isNewerVersion(
          current: '1.0.1-beta.1',
          latest: '1.0.1',
        ),
        isTrue,
      );
    });
  });

  group('AppUpdateService.checkForUpdate & openDownloadUrl', () {
    String sampleReleaseJson({
      String tagName = 'v1.1.0',
      bool draft = false,
      bool prerelease = false,
      String body =
          '### Rilis Android Teenancial v1.1.0\n**Cara Memasang di Android:**\n1. Unduh file `Teenancial-v1.1.0.apk`\n- Perbaikan peringatan jatuh tempo\n- Seragamkan ikon piutang',
    }) {
      return jsonEncode({
        'tag_name': tagName,
        'name': 'Teenancial $tagName',
        'draft': draft,
        'prerelease': prerelease,
        'html_url':
            'https://github.com/ElFahrezaSufi/Teenancial/releases/tag/$tagName',
        'body': body,
        'assets': [
          {
            'name': 'SHA256SUMS.txt',
            'size': 92,
            'browser_download_url':
                'https://github.com/ElFahrezaSufi/Teenancial/releases/download/$tagName/SHA256SUMS.txt',
          },
          {
            'name': 'Teenancial-$tagName.apk',
            'size': 77280000,
            'browser_download_url':
                'https://github.com/ElFahrezaSufi/Teenancial/releases/download/$tagName/Teenancial-$tagName.apk',
          },
        ],
      });
    }

    test('mengembalikan AppReleaseInfo + link APK langsung bila ada versi lebih baru', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'api.github.com');
        return http.Response(sampleReleaseJson(tagName: 'v1.1.0'), 200);
      });

      final service = AppUpdateService(
        client: client,
        currentVersion: '1.0.1',
        dismissedVersionReader: () => null,
      );

      final info = await service.checkForUpdate();
      expect(info, isNotNull);
      expect(info!.version, '1.1.0');
      expect(info.tagName, 'v1.1.0');
      expect(
        info.preferredOpenUrl,
        'https://github.com/ElFahrezaSufi/Teenancial/releases/download/v1.1.0/Teenancial-v1.1.0.apk',
      );
      expect(info.formattedApkSize, '73.7 MB');
      expect(info.releaseNotes, contains('Perbaikan peringatan jatuh tempo'));
      expect(info.releaseNotes, isNot(contains('Cara Memasang di Android')));

      // Mode auto-check hanya berjalan sekali per sesi
      final secondAutoCheck = await service.checkForUpdate();
      expect(secondAutoCheck, isNull);
    });

    test('menghormati dismissedVersion saat auto-check tetapi tetap tampil saat cek manual', () async {
      final client = MockClient((_) async {
        return http.Response(sampleReleaseJson(tagName: 'v1.1.0'), 200);
      });

      final service = AppUpdateService(
        client: client,
        currentVersion: '1.0.1',
        dismissedVersionReader: () => '1.1.0',
      );

      expect(await service.checkForUpdate(), isNull);

      final manual = await service.checkForUpdate(
        ignoreDismissed: true,
        forceCheck: true,
      );
      expect(manual?.version, '1.1.0');
    });

    test('mengabaikan prerelease/draft dan diam saat offline pada auto-check', () async {
      final preClient = MockClient((_) async {
        return http.Response(
          sampleReleaseJson(tagName: 'v1.2.0', prerelease: true),
          200,
        );
      });
      final preService = AppUpdateService(
        client: preClient,
        currentVersion: '1.0.1',
        dismissedVersionReader: () => null,
      );
      expect(await preService.checkForUpdate(), isNull);

      ConnectivityService.instance.markOfflineFromError();
      final offlineService = AppUpdateService(
        client: preClient,
        currentVersion: '1.0.1',
      );
      expect(await offlineService.checkForUpdate(), isNull);
      await expectLater(
        offlineService.checkForUpdate(forceCheck: true),
        throwsA(isA<OfflineException>()),
      );
    });

    test('openDownloadUrl menolak URL non-HTTPS dan meneruskan HTTPS valid', () async {
      String? openedUrl;
      final service = AppUpdateService(
        urlOpener: (url) async {
          openedUrl = url;
          return true;
        },
      );

      expect(await service.openDownloadUrl('http://insecure.example.com'), isFalse);
      expect(await service.openDownloadUrl('file:///etc/passwd'), isFalse);
      expect(
        await service.openDownloadUrl(
          'https://github.com/ElFahrezaSufi/Teenancial/releases',
        ),
        isTrue,
      );
      expect(openedUrl, 'https://github.com/ElFahrezaSufi/Teenancial/releases');
    });
  });

  group('AppUpdateDialog Widget Test', () {
    testWidgets(
      'merender info versi, bebas overflow di 320x640 font 1.25x, dan memanggil openDownloadUrl / dismissVersion',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        String? dismissed;
        String? opened;
        final service = AppUpdateService(
          urlOpener: (url) async {
            opened = url;
            return true;
          },
          dismissedVersionWriter: (v) async => dismissed = v,
        );

        const release = AppReleaseInfo(
          version: '1.1.0',
          tagName: 'v1.1.0',
          releaseName: 'Teenancial v1.1.0',
          releaseNotes: '- Perbaikan peringatan jatuh tempo hari ini\n- Ikon piutang seragam',
          releasePageUrl:
              'https://github.com/ElFahrezaSufi/Teenancial/releases/tag/v1.1.0',
          apkDownloadUrl:
              'https://github.com/ElFahrezaSufi/Teenancial/releases/download/v1.1.0/Teenancial-v1.1.0.apk',
          apkSizeBytes: 77280000,
        );

        // 1. Uji Nanti Saja menyimpan versi yang ditunda
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.25),
            ),
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => showAppUpdateDialog(
                      context,
                      release,
                      isAutoPrompt: true,
                      service: service,
                    ),
                    child: const Text('Buka Dialog'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Dialog'));
        await tester.pumpAndSettle();

        expect(find.text('Pembaruan Tersedia'), findsOneWidget);
        expect(find.textContaining('v1.1.0'), findsOneWidget);
        expect(find.text('73.7 MB'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Nanti Saja'));
        await tester.pumpAndSettle();
        expect(dismissed, '1.1.0');

        // 2. Uji tombol Unduh Update membuka tautan APK langsung
        await tester.tap(find.text('Buka Dialog'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Unduh Update'));
        await tester.pumpAndSettle();
        expect(opened, release.apkDownloadUrl);
      },
    );
  });
}
