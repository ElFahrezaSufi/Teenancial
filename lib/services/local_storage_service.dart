import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_constants.dart';

class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  SharedPreferences? _prefs;
  final ValueNotifier<bool> onboardingListenable = ValueNotifier<bool>(false);

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    onboardingListenable.value = hasSeenGetStarted;
  }

  bool get hasSeenGetStarted =>
      _prefs?.getBool(AppConstants.prefHasSeenGetStarted) ?? false;

  Future<void> setHasSeenGetStarted(bool value) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefHasSeenGetStarted, value);
    if (onboardingListenable.value != value) {
      onboardingListenable.value = value;
    }
  }

  int get riwayatFilterIndex {
    final raw = _prefs?.getInt(AppConstants.prefRiwayatFilterIndex) ?? 0;
    return raw.clamp(0, 2);
  }

  Future<void> setRiwayatFilterIndex(int index) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.prefRiwayatFilterIndex, index.clamp(0, 2));
  }

  bool get dailyReminderEnabled =>
      _prefs?.getBool(AppConstants.prefDailyReminderEnabled) ?? true;

  Future<void> setDailyReminderEnabled(bool value) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefDailyReminderEnabled, value);
  }

  String? get dailyMissionLastRemindedDate =>
      _prefs?.getString(AppConstants.prefDailyMissionLastRemindedDate);

  Future<void> setDailyMissionLastRemindedDate(String? dateKey) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    if (dateKey == null) {
      await prefs.remove(AppConstants.prefDailyMissionLastRemindedDate);
    } else {
      await prefs.setString(
        AppConstants.prefDailyMissionLastRemindedDate,
        dateKey,
      );
    }
  }

  String? get dailyMissionArmedDate =>
      _prefs?.getString(AppConstants.prefDailyMissionArmedDate);

  Future<void> setDailyMissionArmedDate(String? dateKey) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    if (dateKey == null) {
      await prefs.remove(AppConstants.prefDailyMissionArmedDate);
    } else {
      await prefs.setString(AppConstants.prefDailyMissionArmedDate, dateKey);
    }
  }

  bool isInitialBalanceOnboardingDoneLocal(String uid) {
    if (uid.trim().isEmpty) return false;
    return _prefs?.getBool(
          '${AppConstants.prefInitialBalanceOnboardingPrefix}$uid',
        ) ??
        false;
  }

  Future<void> setInitialBalanceOnboardingDoneLocal(
    String uid,
    bool value,
  ) async {
    if (uid.trim().isEmpty) return;
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await prefs.setBool(
        '${AppConstants.prefInitialBalanceOnboardingPrefix}$uid',
        value,
      );
    } catch (_) {}
  }

  bool isInitialBalanceOnboardingPendingSync(String uid) {
    if (uid.trim().isEmpty) return false;
    return _prefs?.getBool(
          '${AppConstants.prefInitialBalanceOnboardingPendingSyncPrefix}$uid',
        ) ??
        false;
  }

  Future<void> setInitialBalanceOnboardingPendingSync(
    String uid,
    bool value,
  ) async {
    if (uid.trim().isEmpty) return;
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      final key =
          '${AppConstants.prefInitialBalanceOnboardingPendingSyncPrefix}$uid';
      if (value) {
        await prefs.setBool(key, true);
      } else {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  String? get dismissedUpdateVersion =>
      _prefs?.getString(AppConstants.prefDismissedUpdateVersion);

  Future<void> setDismissedUpdateVersion(String? version) async {
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      if (version == null || version.trim().isEmpty) {
        await prefs.remove(AppConstants.prefDismissedUpdateVersion);
      } else {
        await prefs.setString(
          AppConstants.prefDismissedUpdateVersion,
          version.trim(),
        );
      }
    } catch (_) {}
  }
}
