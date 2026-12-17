#!/usr/bin/env python3
"""Exercise items for the lesson books, built from the lesson files themselves.

Two rules drive everything here:

1. Every German sentence is checked against the vocabulary the level has taught
   up to that lesson. A word outside that set is not banned, it is translated
   inline right after itself, so a beginner can still read the sentence.
2. Items must work on paper: gap fill, choice, ordering, translation. Nothing
   that needs the phone.

Nothing is authored by hand per lesson, so the same rules apply to content that
does not exist yet.
"""

from __future__ import annotations

import json
import random
import re
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "assets" / "content"

# Words a beginner meets in the first minutes of any German course: articles,
# pronouns, auxiliaries, question words, numbers, and the connectives the
# lessons themselves use. They are treated as known at every level.
BASE = """
der die das den dem des ein eine einen einem einer eines
ich du er sie es wir ihr
bin bist ist sind seid habe hast hat haben habt
kann kannst können muss musst müssen will willst wollen soll sollst sollen darf darfst dürfen mag
werde wirst wird werden wird
und oder aber auch nicht kein keine keinen keinem
in im an am auf mit zu zum zur von vom bei aus für über unter vor nach
ins ans aufs
ist war sind waren
was wie wo wann warum wer welche welcher welches
ja nein bitte danke so
mein meine dein deine sein seine unser unsere
Ali Müller Berlin Kairo Ägypten Deutschland Deutsch Goethe
hier dort jetzt heute morgen gestern
sehr mehr viel viele gut gern
man sich
eins zwei drei vier fünf sechs sieben acht neun zehn elf zwölf
""".split()

TOKEN = re.compile(r"[A-Za-zÄÖÜäöüß]+(?:[-'][A-Za-zÄÖÜäöüß]+)?")


def normalise(word: str) -> str:
    return word.strip().strip(".,!?;:«»\"'()").lower()


@dataclass
class Level:
    code: str
    lessons: list[dict]
    #: The level below this one. An A2 lesson may use any A1 word: the course is
    #: cumulative, and a gate that forgot A1 would call «gehen» unknown.
    prior: "Level | None" = None

    @property
    def glossary(self) -> dict[str, str]:
        """Every German word the level knows, mapped to its Arabic meaning."""
        out: dict[str, str] = self.prior.glossary if self.prior else {}
        for lesson in self.lessons:
            for word in lesson.get("words", []):
                meaning = (word.get("ar") or "").strip()
                if not meaning:
                    continue
                for form in (word.get("de"), word.get("plural")):
                    if not form:
                        continue
                    for token in TOKEN.findall(form):
                        key = normalise(token)
                        if key and key not in out:
                            out[key] = meaning
        return out

    def known(self, upto: int) -> set[str]:
        """Everything taught up to and including lesson index `upto`."""
        words = self.prior.known(len(self.prior.lessons) - 1) if self.prior else {normalise(w) for w in BASE}
        for lesson in self.lessons[: upto + 1]:
            for word in lesson.get("words", []):
                for form in (word.get("de"), word.get("plural")):
                    for token in TOKEN.findall(form or ""):
                        key = normalise(token)
                        if key:
                            words.add(key)
        return words

    def is_known(self, token: str, known: set[str]) -> bool:
        """A known word counts in its inflected forms too.

        The word lists hold lemmas («wohnen»), the sentences hold forms
        («wohnt»), so a plain set lookup would call half the lesson unknown.
        """
        key = normalise(token)
        if not key or key in known:
            return True
        # Compare stems, not whole words: «kaufe» and «kaufen» must meet in the
        # middle, and so must «esse»/«essen» and «sehe»/«sehen».
        def stem(word: str) -> str:
            # Fold the umlaut and the ß first: «trägt» and «tragen» are the same
            # verb, and the word lists hold the infinitive.
            word = word.translate(str.maketrans({"ä": "a", "ö": "o", "ü": "u", "ß": "ss"}))
            for ending in ("est", "et", "en", "st", "em", "er", "es", "e", "t", "n", "s"):
                if word.endswith(ending) and len(word) - len(ending) >= 3:
                    return word[: -len(ending)]
            return word

        target = stem(key)
        for word in known:
            if stem(word) == target:
                return True
        return False

    def translate(self, sentence: str, upto: int) -> tuple[str, list[str]]:
        """The sentence with a translation after any unknown word.

        Returns the marked sentence and the list of words that had no
        translation available, which the caller reports rather than hides.
        """
        known = self.known(upto)
        glossary = self.glossary
        missing: list[str] = []
        out: list[str] = []
        position = 0
        for match in TOKEN.finditer(sentence):
            out.append(sentence[position : match.start()])
            token = match.group(0)
            key = normalise(token)
            out.append(token)
            if not self.is_known(token, known):
                meaning = glossary.get(key)
                if meaning:
                    out.append(f" ({meaning})")
                else:
                    missing.append(token)
            position = match.end()
        out.append(sentence[position:])
        return "".join(out), missing


def load(level_name: str) -> Level:
    data = json.loads((CONTENT / f"{level_name}.json").read_text())
    prior = None
    order = ["a1", "a2", "b1"]
    if level_name in order and order.index(level_name) > 0:
        prior = load(order[order.index(level_name) - 1])
    return Level(data["level"]["code"], data["level"]["lessons"], prior)


@dataclass
class Item:
    kind: str
    prompt: str
    answer: str
    group: str = "words"
    missing: list[str] = field(default_factory=list)
    #: The sentence or word this item was built from. Two items that share a
    #: source are the same item with a different blank, so only one survives.
    source: str = ""
    #: Arabic context shown before the item (a rule's title), never mixed into
    #: the German itself.
    label: str = ""
    #: True when the prompt is mostly German: it is then laid out as one
    #: left-to-right block, or a blank and a word list would come out reversed.
    ltr: bool = False


def word_items(level: Level, index: int, count: int = 10) -> list[Item]:
    """Ten items on this lesson's own words, four paper types, no repeats."""
    lesson = level.lessons[index]
    words = [w for w in lesson.get("words", []) if (w.get("ar") or "").strip()]
    if not words:
        return []
    rng = random.Random(f"{level.code}-{lesson['id']}-words")
    items: list[Item] = []
    seen: set[str] = set()

    def add(kind: str, prompt: str, answer: str, source: str) -> Item | None:
        """Add one item, or return None when it duplicates an earlier one.

        Callers must use the returned item rather than items[-1]: a duplicate
        is dropped here, and items[-1] would then be somebody else's item.
        """
        key = source.strip().lower() or f"{kind}|{prompt}"
        if key in seen:
            return None
        seen.add(key)
        marked, missing = level.translate(prompt, index)
        items.append(Item(kind, marked, answer, "words", missing, key))
        return items[-1]

    # 1. gap fill from the word's own example sentence
    for word in words:
        example = (word.get("example") or "").strip()
        target = (word.get("de") or "").split()[-1] if word.get("de") else ""
        if not example or not target:
            continue
        pattern = re.compile(rf"\b{re.escape(target)}\w*\b", re.IGNORECASE)
        if not pattern.search(example):
            continue
        item = add("فراغ", pattern.sub("_____", example, count=1), target, example)
        if item is not None:
            item.ltr = True
        if len(items) >= 4:
            break

    # 2. choice: the Arabic meaning picks one German word out of four
    for word in words:
        if len(items) >= 7:
            break
        distractors = [w["de"] for w in words if w is not word and w.get("de")]
        if len(distractors) < 3:
            continue
        rng.shuffle(distractors)
        options = distractors[:3] + [word["de"]]
        rng.shuffle(options)
        add(
            "اختيار",
            f"إيه الكلمة اللي معناها «{word['ar']}»؟  " + "  /  ".join(options),
            word["de"],
            f"choice|{word.get('de')}",
        )

    # 3. ordering: the words of an example sentence, shuffled
    for word in words:
        if len(items) >= 9:
            break
        example = (word.get("example") or "").strip().rstrip(".")
        parts = example.split()
        if not (3 <= len(parts) <= 7):
            continue
        shuffled = parts[:]
        rng.shuffle(shuffled)
        if shuffled == parts:
            continue
        item = add("ترتيب", " / ".join(shuffled), example, example)
        if item is not None:
            item.ltr = True

    # 4. translation: the Arabic example back into German
    for word in words:
        if len(items) >= count:
            break
        if word.get("exampleAr") and word.get("example"):
            add("ترجمة", f"«{word['exampleAr']}»", word["example"], word["example"])

    # Anything still short is filled with the German word for its meaning,
    # which is the one item the word list can always support.
    for word in words:
        if len(items) >= count:
            break
        add("ترجمة", f"«{word['ar']}»", word["de"], f"word|{word.get('de')}")

    return items[:count]


def split_grammar(notes: list[dict], total: int = 20) -> list[int]:
    """Share the grammar items across a lesson's notes.

    Proportional to how many lines each note has, never below five, and the
    remainder goes to the biggest notes first.
    """
    if not notes:
        return []
    weights = [max(1, len(note.get("lines", []))) for note in notes]
    shares = [max(5, round(total * weight / sum(weights))) for weight in weights]
    while sum(shares) > total:
        largest = shares.index(max(shares))
        if shares[largest] <= 5:
            break
        shares[largest] -= 1
    while sum(shares) < total:
        largest = weights.index(max(weights))
        shares[largest] += 1
        weights[largest] -= 1
    return shares


GERMAN = re.compile(r"[A-Za-zÄÖÜäöüß][A-Za-zÄÖÜäöüß .,!?'-]*")


def grammar_items(level: Level, index: int, total: int = 20) -> list[Item]:
    """Grammar items built from the lesson's own rules examples.

    A rule's examples are the sentences the lesson uses to show the pattern, so
    they are the honest source for items: a gap in the form the rule teaches.
    A note with too few examples cannot carry its share, and the shortfall is
    reported rather than padded with repeats.
    """
    lesson = level.lessons[index]
    notes = lesson.get("notes", [])
    shares = split_grammar(notes, total)
    items: list[Item] = []
    used_sources: set[str] = set()
    used_shapes: set[str] = set()
    for note, share in zip(notes, shares):
        examples: list[str] = []
        for line in note.get("lines", []):
            for match in GERMAN.finditer(line):
                text = match.group(0).strip()
                if len(TOKEN.findall(text)) >= 2:
                    examples.append(text.rstrip("."))
        examples = list(dict.fromkeys(examples))
        rng = random.Random(f"{level.code}-{lesson['id']}-{note.get('title')}")
        made = 0
        for example in examples:
            if made >= share:
                break
            key = example.strip().lower()
            if key in used_sources:
                continue
            words = example.split()
            target = words[-1]
            # «Guten Morgen» and «Guten Tag» are different sentences but the
            # same item with a different word in the gap. Only one of a shape
            # survives, so a note cannot look repetitive.
            shape = " ".join(words[:-1]).strip().lower()
            if shape in used_shapes:
                continue
            used_sources.add(key)
            used_shapes.add(shape)
            marked, missing = level.translate(" ".join(words[:-1] + ["_____"]), index)
            items.append(
                Item(
                    "فراغ",
                    marked,
                    target,
                    "grammar",
                    missing,
                    key,
                    label=f"({note.get('title')})",
                    ltr=True,
                )
            )
            made += 1
        if made < share:
            items.append(
                Item(
                    "نقص",
                    f"القاعدة دي فيها أمثلة كفاية لـ {made} بند بس من {share}.",
                    "",
                    "grammar",
                    [],
                    label=f"({note.get('title')})",
                )
            )
    return items[: total + len([i for i in items if i.kind == "نقص"])]


def lesson_exercises(level: Level, index: int) -> tuple[list[Item], list[Item]]:
    return word_items(level, index, 10), grammar_items(level, index, 20)
