/// A vocalized memorial supplication rotated fairly once per day alongside the
/// fixed dedication phrase (`نَرْجُو الدُّعَاءَ لِعَاصِمٍ بِالرَّحْمَةِ`).
class MemorialDua {
  const MemorialDua({
    required this.id,
    required this.bare,
    required this.vocalized,
  });

  final int id;
  final String bare;
  final String vocalized;
}

/// Six grammar-corrected, fully vocalized (بالتشكيل) memorial Duas rotated in a
/// fair deterministic 6-day cycle (`0 → 1 → 2 → 3 → 4 → 5 → 0`).
const List<MemorialDua> kMemorialDuas = [
  MemorialDua(
    id: 1,
    bare:
        'اللهم اغفر للمسلمين والمسلمات والمؤمنين والمؤمنات الأحياء منهم والأموات اللهم ضاعف لهم الحسنات وارفع لهم الدرجات وكفر عنهم السيئات',
    vocalized:
        'اللَّهُمَّ اغْفِرْ لِلْمُسْلِمِينَ وَالْمُسْلِمَاتِ وَالْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ الْأَحْيَاءِ مِنْهُمْ وَالْأَمْوَاتِ، اللَّهُمَّ ضَاعِفْ لَهُمُ الْحَسَنَاتِ، وَارْفَعْ لَهُمُ الدَّرَجَاتِ، وَكَفِّرْ عَنْهُمُ السَّيِّئَاتِ',
  ),
  MemorialDua(
    id: 2,
    bare:
        'اللهم ارحم المؤمنين والمؤمنات والمسلمين والمسلمات الأحياء منهم والأموات',
    vocalized:
        'اللَّهُمَّ ارْحَمِ الْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ وَالْمُسْلِمِينَ وَالْمُسْلِمَاتِ الْأَحْيَاءِ مِنْهُمْ وَالْأَمْوَاتِ',
  ),
  MemorialDua(
    id: 3,
    bare:
        'اللهم آنس وحشتهم وارحم غربتهم وتجاوز عن سيئاتهم واقبل منهم حسناتهم',
    vocalized:
        'اللَّهُمَّ آنِسْ وَحْشَتَهُمْ، وَارْحَمْ غُرْبَتَهُمْ، وَتَجَاوَزْ عَنْ سَيِّئَاتِهِمْ، وَاقْبَلْ مِنْهُمْ حَسَنَاتِهِمْ',
  ),
  MemorialDua(
    id: 4,
    bare:
        'اللهم نقهم من الذنوب والخطايا كما ينقى الثوب الأبيض من الدنس برحمتك يا أرحم الراحمين',
    vocalized:
        'اللَّهُمَّ نَقِّهِمْ مِنَ الذُّنُوبِ وَالْخَطَايَا كَمَا يُنَقَّى الثَّوْبُ الْأَبْيَضُ مِنَ الدَّنَسِ، بِرَحْمَتِكَ يَا أَرْحَمَ الرَّاحِمِينَ',
  ),
  MemorialDua(
    id: 5,
    bare:
        'اللهم اغفر للمؤمنين والمؤمنات وألف بين قلوبهم واجعل قلوبهم على قلوب أخيارهم اللهم ارفع درجاتهم في المهديين',
    vocalized:
        'اللَّهُمَّ اغْفِرْ لِلْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ، وَأَلِّفْ بَيْنَ قُلُوبِهِمْ، وَاجْعَلْ قُلُوبَهُمْ عَلَى قُلُوبِ أَخْيَارِهِمْ، اللَّهُمَّ ارْفَعْ دَرَجَاتِهِمْ فِي الْمَهْدِيِّينَ',
  ),
  MemorialDua(
    id: 6,
    bare:
        'اللهم اغفر لميتنا وارفع درجته في المهديين واخلفه في عقبه في الغابرين واغفر لنا وله يا رب العالمين وافسح له في قبره ونور له فيه يا رب العالمين',
    vocalized:
        'اللَّهُمَّ اغْفِرْ لِمَيِّتِنَا، وَارْفَعْ دَرَجَتَهُ فِي الْمَهْدِيِّينَ، وَاخْلُفْهُ فِي عَقِبِهِ فِي الْغَابِرِينَ، وَاغْفِرْ لَنَا وَلَهُ يَا رَبَّ الْعَالَمِينَ، وَافْسَحْ لَهُ فِي قَبْرِهِ، وَنَوِّرْ لَهُ فِيهِ يَا رَبَّ الْعَالَمِينَ',
  ),
];

/// Fixed UTC anchor date for the fair 6-day cycle.
final DateTime _kDuaEpochUtc = DateTime.utc(2026, 1, 1);

/// Returns a deterministic fair index (`0..5`) cycling through all 6 memorial
/// Duas once per calendar day with zero gaps or bias.
int dailyMemorialDuaIndex(DateTime date) {
  final utcDay = DateTime.utc(date.year, date.month, date.day);
  final days = utcDay.difference(_kDuaEpochUtc).inDays;
  final count = kMemorialDuas.length;
  return ((days % count) + count) % count;
}

/// Returns today's rotated [MemorialDua] based on local calendar date.
MemorialDua dailyMemorialDuaForDate(DateTime date) {
  return kMemorialDuas[dailyMemorialDuaIndex(date)];
}
