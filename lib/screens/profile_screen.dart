import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../config/app_routes.dart';
import '../data/feen_catalog.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/contact_provider.dart';
import '../providers/mission_provider.dart';
import '../providers/user_provider.dart';
import '../routes/app_router.dart';
import '../services/app_update_service.dart';
import '../services/cloudinary_service.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import '../utils/error_mapper.dart';
import '../widgets/common/app_update_dialog.dart';
import '../widgets/common/custom_app_bar.dart';
import '../widgets/common/custom_card.dart';
import '../widgets/common/dialog_layout.dart';
import '../widgets/common/user_avatar_with_frame.dart';
import '../widgets/feen/feen_avatar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isDeletingAccount = false;
  bool _isTogglingReminder = false;
  bool _hasOsNotificationPermission = true;
  bool _dailyReminder = LocalStorageService.instance.dailyReminderEnabled;

  File? _pendingImageFile;
  bool _removeExistingImage = false;
  String? _syncedUid;

  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  String? _selectedOccupation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dailyReminder = LocalStorageService.instance.dailyReminderEnabled;
    _fullNameController = TextEditingController(text: 'Memuat...');
    _emailController = TextEditingController(text: 'Memuat...');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userProvider = context.read<UserProvider>();
      if (userProvider.profile == null && !userProvider.isLoading) {
        userProvider.loadProfile();
      }
      _syncNotificationPermissionState();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fullNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncNotificationPermissionState();
    }
  }

  Future<void> _syncNotificationPermissionState() async {
    final osAllowed =
        await NotificationService.instance.areNotificationsEnabled();
    if (!mounted) return;
    final localEnabled = LocalStorageService.instance.dailyReminderEnabled;
    final effective = localEnabled && osAllowed;
    if (_dailyReminder != effective ||
        _hasOsNotificationPermission != osAllowed) {
      setState(() {
        _hasOsNotificationPermission = osAllowed;
        _dailyReminder = effective;
      });
    }
  }

  Future<void> _handleToggleDailyReminder(bool val) async {
    if (_isTogglingReminder) return;
    setState(() {
      _isTogglingReminder = true;
      _dailyReminder = val;
    });

    try {
      final effectiveEnabled =
          await NotificationService.instance.setRemindersEnabled(val);
      final osAllowed =
          await NotificationService.instance.areNotificationsEnabled();
      if (!mounted) return;

      setState(() {
        _dailyReminder = effectiveEnabled;
        _hasOsNotificationPermission = osAllowed;
      });

      if (val && !effectiveEnabled) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Izin notifikasi belum aktif di perangkat ini. Aktifkan notifikasi Teenancial di Pengaturan HP agar pengingat bisa berjalan.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isTogglingReminder = false);
      }
    }
  }

  void _setControllerTextIfChanged(
    TextEditingController controller,
    String nextText,
  ) {
    if (controller.text != nextText) {
      controller.text = nextText;
    }
  }

  void _syncControllersFromProfile(UserModel? profile) {
    if (_isEditing) return;

    if (profile == null) {
      if (_syncedUid != null) {
        _syncedUid = null;
        _setControllerTextIfChanged(_fullNameController, 'Memuat...');
        _setControllerTextIfChanged(_emailController, 'Memuat...');
        _selectedOccupation = null;
      }
      return;
    }

    _syncedUid = profile.uid;
    final nextName = profile.name.isNotEmpty ? profile.name : 'Pengguna';
    _setControllerTextIfChanged(_fullNameController, nextName);
    _setControllerTextIfChanged(_emailController, profile.email);
    final rawOccupation = profile.occupationStatus?.trim();
    _selectedOccupation = (rawOccupation != null &&
            UserModel.occupationOptions.contains(rawOccupation))
        ? rawOccupation
        : null;
  }

  void _startEditing() {
    final userProvider = context.read<UserProvider>();
    final profile = userProvider.profile;
    if (userProvider.isLoading && profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data profil sedang dimuat, tunggu sebentar...'),
          backgroundColor: primaryGreen,
        ),
      );
      return;
    }

    setState(() {
      if (profile != null) {
        _setControllerTextIfChanged(_fullNameController, profile.name);
        _setControllerTextIfChanged(_emailController, profile.email);
        final rawOccupation = profile.occupationStatus?.trim();
        _selectedOccupation = (rawOccupation != null &&
                UserModel.occupationOptions.contains(rawOccupation))
            ? rawOccupation
            : null;
      } else if (_fullNameController.text == 'Memuat...') {
        _setControllerTextIfChanged(_fullNameController, '');
      }
      _isEditing = true;
      _pendingImageFile = null;
      _removeExistingImage = false;
    });
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;

    final trimmedName = _fullNameController.text.trim();

    if (trimmedName.isEmpty || trimmedName == 'Memuat...') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama lengkap tidak boleh kosong.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await context.read<UserProvider>().saveProfile(
            name: trimmedName,
            newImageFile: _pendingImageFile,
            removeImage: _removeExistingImage && _pendingImageFile == null,
            occupationStatus: _selectedOccupation,
            updateOccupationStatus: true,
          );

      if (!mounted) return;

      setState(() {
        _pendingImageFile = null;
        _removeExistingImage = false;
        _isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui!'),
          backgroundColor: primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal memperbarui profil: ${ErrorMapper.message(e)}',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _changeProfilePicture() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: CloudinaryService.pickerMaxDimension,
        maxHeight: CloudinaryService.pickerMaxDimension,
        imageQuality: CloudinaryService.pickerImageQuality,
      );
      if (!mounted) return;
      if (image != null) {
        final pickedFile = File(image.path);
        await CloudinaryService.validateImageFile(pickedFile);
        if (!mounted) return;
        setState(() {
          _pendingImageFile = pickedFile;
          _removeExistingImage = false;
        });
      }
    } on CloudinaryValidationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      debugPrint('Gagal mengambil gambar: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Terjadi kesalahan saat membuka galeri.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _handleLogout() async {
    if (_isSaving || _isDeletingAccount) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appBarBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Keluar Akun',
          style: TextStyle(
            color: primaryGreen,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Apakah kamu yakin ingin keluar dari akun ini?',
          style: TextStyle(
            color: primaryGreen.withValues(alpha: 0.85),
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Batal',
              style: TextStyle(
                color: primaryGreen.withValues(alpha: 0.7),
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Keluar',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _isSaving = true);
    _pendingImageFile = null;
    _removeExistingImage = false;

    try {
      await LocalStorageService.instance.setHasSeenGetStarted(true);
      if (!mounted) return;
      await context.read<AuthProvider>().logout();
      if (mounted) {
        context.go(AppRoutes.login);
      }
      rootScaffoldMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Berhasil keluar dari akun.'),
            backgroundColor: primaryGreen,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal keluar akun: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<String?> _promptPasswordForReauth() async {
    String typedPassword = '';
    bool obscure = true;
    String? errorText;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: appBarBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: appDialogInsetPadding,
          contentPadding: appDialogContentPadding,
          title: const Text(
            'Verifikasi Password',
            style: TextStyle(
              color: primaryGreen,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          content: AppDialogContent(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demi keamanan, masukkan password akunmu untuk mengonfirmasi penghapusan permanen.',
                  style: TextStyle(
                    color: primaryGreen.withValues(alpha: 0.85),
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  obscureText: obscure,
                  autofocus: true,
                  onChanged: (val) {
                    typedPassword = val;
                    if (errorText != null && val.trim().isNotEmpty) {
                      setDialogState(() => errorText = null);
                    }
                  },
                  style: const TextStyle(
                    color: primaryGreen,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Masukkan password akunmu',
                    errorText: errorText,
                    errorMaxLines: 3,
                    filled: true,
                    fillColor: scaffoldBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: primaryGreen),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure ? Icons.visibility_off : Icons.visibility,
                        color: primaryGreen,
                        size: 18,
                      ),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: Text(
                'Batal',
                style: TextStyle(
                  color: primaryGreen.withValues(alpha: 0.7),
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              onPressed: () {
                if (typedPassword.trim().isEmpty) {
                  setDialogState(
                    () => errorText = 'Password wajib diisi',
                  );
                  return;
                }
                Navigator.of(ctx).pop(typedPassword.trim());
              },
              child: const Text(
                'Hapus Permanen',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return result;
  }

  Future<void> _handleDeleteAccount() async {
    if (_isSaving || _isDeletingAccount) return;

    final authProvider = context.read<AuthProvider>();
    final isGoogleUser = authProvider.isGoogleSignInUser;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appBarBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Akun Permanen?',
          style: TextStyle(
            color: Colors.redAccent,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        content: Text(
          isGoogleUser
              ? 'Semua data profil, dompet, transaksi, target menabung, dan progres Feen akan dihapus secara permanen dan tidak bisa dikembalikan.\n\nKamu akan diminta memverifikasi ulang melalui akun Google-mu untuk mengonfirmasi.'
              : 'Semua data profil, dompet, transaksi, target menabung, dan progres Feen akan dihapus secara permanen dan tidak bisa dikembalikan.',
          style: TextStyle(
            color: primaryGreen.withValues(alpha: 0.85),
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Batal',
              style: TextStyle(
                color: primaryGreen.withValues(alpha: 0.7),
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              isGoogleUser ? 'Ya, Hapus' : 'Lanjutkan',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    String? password;
    if (!isGoogleUser) {
      password = await _promptPasswordForReauth();
      if (password == null || password.isEmpty || !mounted) {
        return;
      }
    }

    setState(() => _isDeletingAccount = true);

    try {
      await LocalStorageService.instance.setHasSeenGetStarted(true);
      if (!mounted) return;
      await authProvider.deleteAccount(password: password);

      if (mounted) {
        context.go(AppRoutes.login);
      }
      rootScaffoldMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              '✅ Akun beserta seluruh data kamu telah berhasil dihapus secara permanen.',
            ),
            backgroundColor: primaryGreen,
            duration: Duration(seconds: 4),
          ),
        );
    } on ReauthCanceledException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Verifikasi akun Google dibatalkan. Akun tidak dihapus.',
            ),
            backgroundColor: primaryGreen,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menghapus akun: ${ErrorMapper.message(e)}',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isDeletingAccount = false);
      }
    }
  }

  void _handleBackButton() {
    if (_isEditing) {
      final profile = context.read<UserProvider>().profile;
      setState(() {
        _pendingImageFile = null;
        _removeExistingImage = false;
        _isEditing = false;
        _syncControllersFromProfile(profile);
      });
      return;
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _showAboutDialog() {
    bool isCheckingUpdate = false;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: appBarBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          insetPadding: appDialogInsetPadding,
          contentPadding: appDialogContentPadding,
          title: const Text(
            'Tentang Aplikasi',
            style: TextStyle(
              color: primaryGreen,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          content: AppDialogContent(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Teenancial adalah aplikasi pencatat keuangan harian, target menabung, edukasi literasi finansial, dan asisten AI Tanya Feen.\n\nVersi ${AppConstants.appVersion}',
                  style: TextStyle(
                    color: primaryGreen.withValues(alpha: 0.85),
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: isCheckingUpdate
                      ? null
                      : () async {
                          setDialogState(() => isCheckingUpdate = true);
                          try {
                            final release = await AppUpdateService.instance
                                .checkForUpdate(
                              ignoreDismissed: true,
                              forceCheck: true,
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            if (release != null) {
                              await showAppUpdateDialog(
                                context,
                                release,
                                isAutoPrompt: false,
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Aplikasi sudah menggunakan versi terbaru (v${AppConstants.appVersion}).',
                                  ),
                                  backgroundColor: primaryGreen,
                                ),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setDialogState(() => isCheckingUpdate = false);
                            }
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ErrorMapper.message(
                                    e,
                                    fallback:
                                        'Gagal memeriksa pembaruan. Coba lagi nanti.',
                                  ),
                                ),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryGreen,
                    side: const BorderSide(color: primaryGreen, width: 1.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  icon: isCheckingUpdate
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: primaryGreen,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.system_update_rounded, size: 18),
                  label: Text(
                    isCheckingUpdate
                        ? 'Memeriksa pembaruan...'
                        : 'Cek Pembaruan',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isCheckingUpdate
                  ? null
                  : () {
                      Navigator.of(ctx).pop();
                      _showPrivacyPolicyDialog();
                    },
              child: const Text(
                'Kebijakan Privasi',
                style: TextStyle(
                  color: primaryGreen,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              onPressed:
                  isCheckingUpdate ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyPolicyDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appBarBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: appDialogInsetPadding,
        contentPadding: appDialogContentPadding,
        title: const Text(
          'Kebijakan Privasi',
          style: TextStyle(
            color: primaryGreen,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        content: AppDialogContent(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. Data yang Disimpan',
                  style: TextStyle(
                    color: primaryGreen,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Teenancial menyimpan nama, email, foto profil opsional, status pendidikan/pekerjaan opsional, serta catatan keuangan pribadimu (dompet, transaksi, pinjaman, target, kontak, kategori, jadwal berulang, progres belajar, misi/XP, dan riwayat chat Tanya Feen) secara privat di Cloud Firestore milik akunmu.',
                  style: TextStyle(
                    color: primaryGreen.withValues(alpha: 0.85),
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '2. Penggunaan Layanan Pihak Ketiga',
                  style: TextStyle(
                    color: primaryGreen,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Foto profil dan gambar target diunggah melalui Cloudinary dalam ukuran terkompresi. Fitur Tanya Feen memproses pertanyaan lewat Google Gemini API hanya menggunakan ringkasan konteks keuangan tanpa mengirim email atau UID akun. Laporan crash teknis anonim pada versi rilis digunakan melalui Firebase Crashlytics untuk perbaikan bug.',
                  style: TextStyle(
                    color: primaryGreen.withValues(alpha: 0.85),
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '3. Kendali & Hapus Akun Permanen',
                  style: TextStyle(
                    color: primaryGreen,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kamu memiliki kendali penuh atas datamu dan dapat menghapus akun beserta seluruh data Firestore terkait secara permanen kapan saja melalui menu Hapus Akun di halaman Akun.',
                  style: TextStyle(
                    color: primaryGreen.withValues(alpha: 0.85),
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  ImageProvider? _getAvatarImage(String? remoteUrl) {
    if (_pendingImageFile != null) {
      return FileImage(_pendingImageFile!);
    }
    if (!_removeExistingImage && remoteUrl != null && remoteUrl.isNotEmpty) {
      return CachedNetworkImageProvider(remoteUrl);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final missionProvider = context.watch<MissionProvider>();
    _syncControllersFromProfile(userProvider.profile);

    final remoteImageUrl = userProvider.profileImageUrl;
    final avatarImage = _getAvatarImage(remoteImageUrl);
    final bool hasDisplayedPhoto = _pendingImageFile != null ||
        (!_removeExistingImage &&
            remoteImageUrl != null &&
            remoteImageUrl.isNotEmpty);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: CustomAppBar(
        title: _isEditing ? 'Edit Profil' : 'Akun',
        backIcon: _isEditing ? Icons.close : Icons.arrow_back_ios,
        onBack: _handleBackButton,
        trailing: _isEditing
            ? Padding(
                padding: const EdgeInsets.only(right: 20.0),
                child: GestureDetector(
                  onTap: _isSaving ? null : _saveProfile,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: primaryGreen,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Simpan',
                          style: TextStyle(
                            color: primaryGreen,
                            fontSize: 15,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              )
            : null,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: scaffoldBg,
            child: Opacity(
              opacity: 0.4,
              child: Image.asset(
                'assets/images/bg_curve.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              child: _isEditing
                  ? _buildEditProfileForm(avatarImage, hasDisplayedPhoto)
                  : _buildAccountHub(
                      userProvider,
                      missionProvider,
                      avatarImage,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountHub(
    UserProvider userProvider,
    MissionProvider missionProvider,
    ImageProvider? avatarImage,
  ) {
    final profile = userProvider.profile;
    final displayName = (profile != null && profile.name.isNotEmpty)
        ? profile.name
        : 'Pengguna';
    final displayEmail =
        (profile != null && profile.email.isNotEmpty) ? profile.email : '-';
    final claimableCount = missionProvider.claimableCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (profile == null && userProvider.errorMessage != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1EC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE07A5F), width: 1.5),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFD9534F),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    userProvider.errorMessage!,
                    style: const TextStyle(
                      color: darkGreen,
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: userProvider.isLoading
                      ? null
                      : () => context.read<UserProvider>().loadProfile(),
                  style: TextButton.styleFrom(
                    foregroundColor: primaryGreen,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Coba Lagi',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        // 1. Kotak Profil Utama
        CustomCard(
          backgroundColor: cardBg,
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  UserAvatarWithFrame(
                    avatarImage: avatarImage,
                    frameId: userProvider.feenEquipped[FeenSlot.frame.name],
                    size: userProvider.feenEquipped[FeenSlot.frame.name] != null
                        ? 86
                        : 70,
                    placeholderIconSize: 36,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: primaryGreen,
                            fontSize: 17,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: primaryGreen.withValues(alpha: 0.75),
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: inputBg,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: primaryGreen, width: 1),
                          ),
                          child: Text(
                            'Level ${userProvider.level}  |  ${userProvider.xpIntoLevel}/${userProvider.xpNeededForNext} XP',
                            style: const TextStyle(
                              color: primaryGreen,
                              fontSize: 11,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _startEditing,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text(
                    'Edit Profil',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryGreen,
                    backgroundColor: inputBg,
                    side: const BorderSide(color: primaryGreen, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 2. Kotak Maskot & Misi
        const _SectionLabel(title: 'Maskot & Gamifikasi'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => context.push(AppRoutes.feenWardrobe),
          child: CustomCard(
            borderRadius: 20,
            backgroundColor: inputBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                FeenAvatar(
                  level: userProvider.level,
                  equipped: userProvider.feenEquipped,
                  size: 48,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lemari Feen',
                        style: TextStyle(
                          color: primaryGreen,
                          fontSize: 15,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Ganti aksesoris Feen & bingkai profil',
                        style: TextStyle(
                          color: primaryGreen,
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: primaryGreen,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => context.push(AppRoutes.misi),
          child: CustomCard(
            borderRadius: 20,
            backgroundColor: inputBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: primaryGreen, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFDAB62C),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Misi & XP',
                        style: TextStyle(
                          color: primaryGreen,
                          fontSize: 15,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Klaim hadiah XP harian, mingguan & bulanan',
                        style: TextStyle(
                          color: primaryGreen,
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (claimableCount > 0) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDAB62C),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: primaryGreen, width: 1),
                    ),
                    child: Text(
                      '$claimableCount',
                      style: const TextStyle(
                        color: primaryGreen,
                        fontSize: 11,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                const Icon(
                  Icons.arrow_forward_ios,
                  color: primaryGreen,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 3. Kotak Informasi & Pengaturan Akun
        const _SectionLabel(title: 'Informasi & Pengaturan'),
        const SizedBox(height: 8),
        CustomCard(
          backgroundColor: cardBg,
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Builder(
                builder: (context) {
                  final contactProvider =
                      Provider.of<ContactProvider?>(context);
                  final contactCount = contactProvider?.contacts.length ?? 0;
                  return _AccountMenuTile(
                    icon: Icons.contacts_outlined,
                    title: 'Daftar Kontak',
                    subtitle: 'Kelola teman untuk transfer & pinjaman',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (contactCount > 0) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: primaryGreen.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              '$contactCount',
                              style: const TextStyle(
                                color: primaryGreen,
                                fontSize: 11,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Icon(
                          Icons.chevron_right_rounded,
                          color: primaryGreen.withValues(alpha: 0.7),
                          size: 22,
                        ),
                      ],
                    ),
                    onTap: () => context.push(AppRoutes.kontak),
                  );
                },
              ),
              Divider(
                height: 1,
                indent: 60,
                endIndent: 16,
                color: primaryGreen.withValues(alpha: 0.15),
              ),
              _AccountMenuTile(
                icon: Icons.notifications_none_rounded,
                title: 'Pengingat Harian',
                subtitle: _hasOsNotificationPermission
                    ? 'Notifikasi catat transaksi & pinjaman'
                    : 'Izin notifikasi perangkat nonaktif. Aktifkan untuk menerima pengingat',
                trailing: Switch(
                  value: _dailyReminder,
                  activeTrackColor: primaryGreen,
                  onChanged:
                      _isTogglingReminder ? null : _handleToggleDailyReminder,
                ),
              ),
              Divider(
                height: 1,
                indent: 60,
                endIndent: 16,
                color: primaryGreen.withValues(alpha: 0.15),
              ),
              if (context.select<AuthProvider, bool>(
                (auth) => auth.isEmailPasswordUser,
              )) ...[
                _AccountMenuTile(
                  icon: Icons.lock_reset_rounded,
                  title: 'Ganti Password',
                  subtitle: 'Ubah password akunmu',
                  onTap: () => context.push(AppRoutes.gantiPassword),
                ),
                Divider(
                  height: 1,
                  indent: 60,
                  endIndent: 16,
                  color: primaryGreen.withValues(alpha: 0.15),
                ),
              ],
              _AccountMenuTile(
                icon: Icons.info_outline_rounded,
                title: 'Tentang Aplikasi',
                subtitle: 'Versi aplikasi & informasi pengembang',
                onTap: _showAboutDialog,
              ),
              Divider(
                height: 1,
                indent: 60,
                endIndent: 16,
                color: primaryGreen.withValues(alpha: 0.15),
              ),
              _AccountMenuTile(
                icon: Icons.delete_forever_outlined,
                title: 'Hapus Akun',
                subtitle: 'Hapus permanen akun anda',
                isDestructive: true,
                trailing: _isDeletingAccount
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.redAccent,
                          strokeWidth: 2,
                        ),
                      )
                    : null,
                onTap: _isDeletingAccount ? null : _handleDeleteAccount,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // 4. Tombol Keluar
        GestureDetector(
          onTap: (_isSaving || _isDeletingAccount) ? null : _handleLogout,
          child: CustomCard(
            borderRadius: 100,
            backgroundColor: primaryGreen,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: _isSaving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: inputBg,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Keluar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditProfileForm(
    ImageProvider? avatarImage,
    bool hasDisplayedPhoto,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              UserAvatarWithFrame(
                avatarImage: avatarImage,
                frameId: null,
                size: 100,
                placeholderIconSize: 60,
              ),
              GestureDetector(
                onTap: hasDisplayedPhoto
                    ? () => setState(() {
                          _pendingImageFile = null;
                          _removeExistingImage = true;
                        })
                    : _changeProfilePicture,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: hasDisplayedPhoto
                        ? Colors.redAccent
                        : const Color(0xFFDAB62C),
                    shape: BoxShape.circle,
                    border: Border.all(color: scaffoldBg, width: 3),
                  ),
                  child: Icon(
                    hasDisplayedPhoto ? Icons.delete_outline : Icons.camera_alt,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        _EditableProfileField(
          label: 'Nama Lengkap',
          controller: _fullNameController,
          isEditing: true,
        ),
        _buildOccupationDropdown(),
        _EditableProfileField(
          label: 'Email',
          controller: _emailController,
          isEditing: false,
          keyboardType: TextInputType.emailAddress,
        ),
      ],
    );
  }

  Widget _buildOccupationDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status Pendidikan / Pekerjaan (Opsional)',
            style: TextStyle(
              color: primaryGreen,
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Membantu Tanya Feen memberi contoh dan saran keuangan yang sesuai dengan aktivitasmu.',
            style: TextStyle(
              color: primaryGreen.withValues(alpha: 0.7),
              fontSize: 11,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          CustomCard(
            padding: EdgeInsets.zero,
            backgroundColor: inputBg,
            child: DropdownButtonFormField<String?>(
              key: ValueKey<String?>(_selectedOccupation),
              initialValue: _selectedOccupation,
              isExpanded: true,
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Belum diisi'),
                ),
                ...UserModel.occupationOptions.map(
                  (option) => DropdownMenuItem<String?>(
                    value: option,
                    child: Text(option),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _selectedOccupation = value);
              },
              style: const TextStyle(
                color: primaryGreen,
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              icon: const Icon(
                Icons.arrow_drop_down,
                color: primaryGreen,
              ),
              dropdownColor: appBarBg,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: primaryGreen,
          fontSize: 13,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AccountMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool isDestructive;

  const _AccountMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = isDestructive ? Colors.redAccent : primaryGreen;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDestructive
                    ? Colors.redAccent.withValues(alpha: 0.1)
                    : inputBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: accentColor.withValues(alpha: 0.7),
                      fontSize: 11,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios,
                  color: accentColor.withValues(alpha: 0.6),
                  size: 14,
                ),
          ],
        ),
      ),
    );
  }
}

class _EditableProfileField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isEditing;
  final TextInputType? keyboardType;

  const _EditableProfileField({
    required this.label,
    required this.controller,
    required this.isEditing,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          CustomCard(
            padding: EdgeInsets.zero,
            backgroundColor: isEditing ? inputBg : scaffoldBg,
            child: TextFormField(
              controller: controller,
              enabled: isEditing,
              keyboardType: keyboardType,
              style: TextStyle(
                color: isEditing
                    ? primaryGreen
                    : primaryGreen.withValues(alpha: 0.7),
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
