class AppConstants {
  AppConstants._();

  // App Version (disuntikkan otomatis oleh CI/CD dari tag rilis via --dart-define)
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  // GitHub Releases Update Checker
  static const String githubOwner = 'ElFahrezaSufi';
  static const String githubRepo = 'Teenancial';
  static const String githubLatestReleaseApiUrl =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';
  static const String githubReleasesPageUrl =
      'https://github.com/$githubOwner/$githubRepo/releases';

  // Cloudinary Configuration
  static const String cloudinaryCloudName = 'vsgjbngi';
  static const String cloudinaryUploadPreset = 'Teenancial';
  static const String cloudinaryUploadUrl =
      'https://api.cloudinary.com/v1_1/$cloudinaryCloudName/image/upload';

  // SharedPreferences Keys
  static const String prefHasSeenGetStarted = 'has_seen_get_started';
  static const String prefRiwayatFilterIndex = 'riwayat_filter_index';
  static const String prefDailyReminderEnabled = 'daily_reminder_enabled';
  static const String prefDailyMissionLastRemindedDate =
      'daily_mission_last_reminded_date';
  static const String prefDailyMissionArmedDate = 'daily_mission_armed_date';
  static const String prefInitialBalanceOnboardingPrefix =
      'initial_balance_onboarding_done_';
  static const String prefInitialBalanceOnboardingPendingSyncPrefix =
      'initial_balance_onboarding_pending_sync_';
  static const String prefDismissedUpdateVersion = 'dismissed_update_version';

  // Firestore Collection Names
  static const String usersCollection = 'users';
  static const String walletsSubcollection = 'wallets';
  static const String transactionsSubcollection = 'transactions';
  static const String contactsSubcollection = 'contacts';
  static const String targetsSubcollection = 'targets';
  static const String categoriesSubcollection = 'categories';
  static const String recurringSubcollection = 'recurring';
  static const String chatSessionsSubcollection = 'chat_sessions';
  static const String chatMessagesSubcollection = 'messages';
  static const String belajarLevelsCollection = 'belajar_levels';
  static const String belajarModulesCollection = 'belajar_modules';

  // Default Wallet for New Accounts
  static const String defaultNewWalletId = 'd1';
  static const String defaultNewWalletName = 'Dompet Tunai';
  static const double defaultNewWalletBalance = 0.0;
}
