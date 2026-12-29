// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Noor';

  @override
  String get appNameArabic => 'نور';

  @override
  String get appTagline => 'Quran, Azkar & Duas';

  @override
  String get skipSplash => 'Skip launch animation';

  @override
  String get navHome => 'Home';

  @override
  String get navQuran => 'Quran';

  @override
  String get navSunnah => 'Sunnah';

  @override
  String get navAzkar => 'Azkar';

  @override
  String get navMore => 'More';

  @override
  String get greetingMorning => 'Good Morning';

  @override
  String get greetingAfternoon => 'Good Afternoon';

  @override
  String get greetingEvening => 'Good Evening';

  @override
  String get greetingNight => 'Peaceful Night';

  @override
  String get assalamuAlaikum => 'As-salamu Alaykum';

  @override
  String get continueReading => 'Continue Reading';

  @override
  String get resumeBtn => 'Continue';

  @override
  String get pageLabel => 'Page';

  @override
  String get juzLabel => 'Juz';

  @override
  String get hizbLabel => 'Hizb';

  @override
  String get ayahLabel => 'Ayah';

  @override
  String ayahsCount(int count) {
    return '$count Ayahs';
  }

  @override
  String pageOfTotal(int page) {
    return 'Page $page / 604';
  }

  @override
  String get dailyWird => 'Daily Wird';

  @override
  String get pagesUnit => 'pages';

  @override
  String streakDays(int count) {
    return '$count-day streak';
  }

  @override
  String get recommendedNow => 'Recommended now';

  @override
  String itemsCount(int count) {
    return '$count items';
  }

  @override
  String get startNow => 'Start';

  @override
  String get quickAccess => 'Quick Access';

  @override
  String get surahsTab => 'Surahs';

  @override
  String get juzTab => 'Juz';

  @override
  String get hizbTab => 'Hizb';

  @override
  String get bookmarksTab => 'Bookmarks';

  @override
  String get dailyReflection => 'Ayah of the Day';

  @override
  String get ayahOfTheWeek => 'Ayah of the Week';

  @override
  String get tafsirMuyassar => 'Simplified Tafsir';

  @override
  String get tafsirBtn => 'Tafsir';

  @override
  String get randomAyah => 'Random';

  @override
  String get readInMushaf => 'Read in Mushaf';

  @override
  String get tafsirBoth => 'AR + EN';

  @override
  String get tafsirSourceAr => 'Al-Tafsir Al-Muyassar — King Fahd Complex';

  @override
  String get tafsirSourceEn => 'English Tafsir — Al-Mukhtasar';

  @override
  String get copyTafsir => 'Copy Tafsir';

  @override
  String get viewTafsirSub => 'Arabic / English — 100% Offline';

  @override
  String get fridaySurahKahf => 'Friday: Surah Al-Kahf';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied to clipboard';

  @override
  String get share => 'Share';

  @override
  String get open => 'Open';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get reset => 'Reset';

  @override
  String get undo => 'Undo';

  @override
  String get quranTitle => 'The Noble Quran';

  @override
  String get viewMushaf => 'Mushaf';

  @override
  String get viewList => 'List';

  @override
  String get revelationMeccan => 'Meccan';

  @override
  String get revelationMedinan => 'Medinan';

  @override
  String get searchHint => 'Search Quran, Surahs, or Azkar...';

  @override
  String get searchTitle => 'Offline Smart Search';

  @override
  String get searchScopeAll => 'All';

  @override
  String get searchScopeQuran => 'Quran';

  @override
  String get searchScopeAzkar => 'Azkar';

  @override
  String get searchScopeSurahs => 'Surahs';

  @override
  String get searchNoResults =>
      'No matching results found — try a shorter keyword without diacritics.';

  @override
  String get recentSearches => 'Recent Searches';

  @override
  String get clearHistory => 'Clear';

  @override
  String get tajweed => 'Tajweed';

  @override
  String get tajweedLegend => 'Tajweed Color Guide';

  @override
  String get tajweedGhunnah => 'Ghunnah / Ikhfa';

  @override
  String get tajweedQalqalah => 'Qalqalah';

  @override
  String get tajweedSilent => 'Idgham / Silent';

  @override
  String get tajweedMaddLazim => 'Madd Lazim / Muttasil';

  @override
  String get tajweedMaddArid => 'Madd Munfasil / Arid';

  @override
  String get spreadTwoPage => 'Book Spread';

  @override
  String get spreadSinglePage => 'Single Page';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get bookmarked => 'Bookmarked';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String get highlight => 'Highlight';

  @override
  String get highlighted => 'Ayah highlighted';

  @override
  String get setLastRead => 'Set as Last Read';

  @override
  String get lastReadUpdated => 'Last read position updated';

  @override
  String get noBookmarks => 'No bookmarks saved yet.';

  @override
  String get noBookmarksHint =>
      'Long-press any ayah while reading to save a color-tagged bookmark.';

  @override
  String get tagAll => 'All';

  @override
  String get tagGold => 'Gold';

  @override
  String get tagEmerald => 'Emerald';

  @override
  String get tagSapphire => 'Sapphire';

  @override
  String get tagRose => 'Rose';

  @override
  String get jumpToPage => 'Jump to Page';

  @override
  String get azkarTitle => 'Azkar & Duas';

  @override
  String get duasAndRuqyahSection => 'Duas & Ruqyah';

  @override
  String get accountabilityTab => 'Accountability';

  @override
  String get azkarLibraryTab => 'Library';

  @override
  String get dailyAccountabilityTitle => 'Daily Accountability';

  @override
  String get overallProgress => 'Overall Progress';

  @override
  String pointsOfTotal(int earned, int total) {
    return '$earned / $total pts';
  }

  @override
  String get todayLabel => 'Today';

  @override
  String get resetDayConfirm => 'Reset all accountability checks for this day?';

  @override
  String get accountabilityResetDone => 'Today\'s checklist reset';

  @override
  String get openAzkarTooltip => 'View Azkar';

  @override
  String get completedAutoChecked =>
      'Azkar completed & checked off in accountability';

  @override
  String get whatToSayLabel => 'What to say';

  @override
  String get openMushafShort => 'Open Mushaf';

  @override
  String get markDoneInAccountability => 'Mark Done in Checklist';

  @override
  String get markedDoneInAccountability => 'Checked in Accountability';

  @override
  String habitsDoneOf(int done, int total) {
    return '$done / $total habits';
  }

  @override
  String get tapCardToReadHint =>
      'Tap any Azkar card to read what to say & count';

  @override
  String get tapToCount => 'Tap to count';

  @override
  String get completed => 'Completed';

  @override
  String get categoryCompleted => 'May Allah accept your remembrance';

  @override
  String completedOf(int done, int total) {
    return '$done / $total completed';
  }

  @override
  String get virtueLabel => 'Virtue';

  @override
  String get sourceLabel => 'Source';

  @override
  String get resetCategoryConfirm => 'Reset all counters in this category?';

  @override
  String get countersReset => 'Daily counters reset';

  @override
  String get tasbihTitle => 'Electronic Tasbih';

  @override
  String get lifetimeTotal => 'Lifetime Total';

  @override
  String get cycleLabel => 'Cycle';

  @override
  String get targetLabel => 'Target';

  @override
  String get targetCustom => 'Custom';

  @override
  String get addPhrase => 'Add Dhikr';

  @override
  String get editPhrase => 'Edit Dhikr';

  @override
  String get phraseLabel => 'Arabic Dhikr Text';

  @override
  String get phraseMeaning => 'English Meaning (Optional)';

  @override
  String get managePhrases => 'Manage Phrases';

  @override
  String get resetCounterConfirm => 'Reset current Tasbih count to 0?';

  @override
  String get khatmahTitle => 'Khatmah Planner';

  @override
  String get khatmahGoal => 'Completion Goal';

  @override
  String khatmahDays(int days) {
    return '$days days';
  }

  @override
  String get dailyPortion => 'Today\'s Portion';

  @override
  String pagesRange(int from, int to) {
    return 'Pages $from – $to';
  }

  @override
  String get markComplete => 'Mark Portion Complete';

  @override
  String get portionMarked => 'Portion marked complete! Keep going.';

  @override
  String get startNewKhatmah => 'Start New Khatmah';

  @override
  String get khatmahCompleted => 'MashaAllah! Khatmah Completed';

  @override
  String get khatmahHistory => 'Completed History';

  @override
  String get noKhatmahHistory => 'Your completed Khatmahs will appear here.';

  @override
  String pagesPerDay(int count) {
    return '$count pages / day';
  }

  @override
  String get moreTitle => 'More';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get dailyTools => 'Daily Tools';

  @override
  String get shortcuts => 'Shortcuts';

  @override
  String get offlineBadge => '100% Offline • Zero Ads';

  @override
  String get secLanguage => 'Language';

  @override
  String get secAppearance => 'Appearance';

  @override
  String get secReading => 'Reading Comfort';

  @override
  String get secAzkar => 'Azkar & Tasbih';

  @override
  String get secReminders => 'Offline Reminders';

  @override
  String get secDataAbout => 'About & Privacy';

  @override
  String get langArabic => 'العربية';

  @override
  String get langEnglish => 'English';

  @override
  String get themeDark => 'Midnight OLED';

  @override
  String get themeLight => 'Mushaf Cream';

  @override
  String get themeSepia => 'Warm Sepia';

  @override
  String get themeSystem => 'System Default';

  @override
  String get fontSizeLabel => 'Reading Font Size';

  @override
  String get quranFontSizeLabel => 'Quran Font Size';

  @override
  String get quranFontSizeSub =>
      'Resize Quran verses in Mushaf and Surah views';

  @override
  String get standardMushafSize => 'Standard Mushaf (100%)';

  @override
  String get fontSizeTooltip => 'Quran Font Size';

  @override
  String get arabicFontLabel => 'Arabic Font';

  @override
  String get arabicFontSub => 'Choose a familiar Arabic font for UI & Azkar';

  @override
  String get livePreviewLabel => 'Live Preview';

  @override
  String get defaultQuranView => 'Default Quran View';

  @override
  String get mushafScrollDirection => 'Mushaf Page Navigation';

  @override
  String get scrollHorizontal => 'Left / Right';

  @override
  String get scrollVertical => 'Up / Down';

  @override
  String get switchedToVertical => 'Vertical scroll (Up & Down)';

  @override
  String get switchedToHorizontal => 'Horizontal swipe (Left & Right)';

  @override
  String get keepScreenAwake => 'Keep Screen Awake';

  @override
  String get keepScreenAwakeSub => 'Prevents display timeout while reading';

  @override
  String get tajweedColors => 'Tajweed Color Coding';

  @override
  String get tajweedColorsSub => 'Highlight letter-by-letter Tajweed rules';

  @override
  String get hapticFeedback => 'Haptic Feedback';

  @override
  String get hapticFeedbackSub => 'Gentle vibration on tap and milestones';

  @override
  String get autoAdvanceZikr => 'Auto-Advance to Next Zikr';

  @override
  String get autoAdvanceZikrSub =>
      'Scroll forward smoothly when count reaches 0';

  @override
  String get autoResetDailyAzkar => 'Auto-Reset Daily Azkar';

  @override
  String get autoResetDailyAzkarSub =>
      'Reset all Azkar & Dua counters daily at midnight (Tasbih never auto-resets)';

  @override
  String get resetDailyAzkar => 'Reset Daily Counters';

  @override
  String get resetDailyAzkarSub =>
      'Reset all Azkar & Dua counters (Tasbih is not affected)';

  @override
  String get resetDailyConfirm => 'Reset all daily Azkar counters to zero?';

  @override
  String get resetTasbihManual => 'Reset Tasbih Manually';

  @override
  String get resetTasbihManualSub =>
      'Tasbih never auto-resets — tap here only to reset manually';

  @override
  String get resetTasbihTitle => 'Reset Tasbih';

  @override
  String get resetTasbihDialogBody =>
      'Tasbih never resets automatically. Choose what to reset manually:';

  @override
  String get resetCurrentDhikr => 'Reset Current Dhikr';

  @override
  String get resetAllTasbih => 'Reset All & Total';

  @override
  String get tasbihResetDone => 'Tasbih reset manually';

  @override
  String get tasbihManualOnlyNote =>
      'Tasbih never auto-resets — manual reset only';

  @override
  String get remMorning => 'Morning Azkar';

  @override
  String get remEvening => 'Evening Azkar';

  @override
  String get remSleep => 'Sleep Azkar';

  @override
  String get remDailyWird => 'Daily Quran Wird';

  @override
  String get remFridayKahf => 'Friday Surah Al-Kahf';

  @override
  String get remindersOfflineNote =>
      'Scheduled locally on your device. No internet or cloud required.';

  @override
  String get backupExport => 'Export Local JSON Backup';

  @override
  String get backupExportSub => 'Save bookmarks, Khatmah & Tasbih locally';

  @override
  String get backupImport => 'Restore Local JSON Backup';

  @override
  String get backupImportSub => 'Paste or load a Noor JSON backup file';

  @override
  String get backupSuccess => 'Backup exported successfully';

  @override
  String get restoreSuccess => 'Backup restored successfully';

  @override
  String get restoreError => 'Invalid backup JSON format';

  @override
  String get replayIntro => 'Replay Launch Calligraphy';

  @override
  String get replayIntroSub => 'Watch the animated writing of نور (ن ق ص)';

  @override
  String get attributions => 'Sources & Attributions';

  @override
  String get attributionsBody =>
      'Sources & credits used to build Noor: King Fahd Complex (qurancomplex.gov.sa) for Uthmani Mushaf text & Al-Tafsir Al-Muyassar, Quran.com, Sunnah.com, fawazahmed0/hadith-api and AhmedBaset/hadith-json for Hadith collections, MP3Quran.net and EveryAyah.com for recitations, Cairo & Saudi Holy Quran Radio and curated 24/7 streams over strict HTTPS, Hisn al-Muslim, Amgad Samir Daily Accountability (amgadsamir.com/accountability), and Flutter.';

  @override
  String get attributionsTapSub => 'Tap to view all sources, links & licenses';

  @override
  String get openSourceLicenses => 'Open-Source Package Licenses';

  @override
  String get privacyNotice => 'Privacy & Security Guarantee';

  @override
  String get privacyNoticeBody =>
      'Core Quran, Tafsir, Azkar, Accountability & bundled Hadiths work 100% offline. Internet is used strictly on-demand over HTTPS to allowlisted hosts for mp3quran.net audio, live Quran Radio, and additional cached Hadith chapters. Zero ads, zero personal data collected.';

  @override
  String get appVersion => 'Version 1.0.0';

  @override
  String get loadingData => 'Preparing offline library...';

  @override
  String get morningShort => 'Morning';

  @override
  String get eveningShort => 'Evening';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get sunnahTitle => 'Sunnah & Hadith';

  @override
  String get sunnahCollections => 'Hadith Collections';

  @override
  String get sunnahSearchHint => 'Search offline & cached hadiths...';

  @override
  String get sunnahSavedHadiths => 'Saved Hadiths';

  @override
  String get hadithOfTheDay => 'Hadith of the Day';

  @override
  String get hadithLabel => 'Hadith';

  @override
  String hadithNumberLabel(int num) {
    return 'Hadith $num';
  }

  @override
  String booksCount(int count) {
    return '$count books';
  }

  @override
  String get offlineReady => 'Offline';

  @override
  String get sunnahOfflineChapterError =>
      'This chapter requires internet once to load, then it is cached locally for offline reading.';

  @override
  String get retryBtn => 'Retry';

  @override
  String get audioTitle => 'Quran Audio & Radio';

  @override
  String get audioRecitersTab => 'Reciters';

  @override
  String get audioRadioTab => 'Quran Radio';

  @override
  String get listenCardTitle => 'Listen & Live Quran Radio';

  @override
  String get listenCardSub => 'Renowned reciters & 24/7 live Quran radio';

  @override
  String get listenToSurah => 'Listen to Surah';

  @override
  String get selectReciter => 'Select Reciter';

  @override
  String get searchReciterHint => 'Search reciter name...';

  @override
  String get searchRadioHint => 'Search radio stations...';

  @override
  String get curatedRadiosTitle => 'Curated Quran Stations';

  @override
  String get reciterRadiosTitle => '24/7 Reciter Stations';

  @override
  String get liveBadge => 'LIVE 24/7';

  @override
  String get sleepTimerTitle => 'Sleep Timer';

  @override
  String get sleepTimerOff => 'Turn Off Timer';

  @override
  String sleepTimerMin(int min) {
    return 'After $min minutes';
  }

  @override
  String get sunnahGroupNine => 'The Nine Books';

  @override
  String get sunnahGroupOther => 'Other Collections';

  @override
  String get sunnahGroupForties => 'Collections of Forty';

  @override
  String hadithsCount(int count) {
    return '$count hadiths';
  }

  @override
  String get hadithAnalysisTitle => 'Hadith Analysis & Grading';

  @override
  String get hadithReferenceLabel => 'Reference';

  @override
  String hadithInBookRef(int book, int hadith) {
    return 'Book $book, Hadith $hadith';
  }

  @override
  String get hadithInBookLabel => 'In-book ref';

  @override
  String get hadithGradeLabel => 'Grade';

  @override
  String get hadithScholarsLabel => 'Scholar Rulings';

  @override
  String get gradeAll => 'All';

  @override
  String get gradeSahih => 'Sahih';

  @override
  String get gradeHasan => 'Hasan';

  @override
  String get gradeDaif => 'Da\'if';

  @override
  String get filterChaptersHint => 'Filter chapters...';

  @override
  String get filterHadithsHint => 'Search by hadith # or keyword...';

  @override
  String get listenToAyah => 'Listen to Ayah';

  @override
  String get listenToPageAyahs => 'Listen to Page Ayahs';

  @override
  String get readingReciterLabel => 'Reading Page Reciter (Ayahs)';

  @override
  String get readingReciterSub =>
      'Default reciter for Ayah-by-Ayah playback while reading';

  @override
  String get listeningReciterLabel => 'Listening Mode Reciter (Surahs)';

  @override
  String get listeningReciterSub =>
      'Default reciter when opening Quran Audio mode';

  @override
  String get repeatAyah => 'Repeat Ayah';

  @override
  String get previousAyah => 'Previous Ayah';

  @override
  String get nextAyah => 'Next Ayah';

  @override
  String get pickAyahToPlay => 'Pick Ayah to Play';

  @override
  String get searchAyahHint => 'Search by Ayah # or word...';

  @override
  String get tapWordForMeaning =>
      'Tap any word to view its meaning (Al-Muyassar Gharib)';

  @override
  String get wordMeaningTitle => 'Word Meaning — Al-Muyassar Gharib';

  @override
  String get wordMeaningRelatedTitle => 'Related Meaning in Other Verses';

  @override
  String get wordCommonFallback =>
      'Common clear Arabic word — see the full simplified tafsir below.';

  @override
  String get flexPagesBadge => 'Flex Pages';

  @override
  String get ayahOptions => 'Ayah Options';

  @override
  String get fullTafsir => 'Full Tafsir';

  @override
  String get holdWordHint =>
      'Long-press any word for its meaning, or tap an ayah number for ayah options';

  @override
  String get downloadAndroidApk => 'Download Android App (APK)';

  @override
  String get downloadAndroidApkSub =>
      'Install Noor on Android — Quran & Azkar 100% offline';

  @override
  String get downloadApkBtn => 'Download APK';

  @override
  String get downloadGuideBtn => 'Install Guide';

  @override
  String get apkDownloadStarted =>
      'Downloading Noor Android App (Noor-v1.0.0.apk)...';

  @override
  String get autoPlayNext => 'Auto-play next';

  @override
  String get stopPlayback => 'Stop';

  @override
  String get previousStation => 'Previous Station';

  @override
  String get nextStation => 'Next Station';

  @override
  String get nowPlaying => 'Now Playing';
}
