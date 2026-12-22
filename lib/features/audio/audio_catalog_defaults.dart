import 'audio_models.dart';

final List<int> _all114Surahs = List<int>.generate(114, (i) => i + 1);

/// Default Listening Mode reciter (`mp3quran.net`): محمد صديق المنشاوي.
const int defaultListeningReciterId = 112;

/// Default Reading Page (Ayah-by-Ayah) reciter (`everyayah.com`): محمد صديق المنشاوي (مرتل).
const String defaultReadingReciterId = 'minshawi_murattal';

/// All 15 live-verified `everyayah.com` HTTPS reciters for Ayah-by-Ayah playback
/// while reading in Mushaf & Surah modes.
const List<AyahReciterItem> defaultAyahReciters = [
  AyahReciterItem(
    id: 'minshawi_murattal',
    nameAr: 'محمد صديق المنشاوي',
    nameEn: 'Mohammed Siddiq Al-Minshawi',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Minshawy_Murattal_128kbps',
  ),
  AyahReciterItem(
    id: 'minshawi_mujawwad',
    nameAr: 'محمد صديق المنشاوي',
    nameEn: 'Mohammed Siddiq Al-Minshawi',
    styleAr: 'مجود',
    styleEn: 'Mujawwad',
    subfolder: 'Minshawy_Mujawwad_192kbps',
  ),
  AyahReciterItem(
    id: 'husary',
    nameAr: 'محمود خليل الحصري',
    nameEn: 'Mahmoud Khalil Al-Husary',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Husary_128kbps',
  ),
  AyahReciterItem(
    id: 'husary_muallim',
    nameAr: 'محمود خليل الحصري',
    nameEn: 'Mahmoud Khalil Al-Husary',
    styleAr: 'المصحف المعلم',
    styleEn: 'Teacher (Muallim)',
    subfolder: 'Husary_Muallim_128kbps',
  ),
  AyahReciterItem(
    id: 'alafasy',
    nameAr: 'مشاري راشد العفاسي',
    nameEn: 'Mishary Rashid Alafasy',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Alafasy_128kbps',
  ),
  AyahReciterItem(
    id: 'abdulbasit_murattal',
    nameAr: 'عبدالباسط عبدالصمد',
    nameEn: 'Abdulbasit Abdulsamad',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Abdul_Basit_Murattal_192kbps',
  ),
  AyahReciterItem(
    id: 'abdulbasit_mujawwad',
    nameAr: 'عبدالباسط عبدالصمد',
    nameEn: 'Abdulbasit Abdulsamad',
    styleAr: 'مجود',
    styleEn: 'Mujawwad',
    subfolder: 'Abdul_Basit_Mujawwad_128kbps',
  ),
  AyahReciterItem(
    id: 'sudais',
    nameAr: 'عبدالرحمن السديس',
    nameEn: 'Abdulrahman Al-Sudais',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Abdurrahmaan_As-Sudais_192kbps',
  ),
  AyahReciterItem(
    id: 'muaiqly',
    nameAr: 'ماهر المعيقلي',
    nameEn: 'Maher Al-Muaiqly',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'MaherAlMuaiqly128kbps',
  ),
  AyahReciterItem(
    id: 'ghamdi',
    nameAr: 'سعد الغامدي',
    nameEn: 'Saad Al-Ghamdi',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Ghamadi_40kbps',
  ),
  AyahReciterItem(
    id: 'shuraim',
    nameAr: 'سعود الشريم',
    nameEn: 'Saud Al-Shuraim',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Saood_ash-Shuraym_128kbps',
  ),
  AyahReciterItem(
    id: 'dosari',
    nameAr: 'ياسر الدوسري',
    nameEn: 'Yasser Al-Dosari',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Yasser_Ad-Dussary_128kbps',
  ),
  AyahReciterItem(
    id: 'shatri',
    nameAr: 'أبو بكر الشاطري',
    nameEn: 'Abu Bakr Al-Shatri',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Abu_Bakr_Ash-Shaatree_128kbps',
  ),
  AyahReciterItem(
    id: 'qatami',
    nameAr: 'ناصر القطامي',
    nameEn: 'Nasser Alqatami',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'Nasser_Alqatami_128kbps',
  ),
  AyahReciterItem(
    id: 'ajmy',
    nameAr: 'أحمد بن علي العجمي',
    nameEn: 'Ahmad Al-Ajmy',
    styleAr: 'مرتل',
    styleEn: 'Murattal',
    subfolder: 'ahmed_ibn_ali_al_ajamy_128kbps',
  ),
];

AyahReciterItem ayahReciterById(String id) {
  for (final r in defaultAyahReciters) {
    if (r.id == id) return r;
  }
  return defaultAyahReciters.first;
}

/// Verified offline fallback catalog of 15 renowned `mp3quran.net` reciters
/// (HTTPS CDN servers verified live) — led by Mohammed Siddiq Al-Minshawi.
final List<ReciterItem> defaultMp3QuranReciters = [
  ReciterItem(
    id: 112,
    nameAr: 'محمد صديق المنشاوي',
    nameEn: 'Mohammed Siddiq Al-Minshawi',
    moshafs: [
      MoshafItem(
        id: 10924,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r4/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 123,
    nameAr: 'مشاري العفاسي',
    nameEn: 'Mishary Alafasy',
    moshafs: [
      MoshafItem(
        id: 123,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 118,
    nameAr: 'محمود خليل الحصري',
    nameEn: 'Mahmoud Khalil Al-Hussary',
    moshafs: [
      MoshafItem(
        id: 332,
        name: 'حفص عن عاصم - المصحف المعلم',
        server: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r6/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 51,
    nameAr: 'عبدالباسط عبدالصمد',
    nameEn: 'Abdulbasit Abdulsamad',
    moshafs: [
      MoshafItem(
        id: 53,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 102,
    nameAr: 'ماهر المعيقلي',
    nameEn: 'Maher Al Meaqli',
    moshafs: [
      MoshafItem(
        id: 133,
        name: 'حفص عن عاصم - مجود',
        server: 'https://cdn.mp3quran.net/audio/maher-muaiqly/r3/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 54,
    nameAr: 'عبدالرحمن السديس',
    nameEn: 'Abdulrahman Al-Sudais',
    moshafs: [
      MoshafItem(
        id: 54,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/abdulrahman-sudais/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 30,
    nameAr: 'سعد الغامدي',
    nameEn: 'Saad Al-Ghamdi',
    moshafs: [
      MoshafItem(
        id: 30,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 31,
    nameAr: 'سعود الشريم',
    nameEn: 'Saud Al-Shuraim',
    moshafs: [
      MoshafItem(
        id: 31,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/saud-shuraim/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 92,
    nameAr: 'ياسر الدوسري',
    nameEn: 'Yasser Al-Dosari',
    moshafs: [
      MoshafItem(
        id: 92,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 86,
    nameAr: 'ناصر القطامي',
    nameEn: 'Nasser Alqatami',
    moshafs: [
      MoshafItem(
        id: 86,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/nasser-qatami/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 4,
    nameAr: 'شيخ أبو بكر الشاطري',
    nameEn: 'Abu Bakr Al-Shatri',
    moshafs: [
      MoshafItem(
        id: 4,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/abubakr-shatri/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 5,
    nameAr: 'أحمد بن علي العجمي',
    nameEn: 'Ahmad Al-Ajmy',
    moshafs: [
      MoshafItem(
        id: 5,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/ahmad-ajmi/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 62,
    nameAr: 'عبدالله عواد الجهني',
    nameEn: 'Abdullah Al-Johany',
    moshafs: [
      MoshafItem(
        id: 62,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/abdullah-juhani/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 1,
    nameAr: 'إبراهيم الأخضر',
    nameEn: 'Ibrahim Al-Akdar',
    moshafs: [
      MoshafItem(
        id: 1,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/ibrahim-akhdar/r1/',
        surahs: _all114Surahs,
      ),
    ],
  ),
  ReciterItem(
    id: 178,
    nameAr: 'إبراهيم الدوسري',
    nameEn: 'Ibrahim Al-Dosari',
    moshafs: [
      MoshafItem(
        id: 232,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/ibrahim-dosari/r2/',
        surahs: _all114Surahs,
      ),
    ],
  ),
];

/// Curated 24/7 live HTTPS Holy Quran Radio stations modeled on
/// `quran.com/ar/radio` and `mp3quran.net/radios`.
const List<RadioStationItem> defaultQuranRadioStations = [
  RadioStationItem(
    id: 99001,
    nameAr: 'إذاعة القرآن الكريم — القاهرة (مصر)',
    nameEn: 'Holy Quran Radio — Cairo (Egypt)',
    url: 'https://stream.radiojar.com/8s5u5tpdtwzuv',
    isCurated: true,
  ),
  RadioStationItem(
    id: 109082,
    nameAr: 'إذاعة القرآن الكريم — السعودية',
    nameEn: 'Holy Quran Radio — Saudi Arabia',
    url: 'https://stream.radiojar.com/0tpy1h0kxtzuv',
    isCurated: true,
  ),
  RadioStationItem(
    id: 108,
    nameAr: 'الإذاعة العامة — متنوعة لكبار القراء',
    nameEn: 'Popular Recitations (General)',
    url: 'https://backup.qurango.net/radio/mix',
    isCurated: true,
  ),
  RadioStationItem(
    id: 123,
    nameAr: 'تراتيل قصيرة متميزة',
    nameEn: 'Short Beautiful Recitations',
    url: 'https://backup.qurango.net/radio/tarateel',
    isCurated: true,
  ),
  RadioStationItem(
    id: 109,
    nameAr: 'تلاوات خاشعة',
    nameEn: 'Humble & Heartfelt Recitations',
    url: 'https://backup.qurango.net/radio/salma',
    isCurated: true,
  ),
  RadioStationItem(
    id: 115,
    nameAr: 'سورة البقرة — لعدد من القراء',
    nameEn: 'Surah Al-Baqarah (24/7)',
    url: 'https://backup.qurango.net/radio/albaqarah',
    isCurated: true,
  ),
  RadioStationItem(
    id: 109060,
    nameAr: 'سورة الملك — بث متواصل',
    nameEn: 'Surah Al-Mulk (24/7)',
    url: 'https://backup.qurango.net/radio/Surah_Al-Mulk',
    isCurated: true,
  ),
  RadioStationItem(
    id: 116,
    nameAr: 'تفسير القرآن الكريم',
    nameEn: 'Quran Tafsir Radio',
    url: 'https://backup.qurango.net/radio/tafseer',
    isCurated: true,
  ),
  RadioStationItem(
    id: 10904,
    nameAr: 'المختصر في تفسير القرآن الكريم',
    nameEn: 'Al-Mukhtasar Tafsir Radio',
    url: 'https://backup.qurango.net/radio/mukhtasartafsir',
    isCurated: true,
  ),
  RadioStationItem(
    id: 114,
    nameAr: 'الرقية الشرعية',
    nameEn: 'Ruqyah Shariah Radio',
    url: 'https://backup.qurango.net/radio/roqiah',
    isCurated: true,
  ),
  RadioStationItem(
    id: 10906,
    nameAr: 'أذكار الصباح',
    nameEn: 'Morning Azkar Radio',
    url: 'https://backup.qurango.net/radio/athkar_sabah',
    isCurated: true,
  ),
  RadioStationItem(
    id: 10907,
    nameAr: 'أذكار المساء',
    nameEn: 'Evening Azkar Radio',
    url: 'https://backup.qurango.net/radio/athkar_masa',
    isCurated: true,
  ),
  RadioStationItem(
    id: 79,
    nameAr: 'إذاعة مشاري العفاسي',
    nameEn: 'Mishary Alafasy Radio',
    url: 'https://backup.qurango.net/radio/mishary_alafasi',
  ),
  RadioStationItem(
    id: 74,
    nameAr: 'إذاعة محمود خليل الحصري',
    nameEn: 'Mahmoud Khalil Al-Husary Radio',
    url: 'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
  ),
  RadioStationItem(
    id: 69,
    nameAr: 'إذاعة محمد صديق المنشاوي',
    nameEn: 'Mohammed Siddiq Al-Minshawi Radio',
    url: 'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi',
  ),
  RadioStationItem(
    id: 30,
    nameAr: 'إذاعة عبدالباسط عبدالصمد (مجود)',
    nameEn: 'Abdulbasit Abdulsamad (Mujawwad)',
    url: 'https://backup.qurango.net/radio/abdulbasit_abdulsamad_mojawwad',
  ),
  RadioStationItem(
    id: 63,
    nameAr: 'إذاعة ماهر المعيقلي',
    nameEn: 'Maher Al-Muaiqly Radio',
    url: 'https://backup.qurango.net/radio/maher',
  ),
  RadioStationItem(
    id: 33,
    nameAr: 'إذاعة عبدالرحمن السديس',
    nameEn: 'Abdur-Rahman Al-Sudais Radio',
    url: 'https://backup.qurango.net/radio/abdulrahman_alsudaes',
  ),
  RadioStationItem(
    id: 2,
    nameAr: 'إذاعة أبو بكر الشاطري',
    nameEn: 'Abu Bakr Al-Shatri Radio',
    url: 'https://backup.qurango.net/radio/shaik_abu_bakr_al_shatri',
  ),
  RadioStationItem(
    id: 3,
    nameAr: 'إذاعة أحمد العجمي',
    nameEn: 'Ahmad Al-Ajmy Radio',
    url: 'https://backup.qurango.net/radio/ahmad_alajmy',
  ),
];
