// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'نور';

  @override
  String get appNameArabic => 'نور';

  @override
  String get appTagline => 'القرآن والأذكار والأدعية';

  @override
  String get skipSplash => 'تخطي شاشة الترحيب';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navQuran => 'القرآن';

  @override
  String get navSunnah => 'السنة';

  @override
  String get navAzkar => 'الأذكار';

  @override
  String get navMore => 'المزيد';

  @override
  String get greetingMorning => 'صباح الخير';

  @override
  String get greetingAfternoon => 'طاب يومك';

  @override
  String get greetingEvening => 'مساء الخير';

  @override
  String get greetingNight => 'ليلة هادئة';

  @override
  String get assalamuAlaikum => 'السلام عليكم';

  @override
  String get continueReading => 'متابعة القراءة';

  @override
  String get resumeBtn => 'أكمل';

  @override
  String get pageLabel => 'صفحة';

  @override
  String get juzLabel => 'الجزء';

  @override
  String get hizbLabel => 'الحزب';

  @override
  String get ayahLabel => 'آية';

  @override
  String ayahsCount(int count) {
    return '$count آية';
  }

  @override
  String pageOfTotal(int page) {
    return 'ص $page / 604';
  }

  @override
  String get dailyWird => 'الورد اليومي';

  @override
  String get pagesUnit => 'صفحة';

  @override
  String streakDays(int count) {
    return 'سلسلة $count أيام';
  }

  @override
  String get recommendedNow => 'موصى بها الآن';

  @override
  String itemsCount(int count) {
    return '$count ذكر';
  }

  @override
  String get startNow => 'ابدأ الآن';

  @override
  String get quickAccess => 'وصول سريع';

  @override
  String get surahsTab => 'السور';

  @override
  String get juzTab => 'الأجزاء';

  @override
  String get hizbTab => 'الأحزاب';

  @override
  String get bookmarksTab => 'المحفوظات';

  @override
  String get dailyReflection => 'آية اليوم';

  @override
  String get ayahOfTheWeek => 'آية الأسبوع';

  @override
  String get tafsirMuyassar => 'التفسير الميسر';

  @override
  String get tafsirBtn => 'التفسير';

  @override
  String get randomAyah => 'عشوائي';

  @override
  String get readInMushaf => 'اقرأ في المصحف';

  @override
  String get tafsirBoth => 'عربي + EN';

  @override
  String get tafsirSourceAr => 'التفسير الميسر — مجمع الملك فهد';

  @override
  String get tafsirSourceEn => 'English Tafsir — Al-Mukhtasar';

  @override
  String get copyTafsir => 'نسخ التفسير';

  @override
  String get viewTafsirSub => 'عربي / English — بدون إنترنت';

  @override
  String get fridaySurahKahf => 'سورة الكهف يوم الجمعة';

  @override
  String get copy => 'نسخ';

  @override
  String get copied => 'تم النسخ إلى الحافظة';

  @override
  String get share => 'مشاركة';

  @override
  String get open => 'فتح';

  @override
  String get close => 'إغلاق';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get reset => 'إعادة';

  @override
  String get undo => 'تراجع';

  @override
  String get quranTitle => 'القرآن الكريم';

  @override
  String get viewMushaf => 'مصحف';

  @override
  String get viewList => 'قائمة';

  @override
  String get revelationMeccan => 'مكية';

  @override
  String get revelationMedinan => 'مدنية';

  @override
  String get searchHint => 'ابحث في القرآن أو السور أو الأذكار...';

  @override
  String get searchTitle => 'البحث الذكي بدون إنترنت';

  @override
  String get searchScopeAll => 'الكل';

  @override
  String get searchScopeQuran => 'القرآن';

  @override
  String get searchScopeAzkar => 'الأذكار';

  @override
  String get searchScopeSurahs => 'السور';

  @override
  String get searchNoResults =>
      'لم نجد نتائج مطابقة — جرّب كلمة أقصر بدون تشكيل.';

  @override
  String get recentSearches => 'عمليات البحث الأخيرة';

  @override
  String get clearHistory => 'مسح';

  @override
  String get tajweed => 'التجويد';

  @override
  String get tajweedLegend => 'دليل ألوان التجويد';

  @override
  String get tajweedGhunnah => 'غنّة / إخفاء';

  @override
  String get tajweedQalqalah => 'قلقلة';

  @override
  String get tajweedSilent => 'إدغام / حرف ساكن';

  @override
  String get tajweedMaddLazim => 'مدّ لازم / متّصل';

  @override
  String get tajweedMaddArid => 'مدّ منفصل / عارض';

  @override
  String get spreadTwoPage => 'صفحتان';

  @override
  String get spreadSinglePage => 'صفحة واحدة';

  @override
  String get bookmark => 'حفظ كعلامة';

  @override
  String get bookmarked => 'تم الحفظ';

  @override
  String get bookmarkRemoved => 'تم حذف العلامة';

  @override
  String get highlight => 'تظليل';

  @override
  String get highlighted => 'تم تظليل الآية';

  @override
  String get setLastRead => 'تحديد كـ آخر قراءة';

  @override
  String get lastReadUpdated => 'تم تحديث موضع القراءة الأخير';

  @override
  String get noBookmarks => 'لا توجد علامات محفوظة بعد.';

  @override
  String get noBookmarksHint =>
      'اضغط مطولاً على أي آية أثناء القراءة لحفظها بوسم ملوّن.';

  @override
  String get tagAll => 'الكل';

  @override
  String get tagGold => 'ذهبي';

  @override
  String get tagEmerald => 'زمردي';

  @override
  String get tagSapphire => 'ياقوتي';

  @override
  String get tagRose => 'وردي';

  @override
  String get jumpToPage => 'انتقال إلى صفحة';

  @override
  String get azkarTitle => 'الأذكار والأدعية';

  @override
  String get duasAndRuqyahSection => 'الأدعية والرقية الشرعية';

  @override
  String get accountabilityTab => 'جدول المحاسبة';

  @override
  String get azkarLibraryTab => 'المكتبة';

  @override
  String get dailyAccountabilityTitle => 'المحاسبة اليومية';

  @override
  String get overallProgress => 'إجمالي التقدم';

  @override
  String pointsOfTotal(int earned, int total) {
    return '$earned / $total نقطة';
  }

  @override
  String get todayLabel => 'اليوم';

  @override
  String get resetDayConfirm =>
      'هل تريد تصفير علامات جدول المحاسبة لهذا اليوم؟';

  @override
  String get accountabilityResetDone => 'تم تصفير جدول هذا اليوم';

  @override
  String get openAzkarTooltip => 'عرض الأذكار';

  @override
  String get completedAutoChecked =>
      'تم إنجاز الذكر وتحديث جدول المحاسبة تلقائياً';

  @override
  String get whatToSayLabel => 'ماذا تقول';

  @override
  String get openMushafShort => 'فتح المصحف';

  @override
  String get markDoneInAccountability => 'تمّت القراءة — اعتماد في الجدول';

  @override
  String get markedDoneInAccountability => 'تمّ الاعتماد في جدول المحاسبة';

  @override
  String habitsDoneOf(int done, int total) {
    return '$done / $total عبادة';
  }

  @override
  String get tapCardToReadHint =>
      'اضغط على أي ذكر لعرض ما تقوله والعدّاد التفاعلي';

  @override
  String get tapToCount => 'اضغط للعدّ';

  @override
  String get completed => 'مكتمل';

  @override
  String get categoryCompleted => 'تقبّل الله طاعتك وذكرك';

  @override
  String completedOf(int done, int total) {
    return '$done / $total مكتمل';
  }

  @override
  String get virtueLabel => 'الفضل';

  @override
  String get sourceLabel => 'المرجع';

  @override
  String get resetCategoryConfirm =>
      'هل تريد إعادة عدّادات هذا القسم إلى البداية؟';

  @override
  String get countersReset => 'تمت إعادة تعيين العدّادات اليومية';

  @override
  String get tasbihTitle => 'المسبحة الإلكترونية';

  @override
  String get lifetimeTotal => 'الإجمالي الكلي';

  @override
  String get cycleLabel => 'دورة';

  @override
  String get targetLabel => 'الهدف';

  @override
  String get targetCustom => 'مخصص';

  @override
  String get addPhrase => 'إضافة ذكر';

  @override
  String get editPhrase => 'تعديل الذكر';

  @override
  String get phraseLabel => 'نص الذكر';

  @override
  String get phraseMeaning => 'المعنى بالإنجليزية (اختياري)';

  @override
  String get managePhrases => 'إدارة الأذكار';

  @override
  String get resetCounterConfirm => 'هل تريد تصفير العدّاد الحالي؟';

  @override
  String get khatmahTitle => 'ختمة القرآن';

  @override
  String get khatmahGoal => 'هدف الختمة';

  @override
  String khatmahDays(int days) {
    return '$days يوم';
  }

  @override
  String get dailyPortion => 'ورد اليوم';

  @override
  String pagesRange(int from, int to) {
    return 'من ص $from إلى ص $to';
  }

  @override
  String get markComplete => 'تمّ ورد اليوم';

  @override
  String get portionMarked => 'بارك الله فيك! تم إنجاز ورد اليوم.';

  @override
  String get startNewKhatmah => 'بدء ختمة جديدة';

  @override
  String get khatmahCompleted => 'ما شاء الله! اكتملت الختمة';

  @override
  String get khatmahHistory => 'سجل الختمات المكتملة';

  @override
  String get noKhatmahHistory => 'ستظهر ختماتك المكتملة هنا.';

  @override
  String pagesPerDay(int count) {
    return '$count صفحة / يوم';
  }

  @override
  String get moreTitle => 'المزيد';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get dailyTools => 'أدوات يومية';

  @override
  String get shortcuts => 'اختصارات';

  @override
  String get offlineBadge => 'يعمل بالكامل دون إنترنت • بدون إعلانات';

  @override
  String get secLanguage => 'اللغة';

  @override
  String get secAppearance => 'المظهر';

  @override
  String get secReading => 'القراءة والخط';

  @override
  String get secAzkar => 'الأذكار والمسبحة';

  @override
  String get secReminders => 'التنبيهات المحلية';

  @override
  String get secDataAbout => 'عن التطبيق والخصوصية';

  @override
  String get langArabic => 'العربية';

  @override
  String get langEnglish => 'English';

  @override
  String get themeDark => 'ليلي OLED';

  @override
  String get themeLight => 'كريمي المصحف';

  @override
  String get themeSepia => 'سيبيا دافئ';

  @override
  String get themeSystem => 'النظام';

  @override
  String get fontSizeLabel => 'حجم خط القراءة';

  @override
  String get quranFontSizeLabel => 'حجم خط القرآن';

  @override
  String get quranFontSizeSub => 'تكبير أو تصغير خط الآيات في المصحف والسور';

  @override
  String get standardMushafSize => 'المصحف القياسي (100%)';

  @override
  String get fontSizeTooltip => 'حجم خط القرآن';

  @override
  String get arabicFontLabel => 'خط التطبيق والقراءة';

  @override
  String get arabicFontSub => 'اختر خطاً عربياً مألوفاً للواجهة والأذكار';

  @override
  String get livePreviewLabel => 'معاينة مباشرة';

  @override
  String get defaultQuranView => 'عرض القرآن الافتراضي';

  @override
  String get mushafScrollDirection => 'التنقل بين صفحات المصحف';

  @override
  String get scrollHorizontal => 'يمين / يسار';

  @override
  String get scrollVertical => 'أعلى / أسفل';

  @override
  String get switchedToVertical => 'التمرير العمودي (أعلى وأسفل)';

  @override
  String get switchedToHorizontal => 'التمرير الأفقي (يمين ويسار)';

  @override
  String get keepScreenAwake => 'إبقاء الشاشة مضاءة';

  @override
  String get keepScreenAwakeSub => 'منع انطفاء الشاشة أثناء القراءة';

  @override
  String get tajweedColors => 'ألوان التجويد';

  @override
  String get tajweedColorsSub => 'تلوين أحكام التجويد حرفاً بحرف';

  @override
  String get hapticFeedback => 'الاهتزاز اللطيف';

  @override
  String get hapticFeedbackSub => 'نبضة خفيفة عند العدّ وإتمام الذكر';

  @override
  String get autoAdvanceZikr => 'الانتقال التلقائي للذكر التالي';

  @override
  String get autoAdvanceZikrSub => 'التمرير بسلاسة عند وصول العدّاد إلى صفر';

  @override
  String get autoResetDailyAzkar => 'إعادة تعيين عدّادات الأذكار تلقائياً';

  @override
  String get autoResetDailyAzkarSub =>
      'تصفير جميع عدّادات الأذكار والأدعية يومياً عند منتصف الليل (المسبحة لا تُصفَّر تلقائياً أبداً)';

  @override
  String get resetDailyAzkar => 'إعادة العدّادات اليومية';

  @override
  String get resetDailyAzkarSub =>
      'تصفير جميع عدّادات الأذكار والأدعية (دون المساس بالمسبحة)';

  @override
  String get resetDailyConfirm => 'هل تريد إعادة تعيين جميع العدّادات اليومية؟';

  @override
  String get resetTasbihManual => 'تصفير المسبحة يدوياً';

  @override
  String get resetTasbihManualSub =>
      'المسبحة لا تُصفَّر تلقائياً — اضغط هنا فقط للتصفير اليدوي';

  @override
  String get resetTasbihTitle => 'إعادة تعيين المسبحة';

  @override
  String get resetTasbihDialogBody =>
      'المسبحة لا تُصفَّر تلقائياً أبداً. اختر ما تريد تصفيره يدوياً:';

  @override
  String get resetCurrentDhikr => 'تصفير الذكر الحالي';

  @override
  String get resetAllTasbih => 'تصفير الكل والإجمالي';

  @override
  String get tasbihResetDone => 'تمت إعادة تعيين المسبحة يدوياً';

  @override
  String get tasbihManualOnlyNote =>
      'المسبحة لا تُصفَّر تلقائياً — التصفير يدوي فقط';

  @override
  String get remMorning => 'أذكار الصباح';

  @override
  String get remEvening => 'أذكار المساء';

  @override
  String get remSleep => 'أذكار النوم';

  @override
  String get remDailyWird => 'الورد اليومي للقرآن';

  @override
  String get remFridayKahf => 'سورة الكهف يوم الجمعة';

  @override
  String get remindersOfflineNote =>
      'تُجدوَل محلياً على جهازك دون الحاجة لأي إنترنت أو خادم.';

  @override
  String get backupExport => 'تصدير نسخة احتياطية JSON محلية';

  @override
  String get backupExportSub => 'حفظ العلامات والختمة والمسبحة محلياً';

  @override
  String get backupImport => 'استعادة نسخة احتياطية JSON محلية';

  @override
  String get backupImportSub => 'استرجاع بياناتك من ملف JSON محلي';

  @override
  String get backupSuccess => 'تم تصدير النسخة الاحتياطية بنجاح';

  @override
  String get restoreSuccess => 'تمت استعادة النسخة الاحتياطية بنجاح';

  @override
  String get restoreError => 'صيغة ملف النسخة الاحتياطية غير صالحة';

  @override
  String get replayIntro => 'إعادة عرض أنيميشن الشعار';

  @override
  String get replayIntroSub => 'مشاهدة كتابة شعار نور (ن ق ص) بخط اليد';

  @override
  String get attributions => 'المصادر والتراخيص';

  @override
  String get attributionsBody =>
      'المصادر والروابط المستخدمة في تطوير نور: مجمع الملك فهد لطباعة المصحف الشريف (qurancomplex.gov.sa) للرسم العثماني والتفسير الميسر، Quran.com، Sunnah.com، fawazahmed0/hadith-api و AhmedBaset/hadith-json للأحاديث النبوية، MP3Quran.net و EveryAyah.com للتلاوات الصوتية، إذاعات القرآن الكريم من القاهرة والسعودية والإذاعات العامة عبر HTTPS آمن، حصن المسلم، جدول المحاسبة اليومية لأمجد سمير (amgadsamir.com/accountability)، وإطار العمل Flutter.';

  @override
  String get attributionsTapSub => 'اضغط لعرض جميع المصادر والروابط والتراخيص';

  @override
  String get openSourceLicenses => 'تراخيص الحزم مفتوحة المصدر';

  @override
  String get privacyNotice => 'ضمان الخصوصية والأمان';

  @override
  String get privacyNoticeBody =>
      'يعمل القرآن والتفسير والأذكار والأحاديث المدمجة 100% دون إنترنت. يُستخدم الإنترنت عند الطلب فقط عبر اتصال HTTPS مُشفَّر ومقيّد بقائمة خوادم موثوقة لتشغيل تلاوات mp3quran.net وإذاعة القرآن وتحميل أبواب الحديث الإضافية (مع حفظها محلياً). بدون إعلانات أو جمع لأي بيانات شخصية.';

  @override
  String get appVersion => 'الإصدار 1.0.0';

  @override
  String get loadingData => 'جاري تجهيز المكتبة المحلية...';

  @override
  String get morningShort => 'الصباح';

  @override
  String get eveningShort => 'المساء';

  @override
  String get back => 'رجوع';

  @override
  String get next => 'التالي';

  @override
  String get previous => 'السابق';

  @override
  String get sunnahTitle => 'السنة النبوية';

  @override
  String get sunnahCollections => 'كتب السنة';

  @override
  String get sunnahSearchHint => 'ابحث في الأحاديث المحفوظة...';

  @override
  String get sunnahSavedHadiths => 'الأحاديث المحفوظة';

  @override
  String get hadithOfTheDay => 'حديث اليوم';

  @override
  String get hadithLabel => 'حديث';

  @override
  String hadithNumberLabel(int num) {
    return 'حديث $num';
  }

  @override
  String booksCount(int count) {
    return '$count باب';
  }

  @override
  String get offlineReady => 'بدون إنترنت';

  @override
  String get sunnahOfflineChapterError =>
      'هذا الباب يحتاج اتصالاً بالإنترنت لأول مرة فقط ثم يُحفظ محلياً للقراءة دون إنترنت.';

  @override
  String get retryBtn => 'إعادة المحاولة';

  @override
  String get audioTitle => 'الاستماع والإذاعة';

  @override
  String get audioRecitersTab => 'تلاوات القرآن';

  @override
  String get audioRadioTab => 'إذاعة القرآن';

  @override
  String get listenCardTitle => 'الاستماع للقرآن والإذاعة المباشرة';

  @override
  String get listenCardSub => 'تلاوات كبار القراء وبث إذاعات القرآن 24/7';

  @override
  String get listenToSurah => 'استماع للسورة';

  @override
  String get selectReciter => 'اختر القارئ';

  @override
  String get searchReciterHint => 'ابحث باسم القارئ...';

  @override
  String get searchRadioHint => 'ابحث في الإذاعات...';

  @override
  String get curatedRadiosTitle => 'إذاعات القرآن المختارة';

  @override
  String get reciterRadiosTitle => 'إذاعات القراء 24/7';

  @override
  String get liveBadge => 'بث مباشر 24/7';

  @override
  String get sleepTimerTitle => 'مؤقت النوم';

  @override
  String get sleepTimerOff => 'إيقاف المؤقت';

  @override
  String sleepTimerMin(int min) {
    return 'بعد $min دقيقة';
  }

  @override
  String get sunnahGroupNine => 'الكتب التسعة';

  @override
  String get sunnahGroupOther => 'كتب السنة المختارة';

  @override
  String get sunnahGroupForties => 'الأربعينيات';

  @override
  String hadithsCount(int count) {
    return '$count حديث';
  }

  @override
  String get hadithAnalysisTitle => 'التخريج والحكم على الحديث';

  @override
  String get hadithReferenceLabel => 'المرجع';

  @override
  String hadithInBookRef(int book, int hadith) {
    return 'الكتاب $book، الحديث $hadith';
  }

  @override
  String get hadithInBookLabel => 'مرجع الكتاب';

  @override
  String get hadithGradeLabel => 'الحكم';

  @override
  String get hadithScholarsLabel => 'أحكام العلماء';

  @override
  String get gradeAll => 'الكل';

  @override
  String get gradeSahih => 'صحيح';

  @override
  String get gradeHasan => 'حسن';

  @override
  String get gradeDaif => 'ضعيف';

  @override
  String get filterChaptersHint => 'ابحث في أبواب الكتاب...';

  @override
  String get filterHadithsHint => 'ابحث برقم الحديث أو كلمة...';

  @override
  String get listenToAyah => 'استماع للآية';

  @override
  String get listenToPageAyahs => 'استماع لآيات الصفحة';

  @override
  String get readingReciterLabel => 'قارئ صفحة القراءة (الآيات)';

  @override
  String get readingReciterSub =>
      'القارئ الافتراضي عند الاستماع للآيات أثناء القراءة';

  @override
  String get listeningReciterLabel => 'قارئ وضع الاستماع (السور)';

  @override
  String get listeningReciterSub =>
      'القارئ الافتراضي عند فتح شاشة تلاوات القرآن';

  @override
  String get repeatAyah => 'تكرار الآية';

  @override
  String get previousAyah => 'الآية السابقة';

  @override
  String get nextAyah => 'الآية التالية';

  @override
  String get pickAyahToPlay => 'اختر آية للتشغيل';

  @override
  String get searchAyahHint => 'ابحث برقم الآية أو كلمة...';

  @override
  String get tapWordForMeaning =>
      'اضغط على أي كلمة لمعرفة معناها في الميسر في غريب القرآن';

  @override
  String get wordMeaningTitle => 'معنى الكلمة — الميسر في غريب القرآن';

  @override
  String get wordMeaningRelatedTitle => 'معنى مقارب من مواضع أخرى';

  @override
  String get wordCommonFallback =>
      'لفظ واضح شائع الاستخدام — راجع المعنى الكامل في التفسير الميسر أدناه.';

  @override
  String get flexPagesBadge => 'صفحات مرنة';

  @override
  String get ayahOptions => 'خيارات الآية';

  @override
  String get fullTafsir => 'التفسير الكامل';

  @override
  String get holdWordHint =>
      'اضغط مطولاً على أي كلمة لمعرفة معناها، أو اضغط رقم الآية لخياراتها';

  @override
  String get downloadAndroidApk => 'تحميل تطبيق أندرويد (APK)';

  @override
  String get downloadAndroidApkSub =>
      'ثبّت تطبيق نور على هاتفك الأندرويد — المصحف والأذكار بدون إنترنت';

  @override
  String get downloadApkBtn => 'تحميل APK';

  @override
  String get downloadGuideBtn => 'دليل التثبيت';

  @override
  String get apkDownloadStarted => 'جاري تحميل تطبيق نور (Noor-v1.0.0.apk)...';

  @override
  String get autoPlayNext => 'تشغيل تلقائي للتالي';

  @override
  String get stopPlayback => 'إيقاف';

  @override
  String get previousStation => 'الإذاعة السابقة';

  @override
  String get nextStation => 'الإذاعة التالية';

  @override
  String get nowPlaying => 'قيد التشغيل الآن';
}
