import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Noor'**
  String get appName;

  /// No description provided for @appNameArabic.
  ///
  /// In en, this message translates to:
  /// **'نور'**
  String get appNameArabic;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Quran, Azkar & Duas'**
  String get appTagline;

  /// No description provided for @skipSplash.
  ///
  /// In en, this message translates to:
  /// **'Skip launch animation'**
  String get skipSplash;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get navQuran;

  /// No description provided for @navSunnah.
  ///
  /// In en, this message translates to:
  /// **'Sunnah'**
  String get navSunnah;

  /// No description provided for @navAzkar.
  ///
  /// In en, this message translates to:
  /// **'Azkar'**
  String get navAzkar;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening'**
  String get greetingEvening;

  /// No description provided for @greetingNight.
  ///
  /// In en, this message translates to:
  /// **'Peaceful Night'**
  String get greetingNight;

  /// No description provided for @assalamuAlaikum.
  ///
  /// In en, this message translates to:
  /// **'As-salamu Alaykum'**
  String get assalamuAlaikum;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue Reading'**
  String get continueReading;

  /// No description provided for @resumeBtn.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get resumeBtn;

  /// No description provided for @pageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get pageLabel;

  /// No description provided for @juzLabel.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get juzLabel;

  /// No description provided for @hizbLabel.
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get hizbLabel;

  /// No description provided for @ayahLabel.
  ///
  /// In en, this message translates to:
  /// **'Ayah'**
  String get ayahLabel;

  /// No description provided for @ayahsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Ayahs'**
  String ayahsCount(int count);

  /// No description provided for @pageOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Page {page} / 604'**
  String pageOfTotal(int page);

  /// No description provided for @dailyWird.
  ///
  /// In en, this message translates to:
  /// **'Daily Wird'**
  String get dailyWird;

  /// No description provided for @pagesUnit.
  ///
  /// In en, this message translates to:
  /// **'pages'**
  String get pagesUnit;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count}-day streak'**
  String streakDays(int count);

  /// No description provided for @recommendedNow.
  ///
  /// In en, this message translates to:
  /// **'Recommended now'**
  String get recommendedNow;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String itemsCount(int count);

  /// No description provided for @startNow.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startNow;

  /// No description provided for @quickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick Access'**
  String get quickAccess;

  /// No description provided for @surahsTab.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get surahsTab;

  /// No description provided for @juzTab.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get juzTab;

  /// No description provided for @hizbTab.
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get hizbTab;

  /// No description provided for @bookmarksTab.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarksTab;

  /// No description provided for @dailyReflection.
  ///
  /// In en, this message translates to:
  /// **'Ayah of the Day'**
  String get dailyReflection;

  /// No description provided for @ayahOfTheWeek.
  ///
  /// In en, this message translates to:
  /// **'Ayah of the Week'**
  String get ayahOfTheWeek;

  /// No description provided for @tafsirMuyassar.
  ///
  /// In en, this message translates to:
  /// **'Simplified Tafsir'**
  String get tafsirMuyassar;

  /// No description provided for @tafsirBtn.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get tafsirBtn;

  /// No description provided for @randomAyah.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get randomAyah;

  /// No description provided for @readInMushaf.
  ///
  /// In en, this message translates to:
  /// **'Read in Mushaf'**
  String get readInMushaf;

  /// No description provided for @tafsirBoth.
  ///
  /// In en, this message translates to:
  /// **'AR + EN'**
  String get tafsirBoth;

  /// No description provided for @tafsirSourceAr.
  ///
  /// In en, this message translates to:
  /// **'Al-Tafsir Al-Muyassar — King Fahd Complex'**
  String get tafsirSourceAr;

  /// No description provided for @tafsirSourceEn.
  ///
  /// In en, this message translates to:
  /// **'English Tafsir — Al-Mukhtasar'**
  String get tafsirSourceEn;

  /// No description provided for @copyTafsir.
  ///
  /// In en, this message translates to:
  /// **'Copy Tafsir'**
  String get copyTafsir;

  /// No description provided for @viewTafsirSub.
  ///
  /// In en, this message translates to:
  /// **'Arabic / English — 100% Offline'**
  String get viewTafsirSub;

  /// No description provided for @fridaySurahKahf.
  ///
  /// In en, this message translates to:
  /// **'Friday: Surah Al-Kahf'**
  String get fridaySurahKahf;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copied;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @quranTitle.
  ///
  /// In en, this message translates to:
  /// **'The Noble Quran'**
  String get quranTitle;

  /// No description provided for @viewMushaf.
  ///
  /// In en, this message translates to:
  /// **'Mushaf'**
  String get viewMushaf;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// No description provided for @revelationMeccan.
  ///
  /// In en, this message translates to:
  /// **'Meccan'**
  String get revelationMeccan;

  /// No description provided for @revelationMedinan.
  ///
  /// In en, this message translates to:
  /// **'Medinan'**
  String get revelationMedinan;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search Quran, Surahs, or Azkar...'**
  String get searchHint;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Smart Search'**
  String get searchTitle;

  /// No description provided for @searchScopeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchScopeAll;

  /// No description provided for @searchScopeQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get searchScopeQuran;

  /// No description provided for @searchScopeAzkar.
  ///
  /// In en, this message translates to:
  /// **'Azkar'**
  String get searchScopeAzkar;

  /// No description provided for @searchScopeSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get searchScopeSurahs;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching results found — try a shorter keyword without diacritics.'**
  String get searchNoResults;

  /// No description provided for @recentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent Searches'**
  String get recentSearches;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearHistory;

  /// No description provided for @tajweed.
  ///
  /// In en, this message translates to:
  /// **'Tajweed'**
  String get tajweed;

  /// No description provided for @tajweedLegend.
  ///
  /// In en, this message translates to:
  /// **'Tajweed Color Guide'**
  String get tajweedLegend;

  /// No description provided for @tajweedGhunnah.
  ///
  /// In en, this message translates to:
  /// **'Ghunnah / Ikhfa'**
  String get tajweedGhunnah;

  /// No description provided for @tajweedQalqalah.
  ///
  /// In en, this message translates to:
  /// **'Qalqalah'**
  String get tajweedQalqalah;

  /// No description provided for @tajweedSilent.
  ///
  /// In en, this message translates to:
  /// **'Idgham / Silent'**
  String get tajweedSilent;

  /// No description provided for @tajweedMaddLazim.
  ///
  /// In en, this message translates to:
  /// **'Madd Lazim / Muttasil'**
  String get tajweedMaddLazim;

  /// No description provided for @tajweedMaddArid.
  ///
  /// In en, this message translates to:
  /// **'Madd Munfasil / Arid'**
  String get tajweedMaddArid;

  /// No description provided for @spreadTwoPage.
  ///
  /// In en, this message translates to:
  /// **'Book Spread'**
  String get spreadTwoPage;

  /// No description provided for @spreadSinglePage.
  ///
  /// In en, this message translates to:
  /// **'Single Page'**
  String get spreadSinglePage;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @bookmarked.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked'**
  String get bookmarked;

  /// No description provided for @bookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get bookmarkRemoved;

  /// No description provided for @highlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get highlight;

  /// No description provided for @highlighted.
  ///
  /// In en, this message translates to:
  /// **'Ayah highlighted'**
  String get highlighted;

  /// No description provided for @setLastRead.
  ///
  /// In en, this message translates to:
  /// **'Set as Last Read'**
  String get setLastRead;

  /// No description provided for @lastReadUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last read position updated'**
  String get lastReadUpdated;

  /// No description provided for @noBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks saved yet.'**
  String get noBookmarks;

  /// No description provided for @noBookmarksHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press any ayah while reading to save a color-tagged bookmark.'**
  String get noBookmarksHint;

  /// No description provided for @tagAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tagAll;

  /// No description provided for @tagGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get tagGold;

  /// No description provided for @tagEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get tagEmerald;

  /// No description provided for @tagSapphire.
  ///
  /// In en, this message translates to:
  /// **'Sapphire'**
  String get tagSapphire;

  /// No description provided for @tagRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get tagRose;

  /// No description provided for @jumpToPage.
  ///
  /// In en, this message translates to:
  /// **'Jump to Page'**
  String get jumpToPage;

  /// No description provided for @azkarTitle.
  ///
  /// In en, this message translates to:
  /// **'Azkar & Duas'**
  String get azkarTitle;

  /// No description provided for @duasAndRuqyahSection.
  ///
  /// In en, this message translates to:
  /// **'Duas & Ruqyah'**
  String get duasAndRuqyahSection;

  /// No description provided for @accountabilityTab.
  ///
  /// In en, this message translates to:
  /// **'Accountability'**
  String get accountabilityTab;

  /// No description provided for @azkarLibraryTab.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get azkarLibraryTab;

  /// No description provided for @dailyAccountabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Accountability'**
  String get dailyAccountabilityTitle;

  /// No description provided for @overallProgress.
  ///
  /// In en, this message translates to:
  /// **'Overall Progress'**
  String get overallProgress;

  /// No description provided for @pointsOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{earned} / {total} pts'**
  String pointsOfTotal(int earned, int total);

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @resetDayConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset all accountability checks for this day?'**
  String get resetDayConfirm;

  /// No description provided for @accountabilityResetDone.
  ///
  /// In en, this message translates to:
  /// **'Today\'s checklist reset'**
  String get accountabilityResetDone;

  /// No description provided for @openAzkarTooltip.
  ///
  /// In en, this message translates to:
  /// **'View Azkar'**
  String get openAzkarTooltip;

  /// No description provided for @completedAutoChecked.
  ///
  /// In en, this message translates to:
  /// **'Azkar completed & checked off in accountability'**
  String get completedAutoChecked;

  /// No description provided for @whatToSayLabel.
  ///
  /// In en, this message translates to:
  /// **'What to say'**
  String get whatToSayLabel;

  /// No description provided for @openMushafShort.
  ///
  /// In en, this message translates to:
  /// **'Open Mushaf'**
  String get openMushafShort;

  /// No description provided for @markDoneInAccountability.
  ///
  /// In en, this message translates to:
  /// **'Mark Done in Checklist'**
  String get markDoneInAccountability;

  /// No description provided for @markedDoneInAccountability.
  ///
  /// In en, this message translates to:
  /// **'Checked in Accountability'**
  String get markedDoneInAccountability;

  /// No description provided for @habitsDoneOf.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} habits'**
  String habitsDoneOf(int done, int total);

  /// No description provided for @tapCardToReadHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any Azkar card to read what to say & count'**
  String get tapCardToReadHint;

  /// No description provided for @tapToCount.
  ///
  /// In en, this message translates to:
  /// **'Tap to count'**
  String get tapToCount;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @categoryCompleted.
  ///
  /// In en, this message translates to:
  /// **'May Allah accept your remembrance'**
  String get categoryCompleted;

  /// No description provided for @completedOf.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} completed'**
  String completedOf(int done, int total);

  /// No description provided for @virtueLabel.
  ///
  /// In en, this message translates to:
  /// **'Virtue'**
  String get virtueLabel;

  /// No description provided for @sourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get sourceLabel;

  /// No description provided for @resetCategoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset all counters in this category?'**
  String get resetCategoryConfirm;

  /// No description provided for @countersReset.
  ///
  /// In en, this message translates to:
  /// **'Daily counters reset'**
  String get countersReset;

  /// No description provided for @tasbihTitle.
  ///
  /// In en, this message translates to:
  /// **'Electronic Tasbih'**
  String get tasbihTitle;

  /// No description provided for @lifetimeTotal.
  ///
  /// In en, this message translates to:
  /// **'Lifetime Total'**
  String get lifetimeTotal;

  /// No description provided for @cycleLabel.
  ///
  /// In en, this message translates to:
  /// **'Cycle'**
  String get cycleLabel;

  /// No description provided for @targetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get targetLabel;

  /// No description provided for @targetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get targetCustom;

  /// No description provided for @addPhrase.
  ///
  /// In en, this message translates to:
  /// **'Add Dhikr'**
  String get addPhrase;

  /// No description provided for @editPhrase.
  ///
  /// In en, this message translates to:
  /// **'Edit Dhikr'**
  String get editPhrase;

  /// No description provided for @phraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Arabic Dhikr Text'**
  String get phraseLabel;

  /// No description provided for @phraseMeaning.
  ///
  /// In en, this message translates to:
  /// **'English Meaning (Optional)'**
  String get phraseMeaning;

  /// No description provided for @managePhrases.
  ///
  /// In en, this message translates to:
  /// **'Manage Phrases'**
  String get managePhrases;

  /// No description provided for @resetCounterConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset current Tasbih count to 0?'**
  String get resetCounterConfirm;

  /// No description provided for @khatmahTitle.
  ///
  /// In en, this message translates to:
  /// **'Khatmah Planner'**
  String get khatmahTitle;

  /// No description provided for @khatmahGoal.
  ///
  /// In en, this message translates to:
  /// **'Completion Goal'**
  String get khatmahGoal;

  /// No description provided for @khatmahDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String khatmahDays(int days);

  /// No description provided for @dailyPortion.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Portion'**
  String get dailyPortion;

  /// No description provided for @pagesRange.
  ///
  /// In en, this message translates to:
  /// **'Pages {from} – {to}'**
  String pagesRange(int from, int to);

  /// No description provided for @markComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark Portion Complete'**
  String get markComplete;

  /// No description provided for @portionMarked.
  ///
  /// In en, this message translates to:
  /// **'Portion marked complete! Keep going.'**
  String get portionMarked;

  /// No description provided for @startNewKhatmah.
  ///
  /// In en, this message translates to:
  /// **'Start New Khatmah'**
  String get startNewKhatmah;

  /// No description provided for @khatmahCompleted.
  ///
  /// In en, this message translates to:
  /// **'MashaAllah! Khatmah Completed'**
  String get khatmahCompleted;

  /// No description provided for @khatmahHistory.
  ///
  /// In en, this message translates to:
  /// **'Completed History'**
  String get khatmahHistory;

  /// No description provided for @noKhatmahHistory.
  ///
  /// In en, this message translates to:
  /// **'Your completed Khatmahs will appear here.'**
  String get noKhatmahHistory;

  /// No description provided for @pagesPerDay.
  ///
  /// In en, this message translates to:
  /// **'{count} pages / day'**
  String pagesPerDay(int count);

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @dailyTools.
  ///
  /// In en, this message translates to:
  /// **'Daily Tools'**
  String get dailyTools;

  /// No description provided for @shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get shortcuts;

  /// No description provided for @offlineBadge.
  ///
  /// In en, this message translates to:
  /// **'100% Offline • Zero Ads'**
  String get offlineBadge;

  /// No description provided for @secLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get secLanguage;

  /// No description provided for @secAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get secAppearance;

  /// No description provided for @secReading.
  ///
  /// In en, this message translates to:
  /// **'Reading Comfort'**
  String get secReading;

  /// No description provided for @secAzkar.
  ///
  /// In en, this message translates to:
  /// **'Azkar & Tasbih'**
  String get secAzkar;

  /// No description provided for @secReminders.
  ///
  /// In en, this message translates to:
  /// **'Offline Reminders'**
  String get secReminders;

  /// No description provided for @secDataAbout.
  ///
  /// In en, this message translates to:
  /// **'About & Privacy'**
  String get secDataAbout;

  /// No description provided for @langArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get langArabic;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Midnight OLED'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Mushaf Cream'**
  String get themeLight;

  /// No description provided for @themeSepia.
  ///
  /// In en, this message translates to:
  /// **'Warm Sepia'**
  String get themeSepia;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get themeSystem;

  /// No description provided for @fontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Reading Font Size'**
  String get fontSizeLabel;

  /// No description provided for @quranFontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Quran Font Size'**
  String get quranFontSizeLabel;

  /// No description provided for @quranFontSizeSub.
  ///
  /// In en, this message translates to:
  /// **'Resize Quran verses in Mushaf and Surah views'**
  String get quranFontSizeSub;

  /// No description provided for @standardMushafSize.
  ///
  /// In en, this message translates to:
  /// **'Standard Mushaf (100%)'**
  String get standardMushafSize;

  /// No description provided for @fontSizeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Quran Font Size'**
  String get fontSizeTooltip;

  /// No description provided for @arabicFontLabel.
  ///
  /// In en, this message translates to:
  /// **'Arabic Font'**
  String get arabicFontLabel;

  /// No description provided for @arabicFontSub.
  ///
  /// In en, this message translates to:
  /// **'Choose a familiar Arabic font for UI & Azkar'**
  String get arabicFontSub;

  /// No description provided for @livePreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Live Preview'**
  String get livePreviewLabel;

  /// No description provided for @defaultQuranView.
  ///
  /// In en, this message translates to:
  /// **'Default Quran View'**
  String get defaultQuranView;

  /// No description provided for @mushafScrollDirection.
  ///
  /// In en, this message translates to:
  /// **'Mushaf Page Navigation'**
  String get mushafScrollDirection;

  /// No description provided for @scrollHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Left / Right'**
  String get scrollHorizontal;

  /// No description provided for @scrollVertical.
  ///
  /// In en, this message translates to:
  /// **'Up / Down'**
  String get scrollVertical;

  /// No description provided for @switchedToVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical scroll (Up & Down)'**
  String get switchedToVertical;

  /// No description provided for @switchedToHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Horizontal swipe (Left & Right)'**
  String get switchedToHorizontal;

  /// No description provided for @keepScreenAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep Screen Awake'**
  String get keepScreenAwake;

  /// No description provided for @keepScreenAwakeSub.
  ///
  /// In en, this message translates to:
  /// **'Prevents display timeout while reading'**
  String get keepScreenAwakeSub;

  /// No description provided for @tajweedColors.
  ///
  /// In en, this message translates to:
  /// **'Tajweed Color Coding'**
  String get tajweedColors;

  /// No description provided for @tajweedColorsSub.
  ///
  /// In en, this message translates to:
  /// **'Highlight letter-by-letter Tajweed rules'**
  String get tajweedColorsSub;

  /// No description provided for @hapticFeedback.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get hapticFeedback;

  /// No description provided for @hapticFeedbackSub.
  ///
  /// In en, this message translates to:
  /// **'Gentle vibration on tap and milestones'**
  String get hapticFeedbackSub;

  /// No description provided for @autoAdvanceZikr.
  ///
  /// In en, this message translates to:
  /// **'Auto-Advance to Next Zikr'**
  String get autoAdvanceZikr;

  /// No description provided for @autoAdvanceZikrSub.
  ///
  /// In en, this message translates to:
  /// **'Scroll forward smoothly when count reaches 0'**
  String get autoAdvanceZikrSub;

  /// No description provided for @autoResetDailyAzkar.
  ///
  /// In en, this message translates to:
  /// **'Auto-Reset Daily Azkar'**
  String get autoResetDailyAzkar;

  /// No description provided for @autoResetDailyAzkarSub.
  ///
  /// In en, this message translates to:
  /// **'Reset all Azkar & Dua counters daily at midnight (Tasbih never auto-resets)'**
  String get autoResetDailyAzkarSub;

  /// No description provided for @resetDailyAzkar.
  ///
  /// In en, this message translates to:
  /// **'Reset Daily Counters'**
  String get resetDailyAzkar;

  /// No description provided for @resetDailyAzkarSub.
  ///
  /// In en, this message translates to:
  /// **'Reset all Azkar & Dua counters (Tasbih is not affected)'**
  String get resetDailyAzkarSub;

  /// No description provided for @resetDailyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset all daily Azkar counters to zero?'**
  String get resetDailyConfirm;

  /// No description provided for @resetTasbihManual.
  ///
  /// In en, this message translates to:
  /// **'Reset Tasbih Manually'**
  String get resetTasbihManual;

  /// No description provided for @resetTasbihManualSub.
  ///
  /// In en, this message translates to:
  /// **'Tasbih never auto-resets — tap here only to reset manually'**
  String get resetTasbihManualSub;

  /// No description provided for @resetTasbihTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Tasbih'**
  String get resetTasbihTitle;

  /// No description provided for @resetTasbihDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Tasbih never resets automatically. Choose what to reset manually:'**
  String get resetTasbihDialogBody;

  /// No description provided for @resetCurrentDhikr.
  ///
  /// In en, this message translates to:
  /// **'Reset Current Dhikr'**
  String get resetCurrentDhikr;

  /// No description provided for @resetAllTasbih.
  ///
  /// In en, this message translates to:
  /// **'Reset All & Total'**
  String get resetAllTasbih;

  /// No description provided for @tasbihResetDone.
  ///
  /// In en, this message translates to:
  /// **'Tasbih reset manually'**
  String get tasbihResetDone;

  /// No description provided for @tasbihManualOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Tasbih never auto-resets — manual reset only'**
  String get tasbihManualOnlyNote;

  /// No description provided for @remMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning Azkar'**
  String get remMorning;

  /// No description provided for @remEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening Azkar'**
  String get remEvening;

  /// No description provided for @remSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep Azkar'**
  String get remSleep;

  /// No description provided for @remDailyWird.
  ///
  /// In en, this message translates to:
  /// **'Daily Quran Wird'**
  String get remDailyWird;

  /// No description provided for @remFridayKahf.
  ///
  /// In en, this message translates to:
  /// **'Friday Surah Al-Kahf'**
  String get remFridayKahf;

  /// No description provided for @remindersOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Scheduled locally on your device. No internet or cloud required.'**
  String get remindersOfflineNote;

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Export Local JSON Backup'**
  String get backupExport;

  /// No description provided for @backupExportSub.
  ///
  /// In en, this message translates to:
  /// **'Save bookmarks, Khatmah & Tasbih locally'**
  String get backupExportSub;

  /// No description provided for @backupImport.
  ///
  /// In en, this message translates to:
  /// **'Restore Local JSON Backup'**
  String get backupImport;

  /// No description provided for @backupImportSub.
  ///
  /// In en, this message translates to:
  /// **'Paste or load a Noor JSON backup file'**
  String get backupImportSub;

  /// No description provided for @backupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup exported successfully'**
  String get backupSuccess;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup restored successfully'**
  String get restoreSuccess;

  /// No description provided for @restoreError.
  ///
  /// In en, this message translates to:
  /// **'Invalid backup JSON format'**
  String get restoreError;

  /// No description provided for @replayIntro.
  ///
  /// In en, this message translates to:
  /// **'Replay Launch Calligraphy'**
  String get replayIntro;

  /// No description provided for @replayIntroSub.
  ///
  /// In en, this message translates to:
  /// **'Watch the animated writing of نور (ن ق ص)'**
  String get replayIntroSub;

  /// No description provided for @attributions.
  ///
  /// In en, this message translates to:
  /// **'Sources & Attributions'**
  String get attributions;

  /// No description provided for @attributionsBody.
  ///
  /// In en, this message translates to:
  /// **'Sources & credits used to build Noor: King Fahd Complex (qurancomplex.gov.sa) for Uthmani Mushaf text & Al-Tafsir Al-Muyassar, Quran.com, Sunnah.com, fawazahmed0/hadith-api and AhmedBaset/hadith-json for Hadith collections, MP3Quran.net and EveryAyah.com for recitations, Cairo & Saudi Holy Quran Radio and curated 24/7 streams over strict HTTPS, Hisn al-Muslim, Amgad Samir Daily Accountability (amgadsamir.com/accountability), and Flutter.'**
  String get attributionsBody;

  /// No description provided for @attributionsTapSub.
  ///
  /// In en, this message translates to:
  /// **'Tap to view all sources, links & licenses'**
  String get attributionsTapSub;

  /// No description provided for @openSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-Source Package Licenses'**
  String get openSourceLicenses;

  /// No description provided for @privacyNotice.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Security Guarantee'**
  String get privacyNotice;

  /// No description provided for @privacyNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'Core Quran, Tafsir, Azkar, Accountability & bundled Hadiths work 100% offline. Internet is used strictly on-demand over HTTPS to allowlisted hosts for mp3quran.net audio, live Quran Radio, and additional cached Hadith chapters. Zero ads, zero personal data collected.'**
  String get privacyNoticeBody;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0'**
  String get appVersion;

  /// No description provided for @loadingData.
  ///
  /// In en, this message translates to:
  /// **'Preparing offline library...'**
  String get loadingData;

  /// No description provided for @morningShort.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morningShort;

  /// No description provided for @eveningShort.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get eveningShort;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @sunnahTitle.
  ///
  /// In en, this message translates to:
  /// **'Sunnah & Hadith'**
  String get sunnahTitle;

  /// No description provided for @sunnahCollections.
  ///
  /// In en, this message translates to:
  /// **'Hadith Collections'**
  String get sunnahCollections;

  /// No description provided for @sunnahSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search offline & cached hadiths...'**
  String get sunnahSearchHint;

  /// No description provided for @sunnahSavedHadiths.
  ///
  /// In en, this message translates to:
  /// **'Saved Hadiths'**
  String get sunnahSavedHadiths;

  /// No description provided for @hadithOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Hadith of the Day'**
  String get hadithOfTheDay;

  /// No description provided for @hadithLabel.
  ///
  /// In en, this message translates to:
  /// **'Hadith'**
  String get hadithLabel;

  /// No description provided for @hadithNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Hadith {num}'**
  String hadithNumberLabel(int num);

  /// No description provided for @booksCount.
  ///
  /// In en, this message translates to:
  /// **'{count} books'**
  String booksCount(int count);

  /// No description provided for @offlineReady.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineReady;

  /// No description provided for @sunnahOfflineChapterError.
  ///
  /// In en, this message translates to:
  /// **'This chapter requires internet once to load, then it is cached locally for offline reading.'**
  String get sunnahOfflineChapterError;

  /// No description provided for @retryBtn.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryBtn;

  /// No description provided for @audioTitle.
  ///
  /// In en, this message translates to:
  /// **'Quran Audio & Radio'**
  String get audioTitle;

  /// No description provided for @audioRecitersTab.
  ///
  /// In en, this message translates to:
  /// **'Reciters'**
  String get audioRecitersTab;

  /// No description provided for @audioRadioTab.
  ///
  /// In en, this message translates to:
  /// **'Quran Radio'**
  String get audioRadioTab;

  /// No description provided for @listenCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen & Live Quran Radio'**
  String get listenCardTitle;

  /// No description provided for @listenCardSub.
  ///
  /// In en, this message translates to:
  /// **'Renowned reciters & 24/7 live Quran radio'**
  String get listenCardSub;

  /// No description provided for @listenToSurah.
  ///
  /// In en, this message translates to:
  /// **'Listen to Surah'**
  String get listenToSurah;

  /// No description provided for @selectReciter.
  ///
  /// In en, this message translates to:
  /// **'Select Reciter'**
  String get selectReciter;

  /// No description provided for @searchReciterHint.
  ///
  /// In en, this message translates to:
  /// **'Search reciter name...'**
  String get searchReciterHint;

  /// No description provided for @searchRadioHint.
  ///
  /// In en, this message translates to:
  /// **'Search radio stations...'**
  String get searchRadioHint;

  /// No description provided for @curatedRadiosTitle.
  ///
  /// In en, this message translates to:
  /// **'Curated Quran Stations'**
  String get curatedRadiosTitle;

  /// No description provided for @reciterRadiosTitle.
  ///
  /// In en, this message translates to:
  /// **'24/7 Reciter Stations'**
  String get reciterRadiosTitle;

  /// No description provided for @liveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE 24/7'**
  String get liveBadge;

  /// No description provided for @sleepTimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep Timer'**
  String get sleepTimerTitle;

  /// No description provided for @sleepTimerOff.
  ///
  /// In en, this message translates to:
  /// **'Turn Off Timer'**
  String get sleepTimerOff;

  /// No description provided for @sleepTimerMin.
  ///
  /// In en, this message translates to:
  /// **'After {min} minutes'**
  String sleepTimerMin(int min);

  /// No description provided for @sunnahGroupNine.
  ///
  /// In en, this message translates to:
  /// **'The Nine Books'**
  String get sunnahGroupNine;

  /// No description provided for @sunnahGroupOther.
  ///
  /// In en, this message translates to:
  /// **'Other Collections'**
  String get sunnahGroupOther;

  /// No description provided for @sunnahGroupForties.
  ///
  /// In en, this message translates to:
  /// **'Collections of Forty'**
  String get sunnahGroupForties;

  /// No description provided for @hadithsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} hadiths'**
  String hadithsCount(int count);

  /// No description provided for @hadithAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Hadith Analysis & Grading'**
  String get hadithAnalysisTitle;

  /// No description provided for @hadithReferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get hadithReferenceLabel;

  /// No description provided for @hadithInBookRef.
  ///
  /// In en, this message translates to:
  /// **'Book {book}, Hadith {hadith}'**
  String hadithInBookRef(int book, int hadith);

  /// No description provided for @hadithInBookLabel.
  ///
  /// In en, this message translates to:
  /// **'In-book ref'**
  String get hadithInBookLabel;

  /// No description provided for @hadithGradeLabel.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get hadithGradeLabel;

  /// No description provided for @hadithScholarsLabel.
  ///
  /// In en, this message translates to:
  /// **'Scholar Rulings'**
  String get hadithScholarsLabel;

  /// No description provided for @gradeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get gradeAll;

  /// No description provided for @gradeSahih.
  ///
  /// In en, this message translates to:
  /// **'Sahih'**
  String get gradeSahih;

  /// No description provided for @gradeHasan.
  ///
  /// In en, this message translates to:
  /// **'Hasan'**
  String get gradeHasan;

  /// No description provided for @gradeDaif.
  ///
  /// In en, this message translates to:
  /// **'Da\'if'**
  String get gradeDaif;

  /// No description provided for @filterChaptersHint.
  ///
  /// In en, this message translates to:
  /// **'Filter chapters...'**
  String get filterChaptersHint;

  /// No description provided for @filterHadithsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by hadith # or keyword...'**
  String get filterHadithsHint;

  /// No description provided for @listenToAyah.
  ///
  /// In en, this message translates to:
  /// **'Listen to Ayah'**
  String get listenToAyah;

  /// No description provided for @listenToPageAyahs.
  ///
  /// In en, this message translates to:
  /// **'Listen to Page Ayahs'**
  String get listenToPageAyahs;

  /// No description provided for @readingReciterLabel.
  ///
  /// In en, this message translates to:
  /// **'Reading Page Reciter (Ayahs)'**
  String get readingReciterLabel;

  /// No description provided for @readingReciterSub.
  ///
  /// In en, this message translates to:
  /// **'Default reciter for Ayah-by-Ayah playback while reading'**
  String get readingReciterSub;

  /// No description provided for @listeningReciterLabel.
  ///
  /// In en, this message translates to:
  /// **'Listening Mode Reciter (Surahs)'**
  String get listeningReciterLabel;

  /// No description provided for @listeningReciterSub.
  ///
  /// In en, this message translates to:
  /// **'Default reciter when opening Quran Audio mode'**
  String get listeningReciterSub;

  /// No description provided for @repeatAyah.
  ///
  /// In en, this message translates to:
  /// **'Repeat Ayah'**
  String get repeatAyah;

  /// No description provided for @previousAyah.
  ///
  /// In en, this message translates to:
  /// **'Previous Ayah'**
  String get previousAyah;

  /// No description provided for @nextAyah.
  ///
  /// In en, this message translates to:
  /// **'Next Ayah'**
  String get nextAyah;

  /// No description provided for @pickAyahToPlay.
  ///
  /// In en, this message translates to:
  /// **'Pick Ayah to Play'**
  String get pickAyahToPlay;

  /// No description provided for @searchAyahHint.
  ///
  /// In en, this message translates to:
  /// **'Search by Ayah # or word...'**
  String get searchAyahHint;

  /// No description provided for @tapWordForMeaning.
  ///
  /// In en, this message translates to:
  /// **'Tap any word to view its meaning (Al-Muyassar Gharib)'**
  String get tapWordForMeaning;

  /// No description provided for @wordMeaningTitle.
  ///
  /// In en, this message translates to:
  /// **'Word Meaning — Al-Muyassar Gharib'**
  String get wordMeaningTitle;

  /// No description provided for @wordMeaningRelatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Related Meaning in Other Verses'**
  String get wordMeaningRelatedTitle;

  /// No description provided for @wordCommonFallback.
  ///
  /// In en, this message translates to:
  /// **'Common clear Arabic word — see the full simplified tafsir below.'**
  String get wordCommonFallback;

  /// No description provided for @flexPagesBadge.
  ///
  /// In en, this message translates to:
  /// **'Flex Pages'**
  String get flexPagesBadge;

  /// No description provided for @ayahOptions.
  ///
  /// In en, this message translates to:
  /// **'Ayah Options'**
  String get ayahOptions;

  /// No description provided for @fullTafsir.
  ///
  /// In en, this message translates to:
  /// **'Full Tafsir'**
  String get fullTafsir;

  /// No description provided for @holdWordHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press any word for its meaning, or tap an ayah number for ayah options'**
  String get holdWordHint;

  /// No description provided for @downloadAndroidApk.
  ///
  /// In en, this message translates to:
  /// **'Download Android App (APK)'**
  String get downloadAndroidApk;

  /// No description provided for @downloadAndroidApkSub.
  ///
  /// In en, this message translates to:
  /// **'Install Noor on Android — Quran & Azkar 100% offline'**
  String get downloadAndroidApkSub;

  /// No description provided for @downloadApkBtn.
  ///
  /// In en, this message translates to:
  /// **'Download APK'**
  String get downloadApkBtn;

  /// No description provided for @downloadGuideBtn.
  ///
  /// In en, this message translates to:
  /// **'Install Guide'**
  String get downloadGuideBtn;

  /// No description provided for @apkDownloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Downloading Noor Android App (Noor-v1.0.0.apk)...'**
  String get apkDownloadStarted;

  /// No description provided for @autoPlayNext.
  ///
  /// In en, this message translates to:
  /// **'Auto-play next'**
  String get autoPlayNext;

  /// No description provided for @stopPlayback.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopPlayback;

  /// No description provided for @previousStation.
  ///
  /// In en, this message translates to:
  /// **'Previous Station'**
  String get previousStation;

  /// No description provided for @nextStation.
  ///
  /// In en, this message translates to:
  /// **'Next Station'**
  String get nextStation;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get nowPlaying;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
