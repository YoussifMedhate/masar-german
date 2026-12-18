/// Pairs of German words that differ in one sound, for ear training.
///
/// Each pair names the difference in Arabic, because a pair he cannot hear is
/// only useful once he knows what to listen for.
class MinimalPair {
  const MinimalPair({
    required this.a,
    required this.b,
    required this.aAr,
    required this.bAr,
    required this.why,
  });

  final String a;
  final String b;
  final String aAr;
  final String bAr;

  /// What separates the two words, in Arabic.
  final String why;
}

const minimalPairs = <MinimalPair>[
  MinimalPair(
    a: 'Stadt',
    b: 'Staat',
    aAr: 'مدينة',
    bAr: 'دولة',
    why: 'الـ a في Stadt قصيرة، وفي Staat طويلة: Stadt /ʃtat/ و Staat /ʃtaːt/.',
  ),
  MinimalPair(
    a: 'Bett',
    b: 'Beet',
    aAr: 'سرير',
    bAr: 'حوض زرع',
    why: 'الـ e في Bett قصيرة ومفتوحة، وفي Beet طويلة ومغلقة.',
  ),
  MinimalPair(
    a: 'Hund',
    b: 'Hut',
    aAr: 'كلب',
    bAr: 'قبعة',
    why: 'الفرق في آخر الكلمة: Hund بتنتهي بـ nd، و Hut بتنتهي بـ t.',
  ),
  MinimalPair(
    a: 'Bein',
    b: 'Wein',
    aAr: 'رجل',
    bAr: 'نبيت',
    why: 'الـ b في Bein نطقها /b/، والـ w في Wein نطقها /v/ زي ڤ.',
  ),
  MinimalPair(
    a: 'Kirche',
    b: 'Kirsche',
    aAr: 'كنيسة',
    bAr: 'كرزة',
    why: 'Kirche فيها /ç/ خفيفة، و Kirsche فيها /ʃ/ ش: كيرشِه.',
  ),
  MinimalPair(
    a: 'Tisch',
    b: 'Fisch',
    aAr: 'ترابيزة',
    bAr: 'سمكة',
    why: 'الفرق في أول حرف: Tisch بـ /t/، و Fisch بـ /f/.',
  ),
  MinimalPair(
    a: 'zehn',
    b: 'sehen',
    aAr: 'عشرة',
    bAr: 'يشوف',
    why: 'zehn بتبدأ بـ /ts/ تس، و sehen بـ /z/ ز.',
  ),
  MinimalPair(
    a: 'mir',
    b: 'wir',
    aAr: 'لي',
    bAr: 'إحنا',
    why: 'mir بـ /m/، و wir بـ /v/ زي ڤ.',
  ),
];
