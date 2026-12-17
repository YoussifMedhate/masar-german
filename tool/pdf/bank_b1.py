"""The B1 grammar bank: twenty items per pattern topic, written once.

Same shape as A1 and A2. B1 stacks on A2, which stacks on A1, so a B1 item may
use any word the course has taught by that lesson.
"""

TOPICS = {}


def topic(title, lesson, upto, items=(), drill=False, allow=()):
    """One pattern topic. `upto` is the lesson number it first appears in."""
    TOPICS[title] = {
        "lesson": lesson,
        "upto": upto,
        "items": items,
        "drill": drill,
        "allow": set(allow),
    }


topic("نهايات المضارع في الألماني", "b1-l3", 3, drill=True, items=[
    ("فراغ", "ich arbeit__", "e"),
    ("فراغ", "du arbeit__", "est"),
    ("فراغ", "er arbeit__", "et"),
    ("فراغ", "wir arbeit__", "en"),
    ("فراغ", "ihr arbeit__", "et"),
    ("فراغ", "sie arbeit__", "en"),
    ("فراغ", "ich frühstück__", "e"),
    ("فراغ", "du frühstück__", "st"),
    ("فراغ", "er frühstück__", "t"),
    ("فراغ", "ich steh__ auf", "e"),
    ("فراغ", "du steh__ auf", "st"),
    ("فراغ", "er steh__ auf", "t"),
    ("فراغ", "wir steh__ auf", "en"),
    ("فراغ", "ihr steh__ auf", "t"),
    ("فراغ", "sie steh__ auf", "en"),
    ("فراغ", "ich fang__ an", "e"),
    ("فراغ", "du fäng__ an", "st"),
    ("فراغ", "er fäng__ an", "t"),
    ("فراغ", "ich erledig__", "e"),
    ("فراغ", "du erledig__", "st"),
])

topic("الأفعال المنفصلة عن البادئة", "b1-l3", 3, allow=("stehe", "fängt", "rufe", "ruft", "fangen", "an", "auf", "Geschäft", "später"), items=[
    ("فراغ", "Ich stehe um sieben Uhr _____.", "auf"),
    ("فراغ", "Er fängt um neun Uhr _____.", "an"),
    ("فراغ", "Wir stehen früh _____.", "auf"),
    ("فراغ", "Ich kaufe im Geschäft _____.", "ein"),
    ("فراغ", "Er ruft seine Mutter _____.", "an"),
    ("فراغ", "Sie macht das Fenster _____.", "auf"),
    ("فراغ", "Wir fangen jetzt _____.", "an"),
    ("اختيار", "Ich stehe um sieben Uhr _____.   (auf / an / ein)", "auf"),
    ("اختيار", "Er fängt um neun Uhr _____.   (an / auf / ein)", "an"),
    ("اختيار", "Ich rufe dich später _____.   (an / auf / aus)", "an"),
    ("ترتيب", "um / Ich / sieben / stehe / auf / Uhr", "Ich stehe um sieben Uhr auf."),
    ("ترتيب", "fängt / Er / neun / an / um / Uhr", "Er fängt um neun Uhr an."),
    ("ترجمة", "«بصحى الساعة سبعة.»", "Ich stehe um sieben Uhr auf."),
    ("ترجمة", "«هو بيبدأ الساعة تسعة.»", "Er fängt um neun Uhr an."),
    ("ترجمة", "«هتصل بك بعدين.»", "Ich rufe dich später an."),
    ("تحويل", "حوّل: Ich stehe auf. (الساعة سبعة)", "Ich stehe um sieben Uhr auf."),
    ("تحويل", "اعمل سؤال: Ich stehe um sieben Uhr auf.", "Wann stehst du auf?"),
    ("تصحيح", "صحّح: Ich aufstehe um sieben Uhr.", "Ich stehe um sieben Uhr auf."),
    ("تصحيح", "صحّح: Er anfängt um neun Uhr.", "Er fängt um neun Uhr an."),
    ("تصحيح", "صحّح: Ich anrufe dich später.", "Ich rufe dich später an."),
])

topic("ترتيب جملة اليوم", "b1-l3", 3, allow=("beginnt", "Wann", "stehst"), items=[
    ("فراغ", "Am Morgen _____ ich um sechs Uhr auf.", "stehe"),
    ("فراغ", "Um sieben Uhr _____ ich.", "frühstücke"),
    ("فراغ", "Nach dem Frühstück _____ ich zur Arbeit.", "gehe"),
    ("فراغ", "Am Abend _____ ich mich aus.", "ruhe"),
    ("فراغ", "Um acht Uhr _____ die Arbeit.", "beginnt"),
    ("فراغ", "Nach der Arbeit _____ ich Freunde.", "treffe"),
    ("فراغ", "Um zehn Uhr _____ ich ins Bett.", "gehe"),
    ("اختيار", "_____ Morgen stehe ich um sechs Uhr auf.   (Am / Im / Um)", "Am"),
    ("اختيار", "_____ sieben Uhr frühstücke ich.   (Um / Am / Im)", "Um"),
    ("اختيار", "Nach _____ Frühstück gehe ich zur Arbeit.   (dem / das / der)", "dem"),
    ("ترتيب", "Morgen / Am / ich / sechs / stehe / um / Uhr / auf", "Am Morgen stehe ich um sechs Uhr auf."),
    ("ترتيب", "der / Nach / Arbeit / ich / Freunde / treffe", "Nach der Arbeit treffe ich Freunde."),
    ("ترجمة", "«الصبح بصحى الساعة ستة.»", "Am Morgen stehe ich um sechs Uhr auf."),
    ("ترجمة", "«بعد الفطار بروح الشغل.»", "Nach dem Frühstück gehe ich zur Arbeit."),
    ("ترجمة", "«بعد الشغل بقابل أصحابي.»", "Nach der Arbeit treffe ich Freunde."),
    ("تحويل", "اعمل سؤال (Wann?): Ich stehe um sechs Uhr auf.", "Wann stehst du auf?"),
    ("تحويل", "انفي: Ich frühstücke um sieben Uhr.", "Ich frühstücke nicht um sieben Uhr."),
    ("تصحيح", "صحّح: Um Morgen stehe ich auf.", "Am Morgen stehe ich auf."),
    ("تصحيح", "صحّح: Nach dem Arbeit treffe ich Freunde.", "Nach der Arbeit treffe ich Freunde."),
    ("تصحيح", "صحّح: Ich frühstücke am sieben Uhr.", "Ich frühstücke um sieben Uhr."),
])

topic("الصفة مع السبب", "b1-l5", 5, allow=("spricht",), items=[
    ("فراغ", "Er ist zuverlässig, _____ er immer pünktlich ist.", "weil"),
    ("فراغ", "Sie ist hilfsbereit, _____ sie gern hilft.", "weil"),
    ("فراغ", "Er ist _____, deshalb hilft er immer.", "hilfsbereit"),
    ("فراغ", "Sie ist _____, deshalb hat sie keine Angst.", "selbstbewusst"),
    ("فراغ", "Er ist _____, deshalb fragt er immer.", "neugierig"),
    ("فراغ", "Sie ist _____, deshalb spricht sie nicht viel.", "schüchtern"),
    ("فراغ", "Er ist _____, deshalb arbeitet er viel.", "fleißig"),
    ("اختيار", "Er ist zuverlässig, _____ er immer pünktlich ist.   (weil / dass / ob)", "weil"),
    ("اختيار", "Sie ist _____, deshalb hat sie keine Angst.   (selbstbewusst / selbstbewusste / selbstbewusster)", "selbstbewusst"),
    ("اختيار", "Er ist _____, deshalb fragt er immer.   (neugierig / neugierige / neugieriger)", "neugierig"),
    ("ترتيب", "zuverlässig / Er / weil / ist / pünktlich / immer / ist / er", "Er ist zuverlässig, weil er immer pünktlich ist."),
    ("ترتيب", "hilfsbereit / Sie / gern / ist / hilft / weil / sie", "Sie ist hilfsbereit, weil sie gern hilft."),
    ("ترجمة", "«هو بيعتمد عليه لأنه دايمًا في المواعيد.»", "Er ist zuverlässig, weil er immer pünktlich ist."),
    ("ترجمة", "«هي خجولة عشان كده مش بتتكلم كتير.»", "Sie ist schüchtern, deshalb spricht sie nicht viel."),
    ("ترجمة", "«هو واثق من نفسه عشان كده مش خايف.»", "Er ist selbstbewusst, deshalb hat er keine Angst."),
    ("تحويل", "حوّل بـ weil: Er ist zuverlässig. Er ist immer pünktlich.", "Er ist zuverlässig, weil er immer pünktlich ist."),
    ("تحويل", "حوّل بـ deshalb: Sie ist schüchtern. Sie spricht nicht viel.", "Sie ist schüchtern, deshalb spricht sie nicht viel."),
    ("تصحيح", "صحّح: Er ist zuverlässig, weil er ist immer pünktlich.", "Er ist zuverlässig, weil er immer pünktlich ist."),
    ("تصحيح", "صحّح: Sie ist hilfsbereit, deshalb sie hilft gern.", "Sie ist hilfsbereit, deshalb hilft sie gern."),
    ("تصحيح", "صحّح: Er ist neugierig, weil fragt er immer.", "Er ist neugierig, deshalb fragt er immer."),
])

topic("حروف الجر مع المكان", "b1-l6", 6, allow=("Stock", "Zentrum"), items=[
    ("فراغ", "Die Wohnung liegt _____ dritten Stock.", "im"),
    ("فراغ", "Das Wohnzimmer ist _____ Erdgeschoss.", "im"),
    ("فراغ", "Die Wohnung ist _____ Zentrum.", "im"),
    ("فراغ", "Die Möbel stehen _____ Wohnzimmer.", "im"),
    ("فراغ", "Die Wohnung liegt _____ der Stadt.", "in"),
    ("فراغ", "Das Sofa steht _____ dem Balkon.", "auf"),
    ("فراغ", "Die Wohnung ist _____ Bahnhof.", "am"),
    ("اختيار", "Die Wohnung liegt _____ dritten Stock.   (im / am / um)", "im"),
    ("اختيار", "Das Sofa steht _____ dem Balkon.   (auf / in / an)", "auf"),
    ("اختيار", "Die Wohnung ist _____ Bahnhof.   (am / im / um)", "am"),
    ("ترتيب", "dritten / Die / im / liegt / Wohnung / Stock", "Die Wohnung liegt im dritten Stock."),
    ("ترتيب", "dem / Das / auf / Sofa / Balkon / steht", "Das Sofa steht auf dem Balkon."),
    ("ترجمة", "«الشقة في الدور التالت.»", "Die Wohnung liegt im dritten Stock."),
    ("ترجمة", "«الكنبة في البلكونة.»", "Das Sofa steht auf dem Balkon."),
    ("ترجمة", "«الشقة عند المحطة.»", "Die Wohnung ist am Bahnhof."),
    ("تحويل", "اعمل سؤال (Wo?): Die Wohnung liegt im dritten Stock.", "Wo liegt die Wohnung?"),
    ("تحويل", "اعمل سؤال (Wo?): Das Sofa steht auf dem Balkon.", "Wo steht das Sofa?"),
    ("تصحيح", "صحّح: Die Wohnung liegt in dritten Stock.", "Die Wohnung liegt im dritten Stock."),
    ("تصحيح", "صحّح: Das Sofa steht in dem Balkon.", "Das Sofa steht auf dem Balkon."),
    ("تصحيح", "صحّح: Die Wohnung ist im Bahnhof.", "Die Wohnung ist am Bahnhof."),
])

topic("إمتى Dativ وإمتى Akkusativ", "b1-l10", 10, allow=("mich", "mir", "dich", "dir", "sich", "uns", "euch", "zieht"), items=[
    ("فراغ", "Ich wasche _____.", "mich"),
    ("فراغ", "Ich wasche _____ die Hände.", "mir"),
    ("فراغ", "Er zieht _____ an.", "sich"),
    ("فراغ", "Sie setzt _____ auf das Sofa.", "sich"),
    ("فراغ", "Wir beeilen _____.", "uns"),
    ("فراغ", "Ich wasche _____ das Gesicht.", "mir"),
    ("فراغ", "Ihr unterhaltet _____.", "euch"),
    ("اختيار", "Ich wasche _____ die Hände.   (mir / mich / sich)", "mir"),
    ("اختيار", "Wir beeilen _____.   (uns / sich / euch)", "uns"),
    ("اختيار", "Sie setzt _____ auf das Sofa.   (sich / mich / dich)", "sich"),
    ("ترتيب", "die / mir / Ich / Hände / wasche", "Ich wasche mir die Hände."),
    ("ترتيب", "auf / Sie / das / sich / Sofa / setzt", "Sie setzt sich auf das Sofa."),
    ("ترجمة", "«بغسل إيديا.»", "Ich wasche mir die Hände."),
    ("ترجمة", "«هو بيلبس.»", "Er zieht sich an."),
    ("ترجمة", "«إحنا مستعجلين.»", "Wir beeilen uns."),
    ("تحويل", "حوّل: Ich wasche das Gesicht. (بضمير انعكاسي)", "Ich wasche mir das Gesicht."),
    ("تحويل", "انفي: Sie setzt sich auf das Sofa.", "Sie setzt sich nicht auf das Sofa."),
    ("تصحيح", "صحّح: Ich wasche mich die Hände.", "Ich wasche mir die Hände."),
    ("تصحيح", "صحّح: Wir beeilen sich.", "Wir beeilen uns."),
    ("تصحيح", "صحّح: Er zieht mich an.", "Er zieht sich an."),
])
