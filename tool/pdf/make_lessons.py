#!/usr/bin/env python3
"""Build one PDF per lesson from the app's own lesson files.

The lesson JSON under assets/content/ is the single source of truth: the app
reads it, and so does this script, so a printed lesson can never drift from
what he sees in the app. Each page is A4 portrait, right to left, with the
Cairo font for Arabic and the small DejaVu subset for the German IPA.

    python3 tool/pdf/make_lessons.py                 # every lesson, three books
    python3 tool/pdf/make_lessons.py --only a1-l1    # one lesson, for checking
    python3 tool/pdf/make_lessons.py --per-lesson    # also 137 single files

PDF rendering is headless Chrome, which shapes Arabic correctly and needs no
extra library on this machine.
"""

from __future__ import annotations

import argparse
import html
import json
import os
import shutil
import subprocess
import sys
import tempfile
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import exercises  # noqa: E402
import bank_a1  # noqa: E402
import bank_a2  # noqa: E402
import bank_b1  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "assets" / "content"
FONTS = ROOT / "assets" / "fonts"
OUT = ROOT / "build" / "pdf"

LEVELS = [("a1", "A1"), ("a2", "A2"), ("b1", "B1")]


def font_url(path: Path) -> str:
    return "file://" + str(path)


def css() -> str:
    return f"""
@font-face {{
  font-family: 'Cairo';
  src: url('{font_url(FONTS / "Cairo-Regular.ttf")}') format('truetype');
  font-weight: 400;
}}
@font-face {{
  font-family: 'Cairo';
  src: url('{font_url(FONTS / "Cairo-Bold.ttf")}') format('truetype');
  font-weight: 700;
}}
@font-face {{
  font-family: 'Cairo';
  src: url('{font_url(FONTS / "Cairo-Heavy.ttf")}') format('truetype');
  font-weight: 800;
}}
@font-face {{
  font-family: 'IpaSans';
  src: url('{font_url(FONTS / "IpaSans.ttf")}') format('truetype');
}}
@page {{ size: A4; margin: 12mm 12mm 10mm 12mm; }}
* {{ box-sizing: border-box; }}
body {{
  font-family: 'Cairo', sans-serif;
  direction: rtl;
  color: #16211c;
  font-size: 9.8pt;
  line-height: 1.55;
  margin: 0;
}}
/* Lessons flow into each other instead of each claiming a fresh sheet: a
   lesson that spills a little would otherwise leave most of a page blank. */
.lesson {{ margin-bottom: 7mm; padding-top: 5mm; border-top: 1px solid #e8efeb; }}
.lesson:first-child {{ border-top: none; padding-top: 0; }}
table {{ page-break-inside: auto; }}
tr {{ page-break-inside: avoid; }}
.brand {{
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  border-bottom: 2px solid #1f6f4f;
  padding-bottom: 4mm;
  margin-bottom: 6mm;
}}
.brand .name {{ font-weight: 800; font-size: 13pt; color: #1f6f4f; }}
.brand .where {{ font-size: 9pt; color: #6b7a73; }}
h1 {{ font-size: 19pt; margin: 0 0 1mm; font-weight: 800; }}
.sub {{ font-size: 12pt; color: #1f6f4f; direction: ltr; text-align: right; }}
.goal {{
  background: #eef6f1;
  border-right: 4px solid #1f6f4f;
  padding: 3mm 4mm;
  margin: 5mm 0;
  font-size: 10.5pt;
}}
h2 {{
  font-size: 12pt;
  font-weight: 700;
  margin: 7mm 0 3mm;
  color: #1f6f4f;
}}
table {{ width: 100%; border-collapse: collapse; }}
th.cont {{
  text-align: right;
  font-size: 9pt;
  color: #1f6f4f;
  border-bottom: none;
  padding-bottom: 0;
}}
th {{
  text-align: right;
  font-size: 9pt;
  font-weight: 700;
  color: #6b7a73;
  border-bottom: 1px solid #cfdcd5;
  padding: 1.5mm 2mm;
}}
td {{
  border-bottom: 1px solid #e8efeb;
  padding: 1.1mm 2mm;
  vertical-align: top;
}}
/* A German run inside an Arabic line needs its own bidi context, or the
   sentence's final period jumps to the left end of the cell. */
.run {{
  direction: ltr;
  unicode-bidi: isolate;
  display: inline-block;
}}
td.de {{ text-align: right; font-weight: 700; }}
/* The phonetic string is Latin and IPA only: it needs its own left-to-right
   context, or the cell's Arabic direction draws it backwards. */
td .ipa {{
  direction: ltr;
  unicode-bidi: isolate;
  text-align: right;
  font-family: 'IpaSans';
  color: #6b7a73;
  font-size: 9pt;
}}
td .meaning {{ font-weight: 700; }}
td .ex {{ font-size: 9.3pt; color: #3c4a43; }}
td .de-run {{ text-align: right; }}
td .ex .ar {{ color: #6b7a73; font-size: 9pt; }}

.plural {{ font-weight: 400; color: #6b7a73; font-size: 9pt; }}
.note {{
  border: 1px solid #e2eae6;
  border-radius: 3mm;
  padding: 3mm 4mm;
  margin-bottom: 3mm;
  page-break-inside: avoid;
}}
.note h3 {{ font-size: 10.5pt; margin: 0 0 1.5mm; }}
.note {{ break-inside: avoid; }}
.compact body, .compact {{ font-size: 9.2pt; line-height: 1.45; }}
.compact td {{ padding: 1mm 1.6mm; }}
.compact h1 {{ font-size: 15.5pt; }}
.note ul {{ margin: 0; padding-inline-start: 5mm; }}
.note li {{ font-size: 10pt; margin-bottom: 1mm; }}
.ex-title {{
  font-size: 11.5pt;
  font-weight: 700;
  color: #1f6f4f;
  margin: 4mm 0 2mm;
  break-after: avoid;
}}
.ex-item {{ font-size: 9.6pt; margin-bottom: 1.4mm; break-inside: avoid; }}
/* Two items move to the next page together, so a page never opens with a
   single leftover item from the block above it. */
.ex-pair {{ break-inside: avoid; }}
.ex-num {{ color: #6b7a73; }}
.ex-label {{ color: #1f6f4f; font-size: 9pt; }}
.ex-op {{ font-weight: 700; color: #1f6f4f; font-size: 9.4pt; }}
.gap {{
  unicode-bidi: isolate;
  direction: ltr;
  /* Cairo's underscore is a short dash on a wide advance, so a blank set in
     Cairo reads as five separate marks. DejaVu draws it as one line. */
  font-family: 'IpaSans';
}}
.ex-short {{ color: #8a6a3a; font-size: 9pt; }}
.block {{
  display: inline-block;
  direction: ltr;
  unicode-bidi: isolate;
  text-align: right;
}}
.answers {{
  background: #f5f8f6;
  border: 1px dashed #b9cbc2;
  border-radius: 3mm;
  padding: 2.5mm 3mm;
  margin-top: 3mm;
  page-break-inside: avoid;
}}
.answers h3 {{ font-size: 10pt; margin: 0 0 1.5mm; color: #1f6f4f; }}
.answers p {{ margin: 0 0 1mm; font-size: 9.2pt; }}
.answers .run {{ font-weight: 700; }}
.foot {{
  margin-top: 5mm;
  border-top: 1px solid #e2eae6;
  padding-top: 2mm;
  font-size: 8pt;
  color: #6b7a73;
  display: flex;
  justify-content: space-between;
}}
"""


def esc(value: object) -> str:
    return html.escape("" if value is None else str(value))


LATIN = set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZäöüÄÖÜßéèêáàâíìîóòôúùûçñÇÑ")
TRAILING = set(".,!?;:'\u2019\u201d)\"")
INSIDE = set(" -'\u2019\u2013&/\u201e\u201c(\"")


def isolate(value: object) -> str:
    """Escape a string and isolate every German run inside it.

    One rule for the whole document: a run that starts with a Latin letter and
    keeps to Latin letters, digits and the punctuation that belongs to it gets
    its own left-to-right context. Without this the bidi algorithm moves a
    sentence-final period to the left end of the Arabic line, which is the bug
    that showed up in the word table and then again in the rules bullets.
    """
    text = "" if value is None else str(value)
    # A string with no Arabic in it is one left-to-right run from end to end.
    # Shredding it into per-word spans leaves the punctuation between the words
    # (· / + = # and the IPA symbols) in the cell's right-to-left context, which
    # draws «er kann · konnte · hat gekonnt» in the wrong order.
    if not any("\u0600" <= ch <= "\u06ff" for ch in text):
        return f"<span dir='ltr'>{html.escape(text)}</span>"
    out: list[str] = []
    buffer: list[str] = []
    i = 0
    while i < len(text):
        char = text[i]
        if char in LATIN:
            buffer = [char]
            i += 1
            while i < len(text):
                nxt = text[i]
                if nxt in LATIN or nxt.isdigit():
                    buffer.append(nxt)
                    i += 1
                elif nxt in INSIDE and i + 1 < len(text) and (
                    text[i + 1] in LATIN or text[i + 1].isdigit()
                ):
                    buffer.append(nxt)
                    i += 1
                elif nxt in TRAILING:
                    buffer.append(nxt)
                    i += 1
                else:
                    break
            run = "".join(buffer)
            out.append(f"<span class='run'>{html.escape(run)}</span>")
            continue
        out.append(html.escape(char))
        i += 1
    return "".join(out)


def isolate_latin(value: object) -> str:
    """Escape a prompt and isolate each German passage inside it as one run.

    A prompt can mix the two languages: «اعمل سؤال (Wo?): Ich warte am
    Eingang.», an option list «(sich duschen / aufstehen / der Termin)», or two
    German sentences joined by a dash. isolate() splits such a line into one
    span per word, and inside an Arabic line those spans are then laid out
    right to left, which reverses an option list. Here every run of
    non-Arabic text that contains a Latin letter is one left-to-right isolate,
    punctuation, slashes and dashes included, so it keeps its written order.
    """
    text = "" if value is None else str(value)
    out: list[str] = []
    buf: list[str] = []

    def flush() -> None:
        if not buf:
            return
        run = "".join(buf)
        buf.clear()
        if any(ch in LATIN for ch in run):
            out.append(f"<span class='run'>{html.escape(run)}</span>")
        else:
            out.append(html.escape(run))

    for ch in text:
        if "\u0600" <= ch <= "\u06ff":
            flush()
            out.append(html.escape(ch))
        else:
            buf.append(ch)
    flush()
    return "".join(out)


def ipa_block(value: object) -> str:
    """A phonetic string, kept whole and drawn left to right.

    isolate() splits a Latin run into spans, which is right for a sentence in
    an Arabic cell but wrong here: the IPA symbols between the letters (ˈ ː ə ʁ)
    would fall outside every run and land in the cell's right-to-left context,
    which drew /ˈfaːʁən/ as /nːʁəfaˈ/. One LTR isolate around the whole string
    keeps the order the transcription was written in.
    """
    text = "" if value is None else str(value)
    return f"<span dir='ltr'>{html.escape(text)}</span>"


def word_rows(lesson: dict) -> str:
    rows = []
    for word in lesson.get("words", []):
        plural = (
            f"<div class='plural'>الجمع: {isolate(word.get('plural'))}</div>"
            if word.get("plural")
            else ""
        )
        example = ""
        if word.get("example"):
            ar = f"<div class='ar'>{isolate(word.get('exampleAr'))}</div>" if word.get("exampleAr") else ""
            example = f"<div class='de-run'>{isolate(word.get('example'))}</div>{ar}"
        ipa = f"<div class='ipa'>{ipa_block(word.get('ipa'))}</div>" if word.get("ipa") else ""
        rows.append(
            "<tr>"
            f"<td class='de'>{isolate(word.get('de'))}{plural}{ipa}</td>"
            f"<td><div class='meaning'>{isolate(word.get('ar'))}</div><div class='ex'>{example}</div></td>"
            "</tr>"
        )
    return "".join(rows)


def bank_items(lesson: dict, bank) -> list:
    """The bank's items for this lesson's pattern notes, in note order."""
    out = []
    for note in lesson.get("notes", []):
        title = (note.get("title") or "").strip()
        entry = bank.TOPICS.get(title)
        if entry is None:
            continue
        for kind, prompt, answer in entry["items"]:
            out.append(
                exercises.Item(
                    kind,
                    prompt,
                    answer,
                    "grammar",
                    [],
                    label=f"({title})",
                    ltr=kind in ("فراغ", "ترتيب"),
                )
            )
    return out


def exercises_html(level_name: str, index: int, lesson: dict | None = None) -> str:
    """The exercises and their answers for one lesson."""
    level = exercises.load(level_name)
    words, _derived = exercises.lesson_exercises(level, index)
    banks = {"a1": bank_a1, "a2": bank_a2, "b1": bank_b1}
    bank = banks.get(level_name)
    grammar = bank_items(lesson or level.lessons[index], bank) if bank else _derived
    if not words and not grammar:
        return ""

    #: Every item that is not a plain gap fill starts with its operation, so
    #: the reader never has to guess what to do with it.
    OPERATIONS = {"ترتيب": "رتّب:", "ترجمة": "ترجم:", "اختيار": "اختار:"}
    #: Wording an item may already carry for its own operation. It is stripped
    #: so the renderer's label is the only one on the line: an item that came
    #: with «رتّب الكلمات:» or «ترجم:» printed its operation twice otherwise.
    OWN = {
        "ترتيب": ("رتّب الكلمات:", "رتّب:", "رتّب الجملة:"),
        "ترجمة": ("ترجم:", "اكتب بالألماني:", "ترجم للعربي:"),
        "اختيار": ("اختار:", "اختر:"),
    }

    def render(item) -> str:
        operation = OPERATIONS.get(item.kind, "")
        prompt = item.prompt
        label_text = item.label or ""
        for wording in OWN.get(item.kind, ()):
            prompt = prompt.replace(wording, "").strip()
            if label_text.strip() in (wording, wording.rstrip(":")):
                label_text = ""
        label = f"<span class='ex-label'>{label_text}</span>" if label_text else ""
        # An Arabic-prompt item can still carry German inside it («اعمل سؤال
        # (Wo?): Ich warte am Eingang.»). Without an isolate around that run
        # the bidi algorithm moves its punctuation to the far end, so (Wo?)
        # printed as (?Wo). Same rule as the content: every Latin run isolated.
        leading_gap = prompt.startswith("_____")
        if not item.ltr:
            prompt = isolate_latin(prompt)
        # A gap at the start of a line is a neutral run: without an RTL mark
        # the bidi algorithm pushes it to the far end of the line.
        if leading_gap:
            prompt = "\u200f" + prompt
        prompt = prompt.replace("_____", "<span class='gap'>_____</span>")
        body = f"<span class='block'>{prompt}</span>" if item.ltr else prompt
        head = f"<span class='ex-op'>{operation}</span> " if operation else ""
        tail = f" {label}" if label else ""
        return f"{head}{body}{tail}"

    def block(items, heading: str, start: int) -> str:
        real = [item for item in items if item.kind != "نقص"]
        if not real and not items:
            return ""
        cells = [
            f"<div class='ex-item'><span class='ex-num'>{start + n}.</span> {render(item)}</div>"
            for n, item in enumerate(real)
        ]
        # Group the items in twos (a leading three when the count is odd), so
        # a page break can never leave one item alone at the top of a page.
        groups: list[list[str]] = []
        pos = 0
        if len(cells) % 2 and len(cells) > 1:
            groups.append(cells[:3])
            pos = 3
        while pos < len(cells):
            groups.append(cells[pos : pos + 2])
            pos += 2
        rows = "".join(
            f"<div class='ex-pair'>{''.join(g)}</div>" if len(g) > 1 else g[0]
            for g in groups
        )
        short = "".join(
            f"<div class='ex-item ex-short'>{render(item)}</div>"
            for item in items
            if item.kind == "نقص"
        )
        return f"<div class='ex-title'>{heading}</div>{rows}{short}"

    word_real = [i for i in words if i.kind != "نقص"]
    grammar_real = [i for i in grammar if i.kind != "نقص"]
    # One numbering for questions and answers, so «الحل: 11» is question 11.
    numbered = [(n + 1, item) for n, item in enumerate(word_real + grammar_real)]
    body = block(words, f"تدريبات الكلمات ({len(word_real)})", 1)
    body += block(grammar, f"تدريبات القواعد ({len(grammar_real)})", len(word_real) + 1)
    answers = []
    for label, group in (("الكلمات", "words"), ("القواعد", "grammar")):
        pairs = [
            f"{number}. {item.answer}"
            for number, item in numbered
            if item.group == group and item.answer
        ]
        if pairs:
            answers.append(f"<p><b>{label}:</b> " + " · ".join(pairs) + "</p>")
    return (
        f"<h2>التدريبات</h2>{body}"
        f"<div class='answers'><h3>الحل</h3>{''.join(answers)}</div>"
    )


def lesson_html(lesson: dict, code: str, total: int, version: str, level_name: str = "", index: int = -1, with_exercises: bool = False) -> str:
    notes = []
    for note in lesson.get("notes", []):
        lines = "".join(f"<li>{isolate(line)}</li>" for line in note.get("lines", []))
        notes.append(f"<div class='note'><h3>{isolate(note.get('title'))}</h3><ul>{lines}</ul></div>")
    notes_class = "notes"
    words = lesson.get("words", [])
    table = (
        "<table><colgroup><col style='width:31%'><col style='width:69%'></colgroup>"
        "<thead>"
        f"<tr><th colspan='2' class='cont'>الدرس {esc(lesson.get('number'))} · {isolate(lesson.get('title'))}</th></tr>"
        "<tr><th>الكلمة والنطق</th><th>المعنى والمثال</th></tr></thead><tbody>"
        + word_rows(lesson)
        + "</tbody></table>"
        if words
        else ""
    )
    heavy = len(words) >= 12 or (
        len(words) + sum(len(note.get("lines", [])) for note in lesson.get("notes", [])) >= 22
    )
    return f"""
<div class='lesson{" compact" if heavy else ""}'>
  <div class='brand'>
    <div class='name'>مسار ألماني</div>
    <div class='where'>مستوى {esc(code)} · الدرس {esc(lesson.get('number'))} من {total}</div>
  </div>
  <h1>{isolate(lesson.get('title'))}</h1>
  <div class='sub'>{isolate(lesson.get('subtitle'))}</div>
  <div class='goal'>{isolate(lesson.get('goal'))}</div>
  {f"<h2>الكلمات ({len(words)})</h2>{table}" if words else ""}
  {f"<h2>قواعد الدرس</h2><div class='{notes_class}'>{''.join(notes)}</div>" if notes else ""}
  {exercises_html(level_name, index, lesson) if with_exercises and index >= 0 else ""}
  <div class='foot'>
    <span>مسار ألماني {esc(version)}</span>
    <span>{esc(lesson.get('id'))}</span>
  </div>
</div>
"""


def page(body: str) -> str:
    return (
        "<!doctype html><html lang='ar' dir='rtl'><head><meta charset='utf-8'>"
        f"<style>{css()}</style></head><body>{body}</body></html>"
    )


def render(source: Path, target: Path) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    chrome = shutil.which("google-chrome") or shutil.which("chromium")
    if chrome is None:
        sys.exit("no chrome to render with")
    subprocess.run(
        [
            chrome,
            "--headless",
            "--disable-gpu",
            "--no-sandbox",
            "--no-pdf-header-footer",
            f"--print-to-pdf={target}",
            "--virtual-time-budget=10000",
            source.as_uri(),
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def measure(version: str) -> None:
    """Render each lesson on its own and count the pages it needs."""
    import re
    from concurrent.futures import ThreadPoolExecutor

    jobs = []
    for name, code in LEVELS:
        data = json.loads((CONTENT / f"{name}.json").read_text())
        lessons = data["level"]["lessons"]
        for lesson in lessons:
            jobs.append((lesson, code, len(lessons)))

    def one(job) -> tuple[str, int]:
        lesson, code, total = job
        with tempfile.NamedTemporaryFile("w", suffix=".html", delete=False, encoding="utf-8") as handle:
            handle.write(page(lesson_html(lesson, code, total, version)))
            path = Path(handle.name)
        fd, name = tempfile.mkstemp(suffix=".pdf")
        os.close(fd)
        target = Path(name)
        try:
            render(path, target)
            info = subprocess.run(["pdfinfo", str(target)], capture_output=True, text=True).stdout
            pages = int(re.search(r"Pages:\s+(\d+)", info).group(1))
        finally:
            path.unlink(missing_ok=True)
            target.unlink(missing_ok=True)
        return lesson["id"], pages

    with ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(one, jobs))
    spill = [(lesson_id, pages) for lesson_id, pages in results if pages > 1]
    print(f"one page: {len(results) - len(spill)}   spill: {len(spill)}")
    for lesson_id, pages in sorted(spill):
        print(f"  {lesson_id}: {pages} pages")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", help="render one lesson id, for checking")
    parser.add_argument("--per-lesson", action="store_true", help="also write one PDF per lesson")
    parser.add_argument("--measure", action="store_true", help="count how many lessons need more than one page")
    parser.add_argument("--exercises", action="store_true", help="add the exercise pages")
    parser.add_argument("--limit", type=int, default=0, help="only the first N lessons of each level")
    parser.add_argument("--level", default="", help="only this level")
    args = parser.parse_args()

    version = "1.16.0"
    pubspec = (ROOT / "pubspec.yaml").read_text()
    for line in pubspec.splitlines():
        if line.startswith("version:"):
            version = line.split(":", 1)[1].strip().split("+")[0]
    OUT.mkdir(parents=True, exist_ok=True)

    if args.measure:
        measure(version)
        return

    made = []
    for name, code in LEVELS:
        if args.level and args.level != name:
            continue
        data = json.loads((CONTENT / f"{name}.json").read_text())
        lessons = data["level"]["lessons"]
        total = len(lessons)
        if args.limit:
            lessons = lessons[: args.limit]
        body = "".join(
            lesson_html(
                lesson,
                code,
                total,
                version,
                level_name=name,
                index=index,
                with_exercises=args.exercises,
            )
            for index, lesson in enumerate(lessons)
        )
        suffix = "-sample" if args.limit else ""
        book = OUT / f"masar-german-{name}-lessons{suffix}.pdf"
        with tempfile.NamedTemporaryFile("w", suffix=".html", delete=False, encoding="utf-8") as handle:
            handle.write(page(body))
            source = Path(handle.name)
        render(source, book)
        source.unlink(missing_ok=True)
        made.append(book)
        if args.per_lesson:
            singles = OUT / name
            for lesson in lessons:
                single = page(lesson_html(lesson, code, total, version))
                with tempfile.NamedTemporaryFile("w", suffix=".html", delete=False, encoding="utf-8") as handle:
                    handle.write(single)
                    path = Path(handle.name)
                render(path, singles / f"{lesson['id']}.pdf")
                path.unlink(missing_ok=True)
    for book in made:
        print(f"{book}  {os.path.getsize(book) / 1024:.0f} KB")


if __name__ == "__main__":
    main()
