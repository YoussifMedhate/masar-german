import 'content_part2.dart';
import 'content_part3.dart';
import 'content_part4.dart';
import 'content_part5.dart';
import 'content_part6.dart';
import 'model.dart';

/// Lessons 1-9. Every video id below is from the Shehata Deutsch A1 playlist
/// (https://www.youtube.com/playlist?list=PLOLEcgfCxrf-_aFPd2gnBsHfA066_Ka0M).
const a1Part1 = <Lesson>[
    Lesson(
      id: 'a1-l1',
      number: 1,
      title: 'الحروف والنطق',
      subtitle: 'Das Alphabet',
      goal: 'تطلع الحروف الألمانية صح، وتعرف الحاجات اللي بتلغبط المصريين في النطق.',
      videos: [
        Video(
          'Mr97reuPZ34',
          'قواعد نطق الحروف الألمانية من الألف إلى الياء (تحديث شامل)',
          1491,
          primary: true,
        ),
        Video(
          'KXpMQG8rDLc',
          'تعلم الأبجدية الألمانية والنطق الصحيح للمبتدئين A1 — Das Alphabet',
          549,
        ),
        Video(
          'LQ8mF19odeY',
          'أسرار نطق الألمانية للمبتدئين وقواعد الحروف والمركبات A1',
          505,
        ),
        Video(
          'vwRzKasowzM',
          'الأبجدية الألمانية للمبتدئين خطوة بخطوة — الجزء الثالث',
          488,
        ),
        Video(
          'U5XK_MG2XaA',
          'دليلك الأول للنجاح في دراسة الألماني واكتساب اللغة من الصفر',
          187,
        ),
      ],
      notes: [
        Note('الأبجدية', [
          '26 حرف زي الإنجليزي، وزيهم 4 حروف زيادة: ä ö ü ß.',
          'ß بتتقرا زي s قوية، وبتيجي بعد حرف متحرك طويل: Straße.',
          'الأسماء كلها بتتكتب بحرف كبير: das Haus, die Frau, der Mann.',
        ]),
        Note('الحروف اللي بتلغبط', [
          'الحرف w بينطق ڤ زي Wasser، والحرف v بينطق ف زي Vater.',
          'الحرف z بينطق تس زي Zahl، والحرف s في أول الكلمة بينطق ز زي Sonne.',
          'ch = خ أو ش خفيفة، و sch = ش.',
          'ei = آي (eins)، ie = إي طويلة (sie)، eu/äu = أوي (neun).',
          'لو الكلمة بتبدأ بـ sp/st بتنطق شپ/شت: sprechen, Straße.',
        ]),
        Note('إزاي تتمرن', [
          'اتفرج على الفيديو الأول كامل مرة، وبعدها رجّع الحروف اللي حسّيت إنك مش ثابت فيها.',
          'اتكلم بصوت عالي مع الفيديو. النطق بيتظبط بالتكرار مش بالحفظ.',
        ]),
      ],
      words: [
        Word('das Alphabet', 'الأبجدية'),
        Word('der Buchstabe', 'الحرف',
            example: 'Der Buchstabe B ist einfach.',
            exampleAr: 'حرف الـB سهل.'),
        Word('das Wort', 'الكلمة',
            example: 'Das Wort ist lang.', exampleAr: 'الكلمة طويلة.'),
        Word('die Sprache', 'اللغة'),
        Word('sprechen', 'يتكلم',
            example: 'Ich spreche Arabisch.', exampleAr: 'أنا بتكلم عربي.'),
        Word('hören', 'يسمع'),
        Word('lesen', 'يقرأ'),
        Word('schreiben', 'يكتب'),
        Word('der Name', 'الاسم',
            example: 'Mein Name ist Ali.', exampleAr: 'اسمي علي.'),
        Word('die Straße', 'الشارع'),
      ],
    ),
    Lesson(
      id: 'a1-l2',
      number: 2,
      title: 'التحيات وتقديم نفسك',
      subtitle: 'Sich vorstellen',
      goal: 'تسلّم على حد بالألماني وتقول اسمك ومنين إنت.',
      videos: [
        Video(
          'PdcTJh0FpYA',
          'تعلم كيف تقدم نفسك بالألمانية بسهولة وشكل رسمي وغير رسمي A1',
          369,
          primary: true,
        ),
      ],
      notes: [
        Note('التحية حسب الوقت', [
          'Guten Morgen قبل الظهر، Guten Tag في النهار، Guten Abend بالليل.',
          'Gute Nacht بتتقال قبل النوم بس، مش تحية دخول.',
        ]),
        Note('الوداع', [
          'Tschüss للصحاب والأهل.',
          'Auf Wiedersehen للرسمي، وفي الشغل والأماكن الرسمية.',
        ]),
        Note('تقديم نفسك في 4 جمل', [
          'Ich heiße … — اسمي …',
          'Ich bin … — أنا … (اسمك أو صفتك).',
          'Ich komme aus Ägypten. — أنا من مصر.',
          'Ich wohne in Kairo. — أنا ساكن في القاهرة.',
        ]),
        Note('أدب الكلام', [
          'bitte = لو سمحت، وكمان بتتقال ردًا على الشكر.',
          'danke = شكرًا. الرد: Bitte schön.',
        ]),
      ],
      words: [
        Word('Hallo', 'أهلاً'),
        Word('Guten Morgen', 'صباح الخير'),
        Word('Guten Tag', 'نهارك سعيد'),
        Word('Guten Abend', 'مساء الخير'),
        Word('Gute Nacht', 'تصبح على خير'),
        Word('Tschüss', 'سلام (وداع غير رسمي)'),
        Word('Auf Wiedersehen', 'إلى اللقاء (رسمي)'),
        Word('bitte', 'لو سمحت / العفو'),
        Word('danke', 'شكرًا'),
        Word('ja', 'أيوه'),
        Word('nein', 'لا'),
        Word('heißen', 'يتسمى',
            example: 'Ich heiße Sara.', exampleAr: 'اسمي سارة.'),
        Word('kommen aus', 'أصله من',
            example: 'Ich komme aus Ägypten.', exampleAr: 'أنا من مصر.'),
        Word('wohnen', 'يسكن',
            example: 'Ich wohne in Kairo.',
            exampleAr: 'أنا ساكن في القاهرة.'),
      ],
    ),
    Lesson(
      id: 'a1-l3',
      number: 3,
      title: 'الضمائر وفعل sein',
      subtitle: 'Personalpronomen und sein',
      goal: 'تبني أول جملة كاملة: أنا كويس، أنا تعبان، أنا من مصر.',
      videos: [
        Video(
          'PCOqyv2UaMg',
          'سر الضمائر الشخصية وفعل الكينونة (sein) للمبتدئين A1',
          471,
          primary: true,
        ),
        Video(
          'y_1QmPiz43c',
          'مراجعة شاملة للمبتدئين A1: الضمائر الشخصية وأفعال sein و haben',
          996,
        ),
      ],
      notes: [
        Note('الضمائر', [
          'ich أنا، du أنت (لصاحبك)، er هو، sie هي، es للمحايد.',
          'wir إحنا، ihr أنتم (لأصحابك)، sie هم، Sie حضرتك (رسمي، بحرف كبير دايمًا).',
          'du للقريب، Sie للرسمي. متخلطهمش في نفس الكلام.',
        ]),
        Note('فعل sein — يكون', [
          'ich bin, du bist, er/sie/es ist.',
          'wir sind, ihr seid, sie/Sie sind.',
          'sein فعل شاذ، فبيتحفظ زي ما هو مش بيتقاس عليه.',
        ]),
        Note('ترتيب الجملة', [
          'الفعل التاني دايمًا في الجملة العادية: Ich bin müde.',
          'مع من (aus): Ich bin aus Ägypten. = أنا من مصر.',
        ]),
      ],
      words: [
        Word('ich', 'أنا'),
        Word('du', 'أنت'),
        Word('er', 'هو'),
        Word('sie', 'هي'),
        Word('es', 'هو/هي (للمحايد)'),
        Word('wir', 'إحنا'),
        Word('ihr', 'أنتم'),
        Word('sie (Plural)', 'هم'),
        Word('Sie', 'حضرتك (رسمي)'),
        Word('sein', 'يكون',
            example: 'Ich bin Student.', exampleAr: 'أنا طالب.'),
        Word('gut', 'كويس',
            example: 'Das ist gut.', exampleAr: 'ده كويس.'),
        Word('müde', 'تعبان',
            example: 'Ich bin müde.', exampleAr: 'أنا تعبان.'),
        Word('aus', 'من (بلد)',
            example: 'Ich bin aus Ägypten.', exampleAr: 'أنا من مصر.'),
      ],
    ),
    Lesson(
      id: 'a1-l4',
      number: 4,
      title: 'فعل haben والعيلة',
      subtitle: 'Verb haben',
      goal: 'تقول عندك إيه ومعاك مين، وتنفي بكل سهولة.',
      videos: [
        Video(
          'jy0DJMBfAp8',
          'شرح مفصل لفعل الملكية في اللغة الألمانية (Verb haben) للمبتدئين A1',
          380,
          primary: true,
        ),
      ],
      notes: [
        Note('فعل haben — يملك', [
          'ich habe, du hast, er/sie/es hat.',
          'wir haben, ihr habt, sie/Sie haben.',
        ]),
        Note('النفي بـ kein', [
          'kein مع المذكر والمحايد، keine مع المؤنث والجمع.',
          'Ich habe kein Buch. — معايا كتابش.',
          'Ich habe keine Zeit. — معايا وقتش.',
        ]),
        Note('خد بالك', [
          'العمر بالألماني بفعل sein مش haben: Ich bin zwanzig Jahre alt.',
          'السؤال: Hast du …? / Haben Sie …?',
        ]),
      ],
      words: [
        Word('haben', 'يملك / عنده',
            example: 'Ich habe ein Buch.', exampleAr: 'معايا كتاب.'),
        Word('der Bruder', 'الأخ'),
        Word('die Schwester', 'الأخت'),
        Word('der Vater', 'الأب'),
        Word('die Mutter', 'الأم'),
        Word('das Kind', 'الطفل'),
        Word('die Familie', 'العيلة'),
        Word('das Buch', 'الكتاب'),
        Word('der Freund', 'الصاحب'),
        Word('kein', 'ولا / مش (نفي)'),
        Word('das Jahr', 'السنة'),
        Word('alt', 'قديم / كبير في السن'),
      ],
    ),
    Lesson(
      id: 'a1-l5',
      number: 5,
      title: 'الأرقام',
      subtitle: 'Die Zahlen',
      goal: 'تعدّ للألف، وتقول عمرك ورقم تليفونك.',
      videos: [
        Video(
          '_bLDjA5gPdk',
          'تعلم الأرقام والأعداد باللغة الألمانية خطوة بخطوة — Die Zahlen',
          399,
          primary: true,
        ),
        Video(
          'w1uSf4GQmhE',
          'Die Zahlen bis 1000 — الأرقام حتى الألف باللغة الألمانية',
          593,
        ),
      ],
      notes: [
        Note('من 1 لـ12', [
          'eins, zwei, drei, vier, fünf, sechs, sieben, acht, neun, zehn, elf, zwölf.',
          'اللي بيتحفظ مرة واحدة، ومنه يتبني الباقي.',
        ]),
        Note('من 13 لـ19', [
          'الرقم + zehn: dreizehn, vierzehn, fünfzehn.',
          'ما عدا: sechzehn (مش sechszehn)، siebzehn (مش siebenzehn).',
        ]),
        Note('من 20 لفوق', [
          'الألماني بيقول الرقم الصغير الأول: einundzwanzig = واحد وعشرين.',
          'hundert = مية، tausend = ألف.',
          'السؤال: Wie viel? — Wie alt bist du? — Ich bin zwanzig Jahre alt.',
        ]),
      ],
      words: [
        Word('eins', 'واحد'),
        Word('zwei', 'اتنين'),
        Word('drei', 'تلاتة'),
        Word('vier', 'أربعة'),
        Word('fünf', 'خمسة'),
        Word('sechs', 'ستة'),
        Word('sieben', 'سبعة'),
        Word('acht', 'تمانية'),
        Word('neun', 'تسعة'),
        Word('zehn', 'عشرة'),
        Word('elf', 'حداشر'),
        Word('zwölf', 'اتناشر'),
        Word('zwanzig', 'عشرين'),
        Word('hundert', 'مية'),
        Word('die Zahl', 'الرقم'),
        Word('wie viel', 'قد إيه'),
      ],
    ),
    Lesson(
      id: 'a1-l6',
      number: 6,
      title: 'البيانات الشخصية',
      subtitle: 'Wer sind Sie?',
      goal: 'تدي بياناتك وتفهم الأسئلة اللي بتتسأل في أي تعارف أو مكتب.',
      videos: [
        Video(
          'dF05wevF-vs',
          'البيانات الشخصية باللغة الألمانية وكيفية التعريف بالنفس — Wer sind Sie?',
          495,
          primary: true,
        ),
        Video(
          'T2tie68KqH8',
          'تعلم كيف تقول من أين أنت بالألمانية',
          451,
        ),
        Video(
          'tfX4-kOsIPU',
          'Der Beruf — السؤال عن المهنة أو الوظيفة بالألمانية',
          492,
        ),
        Video(
          '_AlyfPK64pg',
          'Wo wohnen Sie? السؤال عن العنوان باللغة الألمانية',
          391,
        ),
      ],
      notes: [
        Note('الأسئلة الستة', [
          'Wie heißen Sie? = إسمك إيه؟',
          'Woher kommen Sie? = إنت منين؟',
          'Wo wohnen Sie? = ساكن فين؟',
          'Wie alt sind Sie? = عندك كام سنة؟',
          'Was machen Sie? = بتشتغل إيه؟',
        ]),
        Note('رسمي وغير رسمي', [
          'du: Wie heißt du? — Woher kommst du?',
          'Sie: Wie heißen Sie? — Woher kommen Sie?',
          'السؤال الرسمي بيزود en على الفعل وبيلغي الـ st.',
        ]),
        Note('الأدوات الثلاثة: wo, woher, wohin', [
          'wo = فين (ساكن). woher = منين (جاي من). wohin = رايح فين.',
          'Wo wohnst du? — Ich wohne in Kairo.',
          'Woher kommst du? — Ich komme aus Ägypten.',
        ]),
      ],
      words: [
        Word('die Adresse', 'العنوان'),
        Word('die Stadt', 'المدينة', example: 'Ich wohne in einer großen Stadt.', exampleAr: 'أنا ساكن في مدينة كبيرة.'),
        Word('das Land', 'البلد'),
        Word('die Postleitzahl', 'الرمز البريدي'),
        Word('die Telefonnummer', 'رقم التليفون'),
        Word('der Beruf', 'المهنة', example: 'Was ist Ihr Beruf?', exampleAr: 'مهنتك إيه؟'),
        Word('der Student', 'الطالب'),
        Word('die Studentin', 'الطالبة'),
        Word('ledig', 'أعزب'),
        Word('verheiratet', 'متجوز'),
        Word('geboren', 'مولود'),
        Word('woher', 'منين'),
        Word('wo', 'فين'),
        Word('wie', 'إزاي'),
      ],
    ),
    Lesson(
      id: 'a1-l7',
      number: 7,
      title: 'أدوات الاستفهام',
      subtitle: 'Fragewörter',
      goal: 'تسأل أي سؤال تحتاجه، وتعرف شكل السؤال الألماني.',
      videos: [
        Video(
          '2qZqoCs6bmc',
          'أدوات الاستفهام في اللغة الألمانية وتطبيقاتها — Fragewörter',
          437,
          primary: true,
        ),
      ],
      notes: [
        Note('الأساسية', [
          'wer = مين، was = إيه، wo = فين، wann = إمتى.',
          'warum = ليه، wie = إزاي.',
          'كلها بتبدأ بحرف w، وده أسهل طريقة تفتكرها.',
        ]),
        Note('wie + صفة', [
          'wie viel = قد إيه (فلوس أو كمية).',
          'wie alt = كام سنة، wie lange = قد إيه وقت، wie oft = كل قد إيه.',
        ]),
        Note('شكل السؤال', [
          'أداة الاستفهام الأول، وبعدها الفعل: Wo wohnst du?',
          'Wann kommst du? — Warum lernst du Deutsch?',
        ]),
      ],
      words: [
        Word('wer', 'مين'),
        Word('was', 'إيه'),
        Word('wann', 'إمتى'),
        Word('warum', 'ليه'),
        Word('wie viel', 'قد إيه'),
        Word('wie alt', 'كام سنة'),
        Word('wie lange', 'قد إيه وقت'),
        Word('wie oft', 'كل قد إيه'),
        Word('welche', 'أنهي'),
        Word('wohin', 'رايح فين'),
        Word('die Frage', 'السؤال'),
        Word('die Antwort', 'الإجابة'),
        Word('fragen', 'يسأل', example: 'Ich frage den Lehrer.', exampleAr: 'أنا بسأل المدرس.'),
        Word('antworten', 'يرد'),
      ],
    ),
    Lesson(
      id: 'a1-l8',
      number: 8,
      title: 'بناء الجملة',
      subtitle: 'Der Satzbau',
      goal: 'تركّب جملة صح، وتسأل، وتنفي من غير ما تلخبط ترتيب الكلام.',
      videos: [
        Video(
          '-ILOIoyrnPc',
          'Der Satzbau (1) تعلم بناء وتركيب جملة باللغة الألمانية',
          454,
          primary: true,
        ),
        Video(
          '5954hlBSh90',
          'Der Satzbau in der deutschen Grammatik — الجزء 2',
          515,
        ),
      ],
      notes: [
        Note('الفعل تاني دايمًا', [
          'Ich lerne Deutsch. — الفعل lerne في المكان التاني.',
          'لو بدأت بزمن: Heute lerne ich Deutsch. الفعل بيفضل تاني.',
        ]),
        Note('السؤال بتبديل', [
          'Du lernst Deutsch. = Lernst du Deutsch?',
          'الفعل بيطلع أول الجملة، والباقي زي ما هو.',
        ]),
        Note('النفي', [
          'nicht للنفي العام: Ich lerne nicht.',
          'kein/keine للاسم: Ich habe kein Geld.',
        ]),
        Note('الفعل التاني في الآخر', [
          'مع الفعل المساعد (können, müssen, wollen) الفعل الأصلي بيروح آخر الجملة.',
          'Ich kann Deutsch sprechen. — أنا أقدر أتكلم ألماني.',
        ]),
      ],
      words: [
        Word('lernen', 'يتعلم', example: 'Ich lerne Deutsch.', exampleAr: 'أنا بتعلم ألماني.'),
        Word('arbeiten', 'يشتغل'),
        Word('gehen', 'يروح'),
        Word('kommen', 'يجي'),
        Word('machen', 'يعمل', example: 'Was machst du?', exampleAr: 'بتعمل إيه؟'),
        Word('heute', 'النهاردة'),
        Word('morgen', 'بكرة'),
        Word('oft', 'كتير'),
        Word('immer', 'دايمًا'),
        Word('nicht', 'مش (نفي)'),
        Word('auch', 'كمان'),
        Word('aber', 'بس / لكن'),
        Word('und', 'و'),
        Word('oder', 'أو'),
      ],
    ),
    Lesson(
      id: 'a1-l9',
      number: 9,
      title: 'der, die oder das',
      subtitle: 'Der Artikel',
      goal: 'تعرف أداة الاسم، لأنها هي اللي بتحدد شكل الجملة كلها.',
      videos: [
        Video(
          'nVEo8fBUWqI',
          'Der Artikel (1) الأداة في اللغة الألمانية',
          1136,
          primary: true,
        ),
        Video(
          '5onJrdKsHJw',
          'Der Artikel (2) — الارتكل في اللغة الألمانية',
          1174,
        ),
        Video(
          'G8q_8LqbIU8',
          'der, die oder das? الطريقة المبسطة لاختيار الأرتكل',
          1453,
        ),
      ],
      notes: [
        Note('تلات أدوات', [
          'der للمذكر، die للمؤنث، das للمحايد.',
          'الجمع دايمًا die، مهما كان الاسم مفرده إيه.',
        ]),
        Note('علامات بتساعد', [
          'لو الاسم بينتهي بواحدة من دول: -ung, -heit, -keit, -schaft فالأداة die.',
          'ولو بينتهي بواحدة من دول: -chen, -lein فالأداة das.',
          'ولو بينتهي بـ -er (لأشخاص أو أدوات) فالأداة der غالبًا.',
        ]),
        Note('مش قاعدة كاملة', [
          'مفيش قاعدة بتغطي كل الأسماء، فاتعلم الاسم مع أداته من أول مرة: der Tisch, die Tür, das Fenster.',
          'مع النكرة: ein/kein للمذكر والمحايد، eine/keine للمؤنث.',
        ]),
      ],
      words: [
        Word('der Tisch', 'الترابيزة'),
        Word('die Tür', 'الباب'),
        Word('das Fenster', 'الشباك'),
        Word('das Haus', 'البيت'),
        Word('die Wohnung', 'الشقة'),
        Word('das Zimmer', 'الأوضة'),
        Word('der Stuhl', 'الكرسي'),
        Word('das Bett', 'السرير'),
        Word('die Küche', 'المطبخ'),
        Word('das Bad', 'الحمام'),
        Word('der Schrank', 'الدولاب'),
        Word('das Bild', 'الصورة'),
        Word('die Wand', 'الحيطة'),
        Word('der Boden', 'الأرض'),
      ],
    ),
];

/// The whole A1 path, in teaching order, covering every available video in the
/// playlist (102 videos; 7 entries in the playlist are private or deleted).
const levelA1 = Level(
  code: 'A1',
  title: 'A1 — البداية',
  line: 'من أول حرف لحد امتحان A1 كامل.',
  lessons: [
    ...a1Part1,
    ...a1Part2,
    ...a1Part3,
    ...a1Part4,
    ...a1Part5,
    ...a1Part6,
  ],
);

const levels = [levelA1];
