import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_controller.dart';
import 'azkar_controller.dart';

@immutable
class AccountabilityItem {
  const AccountabilityItem({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.points,
    this.azkarCategoryId,
    this.prayerKey,
    this.countKeyPrefix,
    this.subtitleAr = '',
    this.subtitleEn = '',
    this.opensMushaf = false,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final int points;
  final String? azkarCategoryId;
  final String? prayerKey;
  final String? countKeyPrefix;
  final String subtitleAr;
  final String subtitleEn;
  final bool opensMushaf;

  bool get hasAzkar => azkarCategoryId != null;
  String titleFor(bool isArabic) => isArabic ? titleAr : titleEn;
  String subtitleFor(bool isArabic) => isArabic ? subtitleAr : subtitleEn;
}

@immutable
class AccountabilitySection {
  const AccountabilitySection({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.iconKey,
    required this.items,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String iconKey;
  final List<AccountabilityItem> items;

  String titleFor(bool isArabic) => isArabic ? titleAr : titleEn;
}

/// Complete offline **جدول المحاسبة اليومية** modeled after Amgad Samir's
/// accountability checklist (8 sections, 34 items, 74 points, 19 Azkar/Dua links).
/// Zero external links — all Azkar collections open locally inside Noor.
const List<AccountabilitySection> kAccountabilitySections = [
  AccountabilitySection(
    id: 'fajr',
    titleAr: 'الفجر',
    titleEn: 'Fajr',
    iconKey: 'wb_twilight_rounded',
    items: [
      AccountabilityItem(
        id: 'fajr_waking',
        titleAr: 'أذكار الاستيقاظ',
        titleEn: 'Waking Azkar',
        points: 2,
        azkarCategoryId: 'waking',
      ),
      AccountabilityItem(
        id: 'fajr_sunnah_before',
        titleAr: 'السنة القبلية',
        titleEn: 'Sunnah Before',
        points: 2,
        subtitleAr: 'ركعتان قبل الفجر',
        subtitleEn: '2 rak\'ah before Fajr',
      ),
      AccountabilityItem(
        id: 'fajr_jamaah',
        titleAr: 'الجماعة الأولى',
        titleEn: 'Congregation',
        points: 2,
        subtitleAr: 'في المسجد',
        subtitleEn: 'In congregation',
      ),
      AccountabilityItem(
        id: 'fajr_after_prayer',
        titleAr: 'أذكار بعد الصلاة',
        titleEn: 'After Prayer',
        points: 2,
        azkarCategoryId: 'after_prayer',
        prayerKey: 'fajr',
        countKeyPrefix: 'acc_fajr',
      ),
      AccountabilityItem(
        id: 'fajr_morning_azkar',
        titleAr: 'أذكار الصباح',
        titleEn: 'Morning Azkar',
        points: 2,
        azkarCategoryId: 'morning',
      ),
      AccountabilityItem(
        id: 'fajr_duha',
        titleAr: 'الضحى ٤ ركعات',
        titleEn: 'Duha (4 Rak\'ah)',
        points: 2,
        subtitleAr: 'صلاة الأوابين',
        subtitleEn: 'Morning voluntary',
      ),
    ],
  ),
  AccountabilitySection(
    id: 'dhuhr',
    titleAr: 'الظهر',
    titleEn: 'Dhuhr',
    iconKey: 'wb_sunny_rounded',
    items: [
      AccountabilityItem(
        id: 'dhuhr_sunnah_before',
        titleAr: 'السنة القبلية ٤ ركعات',
        titleEn: 'Sunnah Before (4)',
        points: 2,
        subtitleAr: '٤ ركعات قبل الظهر',
        subtitleEn: '4 rak\'ah before',
      ),
      AccountabilityItem(
        id: 'dhuhr_jamaah',
        titleAr: 'الجماعة الأولى',
        titleEn: 'Congregation',
        points: 2,
        subtitleAr: 'في المسجد',
        subtitleEn: 'In congregation',
      ),
      AccountabilityItem(
        id: 'dhuhr_after_prayer',
        titleAr: 'أذكار بعد الصلاة',
        titleEn: 'After Prayer',
        points: 2,
        azkarCategoryId: 'after_prayer',
        prayerKey: 'dhuhr',
        countKeyPrefix: 'acc_dhuhr',
      ),
      AccountabilityItem(
        id: 'dhuhr_sunnah_after',
        titleAr: 'السنة البعدية',
        titleEn: 'Sunnah After',
        points: 2,
        subtitleAr: 'ركعتان بعد الظهر',
        subtitleEn: '2 rak\'ah after',
      ),
    ],
  ),
  AccountabilitySection(
    id: 'asr',
    titleAr: 'العصر',
    titleEn: 'Asr',
    iconKey: 'light_mode_rounded',
    items: [
      AccountabilityItem(
        id: 'asr_jamaah',
        titleAr: 'الجماعة الأولى',
        titleEn: 'Congregation',
        points: 2,
        subtitleAr: 'في المسجد',
        subtitleEn: 'In congregation',
      ),
      AccountabilityItem(
        id: 'asr_after_prayer',
        titleAr: 'أذكار بعد الصلاة',
        titleEn: 'After Prayer',
        points: 2,
        azkarCategoryId: 'after_prayer',
        prayerKey: 'asr',
        countKeyPrefix: 'acc_asr',
      ),
      AccountabilityItem(
        id: 'asr_evening_azkar',
        titleAr: 'أذكار المساء',
        titleEn: 'Evening Azkar',
        points: 2,
        azkarCategoryId: 'evening',
      ),
    ],
  ),
  AccountabilitySection(
    id: 'maghrib',
    titleAr: 'المغرب',
    titleEn: 'Maghrib',
    iconKey: 'nights_stay_rounded',
    items: [
      AccountabilityItem(
        id: 'maghrib_jamaah',
        titleAr: 'الجماعة الأولى',
        titleEn: 'Congregation',
        points: 2,
        subtitleAr: 'في المسجد',
        subtitleEn: 'In congregation',
      ),
      AccountabilityItem(
        id: 'maghrib_after_prayer',
        titleAr: 'أذكار بعد الصلاة',
        titleEn: 'After Prayer',
        points: 2,
        azkarCategoryId: 'after_prayer',
        prayerKey: 'maghrib',
        countKeyPrefix: 'acc_maghrib',
      ),
      AccountabilityItem(
        id: 'maghrib_sunnah_after',
        titleAr: 'السنة البعدية',
        titleEn: 'Sunnah After',
        points: 2,
        subtitleAr: 'ركعتان بعد المغرب',
        subtitleEn: '2 rak\'ah after',
      ),
    ],
  ),
  AccountabilitySection(
    id: 'isha',
    titleAr: 'العشاء',
    titleEn: 'Isha',
    iconKey: 'dark_mode_rounded',
    items: [
      AccountabilityItem(
        id: 'isha_jamaah',
        titleAr: 'الجماعة الأولى',
        titleEn: 'Congregation',
        points: 2,
        subtitleAr: 'في المسجد',
        subtitleEn: 'In congregation',
      ),
      AccountabilityItem(
        id: 'isha_after_prayer',
        titleAr: 'أذكار بعد الصلاة',
        titleEn: 'After Prayer',
        points: 2,
        azkarCategoryId: 'after_prayer',
        prayerKey: 'isha',
        countKeyPrefix: 'acc_isha',
      ),
      AccountabilityItem(
        id: 'isha_sunnah_after',
        titleAr: 'السنة البعدية',
        titleEn: 'Sunnah After',
        points: 2,
        subtitleAr: 'ركعتان بعد العشاء',
        subtitleEn: '2 rak\'ah after',
      ),
    ],
  ),
  AccountabilitySection(
    id: 'qiyam',
    titleAr: 'قيام الليل والوتر',
    titleEn: 'Night Prayer & Witr',
    iconKey: 'auto_awesome_rounded',
    items: [
      AccountabilityItem(
        id: 'qiyam_two_rakaat',
        titleAr: 'ركعتان قيام ليل',
        titleEn: 'Qiyam (2 Rak\'ah)',
        points: 4,
        subtitleAr: 'في الثلث الأخير',
        subtitleEn: 'Late night prayer',
      ),
      AccountabilityItem(
        id: 'qiyam_wird',
        titleAr: 'الورد (ربعين)',
        titleEn: 'Night Wird (2 Hizb¼)',
        points: 4,
        opensMushaf: true,
      ),
      AccountabilityItem(
        id: 'qiyam_witr',
        titleAr: 'الوتر',
        titleEn: 'Witr Prayer',
        points: 1,
        azkarCategoryId: 'witr_qunut',
      ),
    ],
  ),
  AccountabilitySection(
    id: 'quran_fasting',
    titleAr: 'القرآن والصيام',
    titleEn: 'Quran & Fasting',
    iconKey: 'menu_book_rounded',
    items: [
      AccountabilityItem(
        id: 'quran_hifz_half',
        titleAr: 'حفظ نصف صفحة',
        titleEn: 'Memorize ½ Page',
        points: 2,
        opensMushaf: true,
      ),
      AccountabilityItem(
        id: 'quran_read_six_quarters',
        titleAr: 'قراءة ستة أرباع',
        titleEn: 'Read 6 Quarters',
        points: 2,
        opensMushaf: true,
      ),
      AccountabilityItem(
        id: 'fasting_mon_thu',
        titleAr: 'الصيام (الاثنين والخميس)',
        titleEn: 'Fasting (Mon/Thu)',
        points: 5,
        azkarCategoryId: 'fasting_duas',
      ),
    ],
  ),
  AccountabilitySection(
    id: 'misc_azkar',
    titleAr: 'أذكار متنوعة',
    titleEn: 'Everyday Sunnah Azkar',
    iconKey: 'spa_rounded',
    items: [
      AccountabilityItem(
        id: 'misc_restroom',
        titleAr: 'الخلاء',
        titleEn: 'Restroom',
        points: 2,
        azkarCategoryId: 'restroom',
      ),
      AccountabilityItem(
        id: 'misc_clothing',
        titleAr: 'لبس الثوب وخلعه',
        titleEn: 'Clothing',
        points: 2,
        azkarCategoryId: 'clothing',
      ),
      AccountabilityItem(
        id: 'misc_wudu',
        titleAr: 'الوضوء',
        titleEn: 'Wudu',
        points: 2,
        azkarCategoryId: 'wudu',
      ),
      AccountabilityItem(
        id: 'misc_home',
        titleAr: 'دخول المنزل والخروج',
        titleEn: 'Home In/Out',
        points: 2,
        azkarCategoryId: 'home_entry',
      ),
      AccountabilityItem(
        id: 'misc_mosque',
        titleAr: 'المسجد دخول وخروج',
        titleEn: 'Mosque In/Out',
        points: 2,
        azkarCategoryId: 'mosque_entry',
      ),
      AccountabilityItem(
        id: 'misc_walking',
        titleAr: 'المشي إلى المسجد',
        titleEn: 'Walk to Mosque',
        points: 2,
        azkarCategoryId: 'walking_mosque',
      ),
      AccountabilityItem(
        id: 'misc_food',
        titleAr: 'الأكل والشرب',
        titleEn: 'Food & Drink',
        points: 2,
        azkarCategoryId: 'food_drink',
      ),
      AccountabilityItem(
        id: 'misc_riding',
        titleAr: 'الركوب',
        titleEn: 'Riding',
        points: 2,
        azkarCategoryId: 'riding',
      ),
      AccountabilityItem(
        id: 'misc_sleep',
        titleAr: 'قبل النوم',
        titleEn: 'Before Sleep',
        points: 2,
        azkarCategoryId: 'sleep',
      ),
    ],
  ),
];

final int kAccountabilityTotalPoints = kAccountabilitySections
    .expand((s) => s.items)
    .fold<int>(0, (sum, item) => sum + item.points);

final int kAccountabilityTotalItems =
    kAccountabilitySections.expand((s) => s.items).length;

@immutable
class AccountabilityState {
  const AccountabilityState({
    required this.selectedDateKey,
    required this.todayKey,
    required this.completedByDate,
  });

  final String selectedDateKey;
  final String todayKey;
  final Map<String, Set<String>> completedByDate;

  Set<String> get selectedCompleted =>
      completedByDate[selectedDateKey] ?? const <String>{};

  bool isCompleted(String itemId) => selectedCompleted.contains(itemId);
  bool get isToday => selectedDateKey == todayKey;

  int get totalPoints => kAccountabilityTotalPoints;
  int get completedCount => selectedCompleted.length;

  int get earnedPoints {
    final done = selectedCompleted;
    var sum = 0;
    for (final section in kAccountabilitySections) {
      for (final item in section.items) {
        if (done.contains(item.id)) {
          sum += item.points;
        }
      }
    }
    return sum;
  }

  double get progress =>
      totalPoints == 0 ? 0.0 : (earnedPoints / totalPoints).clamp(0.0, 1.0);

  int get percentage => (progress * 100).round();

  DateTime get selectedDate {
    final parts = selectedDateKey.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d);
      }
    }
    return DateTime.now();
  }

  AccountabilityState copyWith({
    String? selectedDateKey,
    String? todayKey,
    Map<String, Set<String>>? completedByDate,
  }) {
    return AccountabilityState(
      selectedDateKey: selectedDateKey ?? this.selectedDateKey,
      todayKey: todayKey ?? this.todayKey,
      completedByDate: completedByDate ?? this.completedByDate,
    );
  }
}

final accountabilityProvider =
    NotifierProvider<AccountabilityController, AccountabilityState>(
  AccountabilityController.new,
);

class AccountabilityController extends Notifier<AccountabilityState> {
  static const _kData = 'noor.accountability.byDate';

  @override
  AccountabilityState build() {
    final today = todayLocalKey();
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs?.getString(_kData);
    if (raw == null || raw.isEmpty) {
      return AccountabilityState(
        selectedDateKey: today,
        todayKey: today,
        completedByDate: const {},
      );
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final mapped = <String, Set<String>>{};
      decoded.forEach((k, v) {
        if (v is List) {
          mapped[k] = v.map((e) => e.toString()).toSet();
        }
      });
      return AccountabilityState(
        selectedDateKey: today,
        todayKey: today,
        completedByDate: mapped,
      );
    } catch (_) {
      return AccountabilityState(
        selectedDateKey: today,
        todayKey: today,
        completedByDate: const {},
      );
    }
  }

  /// Toggles an item for the currently selected date. Returns the new checked state.
  bool toggleItem(String itemId) {
    final dateKey = state.selectedDateKey;
    final nextMap = Map<String, Set<String>>.from(state.completedByDate);
    final set = Set<String>.from(nextMap[dateKey] ?? const <String>{});
    final checked = !set.contains(itemId);
    if (checked) {
      set.add(itemId);
    } else {
      set.remove(itemId);
    }
    if (set.isEmpty) {
      nextMap.remove(dateKey);
    } else {
      nextMap[dateKey] = set;
    }
    state = state.copyWith(completedByDate: nextMap);
    _persist();
    return checked;
  }

  /// Marks an item as completed for the currently selected date (idempotent).
  void markItemCompleted(String itemId) {
    final dateKey = state.selectedDateKey;
    final existing = state.completedByDate[dateKey];
    if (existing != null && existing.contains(itemId)) return;
    final nextMap = Map<String, Set<String>>.from(state.completedByDate);
    final set = Set<String>.from(existing ?? const <String>{})..add(itemId);
    nextMap[dateKey] = set;
    state = state.copyWith(completedByDate: nextMap);
    _persist();
  }

  void selectDate(DateTime date) {
    state = state.copyWith(selectedDateKey: todayLocalKey(date));
  }

  void stepDay(int delta) {
    final next = state.selectedDate.add(Duration(days: delta));
    state = state.copyWith(selectedDateKey: todayLocalKey(next));
  }

  void jumpToToday({DateTime? now}) {
    final today = todayLocalKey(now);
    state = state.copyWith(selectedDateKey: today, todayKey: today);
  }

  /// Automatically shifts the active view to the new day on midnight rollover
  /// while keeping past days saved in local history. Never touches Tasbih.
  void syncTodayIfRolledOver({DateTime? now}) {
    final today = todayLocalKey(now);
    if (state.todayKey != today) {
      final followToday = state.selectedDateKey == state.todayKey;
      state = state.copyWith(
        todayKey: today,
        selectedDateKey: followToday ? today : state.selectedDateKey,
      );
    }
  }

  void resetDate(String dateKey) {
    if (!state.completedByDate.containsKey(dateKey)) return;
    final nextMap = Map<String, Set<String>>.from(state.completedByDate)
      ..remove(dateKey);
    state = state.copyWith(completedByDate: nextMap);
    _persist();
  }

  void resetSelectedDate() => resetDate(state.selectedDateKey);

  void _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    final encodable = state.completedByDate
        .map((k, v) => MapEntry(k, v.toList(growable: false)));
    unawaited(prefs.setString(_kData, jsonEncode(encodable)));
  }
}
