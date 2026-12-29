import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/services/local_notifications_service.dart';
import '../../core/theme/noor_theme.dart';

enum QuranViewMode { mushaf, surahList }

enum MushafScrollDirection { horizontal, vertical }

@immutable
class ReminderConfig {
  const ReminderConfig({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  final bool enabled;
  final int hour;
  final int minute;

  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);

  ReminderConfig copyWith({bool? enabled, int? hour, int? minute}) {
    return ReminderConfig(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
      };

  static ReminderConfig fromJson(
    dynamic raw, {
    required bool defaultEnabled,
    required int defaultHour,
    required int defaultMinute,
  }) {
    if (raw is Map<String, dynamic>) {
      return ReminderConfig(
        enabled: raw['enabled'] as bool? ?? defaultEnabled,
        hour: (raw['hour'] as num?)?.toInt() ?? defaultHour,
        minute: (raw['minute'] as num?)?.toInt() ?? defaultMinute,
      );
    }
    return ReminderConfig(
      enabled: defaultEnabled,
      hour: defaultHour,
      minute: defaultMinute,
    );
  }
}

@immutable
class NoorSettings {
  static const double minQuranFontScale = 0.75;
  static const double maxQuranFontScale = 2.50;

  const NoorSettings({
    this.localeCode = 'ar',
    this.themeMode = NoorThemeMode.dark,
    this.arabicFont = NoorArabicFont.ibmPlex,
    this.fontScale = 1.0,
    this.quranFontScale = 1.0,
    this.defaultQuranView = QuranViewMode.mushaf,
    this.mushafScrollDirection = MushafScrollDirection.horizontal,
    this.keepScreenAwake = true,
    this.tajweedEnabled = false,
    this.hapticsEnabled = true,
    this.autoAdvanceZikr = true,
    this.autoResetDailyAzkar = true,
    this.twoPageSpread = true,
    this.readingReciterId = 'minshawi_murattal',
    this.listeningReciterId = 112,
    this.morningReminder = const ReminderConfig(
      enabled: false,
      hour: 6,
      minute: 30,
    ),
    this.eveningReminder = const ReminderConfig(
      enabled: false,
      hour: 16,
      minute: 30,
    ),
    this.sleepReminder = const ReminderConfig(
      enabled: false,
      hour: 22,
      minute: 0,
    ),
    this.wirdReminder = const ReminderConfig(
      enabled: false,
      hour: 20,
      minute: 0,
    ),
    this.fridayKahfReminder = const ReminderConfig(
      enabled: false,
      hour: 9,
      minute: 0,
    ),
  });

  final String localeCode;
  final NoorThemeMode themeMode;
  final NoorArabicFont arabicFont;
  final double fontScale;
  final double quranFontScale;
  final QuranViewMode defaultQuranView;
  final MushafScrollDirection mushafScrollDirection;
  final bool keepScreenAwake;
  final bool tajweedEnabled;
  final bool hapticsEnabled;
  final bool autoAdvanceZikr;
  final bool autoResetDailyAzkar;
  final bool twoPageSpread;
  final String readingReciterId;
  final int listeningReciterId;
  final ReminderConfig morningReminder;
  final ReminderConfig eveningReminder;
  final ReminderConfig sleepReminder;
  final ReminderConfig wirdReminder;
  final ReminderConfig fridayKahfReminder;

  Locale get locale => Locale(localeCode);
  bool get isArabic => localeCode == 'ar';

  NoorSettings copyWith({
    String? localeCode,
    NoorThemeMode? themeMode,
    NoorArabicFont? arabicFont,
    double? fontScale,
    double? quranFontScale,
    QuranViewMode? defaultQuranView,
    MushafScrollDirection? mushafScrollDirection,
    bool? keepScreenAwake,
    bool? tajweedEnabled,
    bool? hapticsEnabled,
    bool? autoAdvanceZikr,
    bool? autoResetDailyAzkar,
    bool? twoPageSpread,
    String? readingReciterId,
    int? listeningReciterId,
    ReminderConfig? morningReminder,
    ReminderConfig? eveningReminder,
    ReminderConfig? sleepReminder,
    ReminderConfig? wirdReminder,
    ReminderConfig? fridayKahfReminder,
  }) {
    return NoorSettings(
      localeCode: localeCode ?? this.localeCode,
      themeMode: themeMode ?? this.themeMode,
      arabicFont: arabicFont ?? this.arabicFont,
      fontScale: fontScale ?? this.fontScale,
      quranFontScale: quranFontScale ?? this.quranFontScale,
      defaultQuranView: defaultQuranView ?? this.defaultQuranView,
      mushafScrollDirection:
          mushafScrollDirection ?? this.mushafScrollDirection,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      tajweedEnabled: tajweedEnabled ?? this.tajweedEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      autoAdvanceZikr: autoAdvanceZikr ?? this.autoAdvanceZikr,
      autoResetDailyAzkar: autoResetDailyAzkar ?? this.autoResetDailyAzkar,
      twoPageSpread: twoPageSpread ?? this.twoPageSpread,
      readingReciterId: readingReciterId ?? this.readingReciterId,
      listeningReciterId: listeningReciterId ?? this.listeningReciterId,
      morningReminder: morningReminder ?? this.morningReminder,
      eveningReminder: eveningReminder ?? this.eveningReminder,
      sleepReminder: sleepReminder ?? this.sleepReminder,
      wirdReminder: wirdReminder ?? this.wirdReminder,
      fridayKahfReminder: fridayKahfReminder ?? this.fridayKahfReminder,
    );
  }

  Map<String, dynamic> toJson() => {
        'localeCode': localeCode,
        'themeMode': themeMode.name,
        'arabicFont': arabicFont.name,
        'fontScale': fontScale,
        'quranFontScale': quranFontScale,
        'defaultQuranView': defaultQuranView.name,
        'mushafScrollDirection': mushafScrollDirection.name,
        'keepScreenAwake': keepScreenAwake,
        'tajweedEnabled': tajweedEnabled,
        'hapticsEnabled': hapticsEnabled,
        'autoAdvanceZikr': autoAdvanceZikr,
        'autoResetDailyAzkar': autoResetDailyAzkar,
        'twoPageSpread': twoPageSpread,
        'readingReciterId': readingReciterId,
        'listeningReciterId': listeningReciterId,
        'morningReminder': morningReminder.toJson(),
        'eveningReminder': eveningReminder.toJson(),
        'sleepReminder': sleepReminder.toJson(),
        'wirdReminder': wirdReminder.toJson(),
        'fridayKahfReminder': fridayKahfReminder.toJson(),
      };

  static NoorSettings fromJson(Map<String, dynamic> json) {
    final themeStr = json['themeMode'] as String?;
    final fontStr = json['arabicFont'] as String?;
    final viewStr = json['defaultQuranView'] as String?;
    final scrollStr = json['mushafScrollDirection'] as String?;
    return NoorSettings(
      localeCode: (json['localeCode'] == 'en') ? 'en' : 'ar',
      themeMode: NoorThemeMode.values.firstWhere(
        (m) => m.name == themeStr,
        orElse: () => NoorThemeMode.dark,
      ),
      arabicFont: NoorArabicFont.values.firstWhere(
        (f) => f.name == fontStr,
        orElse: () => NoorArabicFont.ibmPlex,
      ),
      fontScale: ((json['fontScale'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.85, 1.50),
      quranFontScale: ((json['quranFontScale'] as num?)?.toDouble() ?? 1.0)
          .clamp(NoorSettings.minQuranFontScale, NoorSettings.maxQuranFontScale),
      defaultQuranView: QuranViewMode.values.firstWhere(
        (v) => v.name == viewStr,
        orElse: () => QuranViewMode.mushaf,
      ),
      mushafScrollDirection: MushafScrollDirection.values.firstWhere(
        (d) => d.name == scrollStr,
        orElse: () => MushafScrollDirection.horizontal,
      ),
      keepScreenAwake: json['keepScreenAwake'] as bool? ?? true,
      tajweedEnabled: json['tajweedEnabled'] as bool? ?? false,
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      autoAdvanceZikr: json['autoAdvanceZikr'] as bool? ?? true,
      autoResetDailyAzkar: json['autoResetDailyAzkar'] as bool? ?? true,
      twoPageSpread: json['twoPageSpread'] as bool? ?? true,
      readingReciterId:
          (json['readingReciterId'] as String?) ?? 'minshawi_murattal',
      listeningReciterId: (json['listeningReciterId'] as num?)?.toInt() ?? 112,
      morningReminder: ReminderConfig.fromJson(
        json['morningReminder'],
        defaultEnabled: false,
        defaultHour: 6,
        defaultMinute: 30,
      ),
      eveningReminder: ReminderConfig.fromJson(
        json['eveningReminder'],
        defaultEnabled: false,
        defaultHour: 16,
        defaultMinute: 30,
      ),
      sleepReminder: ReminderConfig.fromJson(
        json['sleepReminder'],
        defaultEnabled: false,
        defaultHour: 22,
        defaultMinute: 0,
      ),
      wirdReminder: ReminderConfig.fromJson(
        json['wirdReminder'],
        defaultEnabled: false,
        defaultHour: 20,
        defaultMinute: 0,
      ),
      fridayKahfReminder: ReminderConfig.fromJson(
        json['fridayKahfReminder'],
        defaultEnabled: false,
        defaultHour: 9,
        defaultMinute: 0,
      ),
    );
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final settingsProvider =
    NotifierProvider<SettingsController, NoorSettings>(SettingsController.new);

class SettingsController extends Notifier<NoorSettings> {
  static const _kLocale = 'noor.locale';
  static const _kTheme = 'noor.theme';
  static const _kArabicFont = 'noor.arabicFont';
  static const _kFontScale = 'noor.fontScale';
  static const _kQuranFontScale = 'noor.quranFontScale';
  static const _kQuranView = 'noor.defaultQuranView';
  static const _kScrollDirection = 'noor.mushafScrollDirection';
  static const _kKeepAwake = 'noor.keepScreenAwake';
  static const _kTajweed = 'noor.tajweedEnabled';
  static const _kHaptics = 'noor.hapticsEnabled';
  static const _kAutoAdvance = 'noor.autoAdvanceZikr';
  static const _kAutoResetAzkar = 'noor.autoResetDailyAzkar';
  static const _kTwoPage = 'noor.twoPageSpread';
  static const _kReadingReciterId = 'noor.readingReciterId';
  static const _kListeningReciterId = 'noor.listeningReciterId';

  SharedPreferences? get _prefs => ref.read(sharedPreferencesProvider);

  @override
  NoorSettings build() {
    final p = ref.read(sharedPreferencesProvider);
    if (p == null) return const NoorSettings();
    final themeStr = p.getString(_kTheme);
    final fontStr = p.getString(_kArabicFont);
    final viewStr = p.getString(_kQuranView);
    final scrollStr = p.getString(_kScrollDirection);
    return NoorSettings(
      localeCode: p.getString(_kLocale) == 'en' ? 'en' : 'ar',
      themeMode: NoorThemeMode.values.firstWhere(
        (m) => m.name == themeStr,
        orElse: () => NoorThemeMode.dark,
      ),
      arabicFont: NoorArabicFont.values.firstWhere(
        (f) => f.name == fontStr,
        orElse: () => NoorArabicFont.ibmPlex,
      ),
      fontScale: (p.getDouble(_kFontScale) ?? 1.0).clamp(0.85, 1.50),
      quranFontScale: (p.getDouble(_kQuranFontScale) ?? 1.0).clamp(
        NoorSettings.minQuranFontScale,
        NoorSettings.maxQuranFontScale,
      ),
      defaultQuranView: QuranViewMode.values.firstWhere(
        (v) => v.name == viewStr,
        orElse: () => QuranViewMode.mushaf,
      ),
      mushafScrollDirection: MushafScrollDirection.values.firstWhere(
        (d) => d.name == scrollStr,
        orElse: () => MushafScrollDirection.horizontal,
      ),
      keepScreenAwake: p.getBool(_kKeepAwake) ?? true,
      tajweedEnabled: p.getBool(_kTajweed) ?? false,
      hapticsEnabled: p.getBool(_kHaptics) ?? true,
      autoAdvanceZikr: p.getBool(_kAutoAdvance) ?? true,
      autoResetDailyAzkar: p.getBool(_kAutoResetAzkar) ?? true,
      twoPageSpread: p.getBool(_kTwoPage) ?? true,
      readingReciterId: p.getString(_kReadingReciterId) ?? 'minshawi_murattal',
      listeningReciterId: p.getInt(_kListeningReciterId) ?? 112,
      morningReminder: _readReminder(p, 'morning', 6, 30),
      eveningReminder: _readReminder(p, 'evening', 16, 30),
      sleepReminder: _readReminder(p, 'sleep', 22, 0),
      wirdReminder: _readReminder(p, 'wird', 20, 0),
      fridayKahfReminder: _readReminder(p, 'friday_kahf', 9, 0),
    );
  }

  ReminderConfig _readReminder(
    SharedPreferences p,
    String key,
    int defH,
    int defM,
  ) {
    return ReminderConfig(
      enabled: p.getBool('noor.rem.$key.enabled') ?? false,
      hour: p.getInt('noor.rem.$key.hour') ?? defH,
      minute: p.getInt('noor.rem.$key.minute') ?? defM,
    );
  }

  void _saveReminder(String key, ReminderConfig cfg) {
    final p = _prefs;
    if (p == null) return;
    unawaited(p.setBool('noor.rem.$key.enabled', cfg.enabled));
    unawaited(p.setInt('noor.rem.$key.hour', cfg.hour));
    unawaited(p.setInt('noor.rem.$key.minute', cfg.minute));
  }

  void setLocale(String code) {
    final normalized = code == 'en' ? 'en' : 'ar';
    state = state.copyWith(localeCode: normalized);
    unawaited(_prefs?.setString(_kLocale, normalized));
  }

  void setThemeMode(NoorThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    unawaited(_prefs?.setString(_kTheme, mode.name));
  }

  void setArabicFont(NoorArabicFont font) {
    state = state.copyWith(arabicFont: font);
    unawaited(_prefs?.setString(_kArabicFont, font.name));
  }

  void setFontScale(double value) {
    final clamped = value.clamp(0.85, 1.50);
    state = state.copyWith(fontScale: clamped);
    unawaited(_prefs?.setDouble(_kFontScale, clamped));
  }

  void setQuranFontScale(double value) {
    final clamped = value.clamp(
      NoorSettings.minQuranFontScale,
      NoorSettings.maxQuranFontScale,
    );
    state = state.copyWith(quranFontScale: clamped);
    unawaited(_prefs?.setDouble(_kQuranFontScale, clamped));
  }

  void setDefaultQuranView(QuranViewMode mode) {
    state = state.copyWith(defaultQuranView: mode);
    unawaited(_prefs?.setString(_kQuranView, mode.name));
  }

  void setMushafScrollDirection(MushafScrollDirection direction) {
    state = state.copyWith(mushafScrollDirection: direction);
    unawaited(_prefs?.setString(_kScrollDirection, direction.name));
  }

  void setKeepScreenAwake(bool enabled) {
    state = state.copyWith(keepScreenAwake: enabled);
    unawaited(_prefs?.setBool(_kKeepAwake, enabled));
    if (!kIsWeb) {
      try {
        unawaited(WakelockPlus.toggle(enable: enabled));
      } catch (_) {}
    }
  }

  void setTajweedEnabled(bool enabled) {
    state = state.copyWith(tajweedEnabled: enabled);
    unawaited(_prefs?.setBool(_kTajweed, enabled));
  }

  void setHapticsEnabled(bool enabled) {
    state = state.copyWith(hapticsEnabled: enabled);
    unawaited(_prefs?.setBool(_kHaptics, enabled));
  }

  void setAutoAdvanceZikr(bool enabled) {
    state = state.copyWith(autoAdvanceZikr: enabled);
    unawaited(_prefs?.setBool(_kAutoAdvance, enabled));
  }

  void setAutoResetDailyAzkar(bool enabled) {
    state = state.copyWith(autoResetDailyAzkar: enabled);
    unawaited(_prefs?.setBool(_kAutoResetAzkar, enabled));
  }

  void setTwoPageSpread(bool enabled) {
    state = state.copyWith(twoPageSpread: enabled);
    unawaited(_prefs?.setBool(_kTwoPage, enabled));
  }

  void setReadingReciterId(String id) {
    state = state.copyWith(readingReciterId: id);
    unawaited(_prefs?.setString(_kReadingReciterId, id));
  }

  void setListeningReciterId(int id) {
    state = state.copyWith(listeningReciterId: id);
    unawaited(_prefs?.setInt(_kListeningReciterId, id));
  }

  void updateReminder(String key, ReminderConfig cfg) {
    switch (key) {
      case 'morning':
        state = state.copyWith(morningReminder: cfg);
        _schedule(LocalNotificationsService.idMorning, cfg,
            'نور • أذكار الصباح', 'حان وقت أذكار الصباح');
        break;
      case 'evening':
        state = state.copyWith(eveningReminder: cfg);
        _schedule(LocalNotificationsService.idEvening, cfg,
            'نور • أذكار المساء', 'حان وقت أذكار المساء');
        break;
      case 'sleep':
        state = state.copyWith(sleepReminder: cfg);
        _schedule(LocalNotificationsService.idSleep, cfg,
            'نور • أذكار النوم', 'لا تنسَ أذكار النوم قبل الراحة');
        break;
      case 'wird':
        state = state.copyWith(wirdReminder: cfg);
        _schedule(LocalNotificationsService.idDailyWird, cfg,
            'نور • الورد اليومي', 'موعد تلاوة وردك اليومي من القرآن الكريم');
        break;
      case 'friday_kahf':
        state = state.copyWith(fridayKahfReminder: cfg);
        unawaited(LocalNotificationsService.instance.scheduleWeeklyFriday(
          id: LocalNotificationsService.idFridayKahf,
          enabled: cfg.enabled,
          time: cfg.time,
          title: 'نور • سورة الكهف',
          body: 'جمعة مباركة — لا تنسَ قراءة سورة الكهف',
        ));
        break;
    }
    _saveReminder(key, cfg);
  }

  void _schedule(int id, ReminderConfig cfg, String title, String body) {
    if (cfg.enabled) {
      unawaited(LocalNotificationsService.instance.requestPermissions());
    }
    unawaited(LocalNotificationsService.instance.scheduleDaily(
      id: id,
      enabled: cfg.enabled,
      time: cfg.time,
      title: title,
      body: body,
    ));
  }

  void restoreFromJson(Map<String, dynamic> json) {
    final restored = NoorSettings.fromJson(json);
    state = restored;
    final p = _prefs;
    if (p == null) return;
    unawaited(p.setString(_kLocale, restored.localeCode));
    unawaited(p.setString(_kTheme, restored.themeMode.name));
    unawaited(p.setString(_kArabicFont, restored.arabicFont.name));
    unawaited(p.setDouble(_kFontScale, restored.fontScale));
    unawaited(p.setDouble(_kQuranFontScale, restored.quranFontScale));
    unawaited(p.setString(_kQuranView, restored.defaultQuranView.name));
    unawaited(p.setString(_kScrollDirection, restored.mushafScrollDirection.name));
    unawaited(p.setBool(_kKeepAwake, restored.keepScreenAwake));
    unawaited(p.setBool(_kTajweed, restored.tajweedEnabled));
    unawaited(p.setBool(_kHaptics, restored.hapticsEnabled));
    unawaited(p.setBool(_kAutoAdvance, restored.autoAdvanceZikr));
    unawaited(p.setBool(_kAutoResetAzkar, restored.autoResetDailyAzkar));
    unawaited(p.setBool(_kTwoPage, restored.twoPageSpread));
    unawaited(p.setString(_kReadingReciterId, restored.readingReciterId));
    unawaited(p.setInt(_kListeningReciterId, restored.listeningReciterId));
    _saveReminder('morning', restored.morningReminder);
    _saveReminder('evening', restored.eveningReminder);
    _saveReminder('sleep', restored.sleepReminder);
    _saveReminder('wird', restored.wirdReminder);
    _saveReminder('friday_kahf', restored.fridayKahfReminder);
  }
}
