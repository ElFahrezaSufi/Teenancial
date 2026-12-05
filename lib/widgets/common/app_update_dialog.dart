import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/app_constants.dart';
import '../../services/app_update_service.dart';
import '../../theme/app_colors.dart';
import 'dialog_layout.dart';

/// Menampilkan dialog pemberitahuan pembaruan aplikasi dari GitHub Releases.
Future<void> showAppUpdateDialog(
  BuildContext context,
  AppReleaseInfo info, {
  bool isAutoPrompt = false,
  AppUpdateService? service,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => AppUpdateDialog(
      info: info,
      isAutoPrompt: isAutoPrompt,
      service: service,
    ),
  );
}

class AppUpdateDialog extends StatefulWidget {
  final AppReleaseInfo info;
  final bool isAutoPrompt;
  final AppUpdateService? service;

  const AppUpdateDialog({
    super.key,
    required this.info,
    this.isAutoPrompt = false,
    this.service,
  });

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isOpening = false;

  AppUpdateService get _service => widget.service ?? AppUpdateService.instance;

  Future<void> _openUrl(String url) async {
    if (_isOpening) return;
    setState(() => _isOpening = true);

    final messenger = ScaffoldMessenger.maybeOf(context);
    final opened = await _service.openDownloadUrl(url);

    if (!mounted) return;
    setState(() => _isOpening = false);

    if (opened) {
      Navigator.of(context).pop();
      return;
    }

    await Clipboard.setData(ClipboardData(text: widget.info.releasePageUrl));
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger?.showSnackBar(
      const SnackBar(
        content: Text(
          'Gagal membuka browser. Tautan halaman rilis sudah disalin ke clipboard.',
        ),
        backgroundColor: primaryGreen,
      ),
    );
  }

  Future<void> _handleLater() async {
    if (widget.isAutoPrompt) {
      await _service.dismissVersion(widget.info.version);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final apkSize = info.formattedApkSize;
    final currentTag = 'v${AppUpdateService.normalizeVersion(AppConstants.appVersion)}';
    final hasSeparateDirectApk = info.apkDownloadUrl != null &&
        info.apkDownloadUrl != info.releasePageUrl;

    return AlertDialog(
      backgroundColor: appBarBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: appDialogInsetPadding,
      contentPadding: appDialogContentPadding,
      title: const Row(
        children: [
          Icon(
            Icons.system_update_rounded,
            color: primaryGreen,
            size: 24,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Pembaruan Tersedia',
              style: TextStyle(
                color: primaryGreen,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      content: AppDialogContent(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: primaryGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$currentTag -> ${info.tagName}',
                      style: const TextStyle(
                        color: primaryGreen,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    if (apkSize != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: primaryGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          apkSize,
                          style: const TextStyle(
                            color: primaryGreen,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Catatan Pembaruan',
                style: TextStyle(
                  color: primaryGreen,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                info.releaseNotes,
                style: TextStyle(
                  color: primaryGreen.withValues(alpha: 0.85),
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Unduh file APK lalu pasang langsung untuk memperbarui tanpa perlu uninstall aplikasi lama.',
                style: TextStyle(
                  color: primaryGreen.withValues(alpha: 0.72),
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              if (hasSeparateDirectApk) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed:
                      _isOpening ? null : () => _openUrl(info.releasePageUrl),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(
                    Icons.open_in_new_rounded,
                    size: 15,
                    color: primaryGreen,
                  ),
                  label: const Text(
                    'Lihat halaman GitHub Releases',
                    style: TextStyle(
                      color: primaryGreen,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isOpening ? null : _handleLater,
          child: Text(
            'Nanti Saja',
            style: TextStyle(
              color: primaryGreen.withValues(alpha: 0.75),
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          onPressed:
              _isOpening ? null : () => _openUrl(info.preferredOpenUrl),
          child: _isOpening
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Unduh Update',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ],
    );
  }
}
