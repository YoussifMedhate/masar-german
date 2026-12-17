#!/usr/bin/env python3
"""Check a grammar bank against the vocabulary the course has taught.

    python3 tool/pdf/check_bank.py a2

Every German sentence in a topic is read against the words known by that
topic's lesson. A word the course has not taught is reported: the rule for
this book is to replace the sentence, not to gloss it.
"""

from __future__ import annotations

import argparse
import importlib
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import exercises  # noqa: E402


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("level", choices=["a1", "a2", "b1"])
    parser.add_argument("--topic", default="", help="only this topic title")
    parser.add_argument("--quiet", action="store_true", help="only the summary")
    args = parser.parse_args()

    bank = importlib.import_module(f"bank_{args.level}")
    level = exercises.load(args.level)
    total = bad_topics = 0
    for title, entry in bank.TOPICS.items():
        if args.topic and args.topic not in title:
            continue
        total += len(entry["items"])
        index = entry["upto"] - 1
        problems = []
        for kind, prompt, answer in entry["items"]:
            if entry["drill"]:
                continue
            # The bracketed options in a choice item include forms that are
            # wrong on purpose; only the sentence before them is checked.
            checked = re.sub(r"\s*\([^)]*\)\s*$", "", prompt) if kind == "اختيار" else prompt
            marked, missing = level.translate(checked, index)
            allowed = {a.lower() for a in entry["allow"]}
            missing = [w for w in missing if w.lower() not in allowed]
            if missing:
                problems.append((kind, prompt, missing))
        if problems:
            bad_topics += 1
            print(f"\n[{title}] lesson {entry['upto']} — {len(problems)} item(s) with unknown words")
            for kind, prompt, missing in problems:
                print(f"   {kind}: {prompt}   ->  {', '.join(missing)}")
        elif not args.quiet:
            print(f"[{title}] lesson {entry['upto']} — clean ({len(entry['items'])} items)")
    print(f"\n{total} items in {len(bank.TOPICS)} topics | topics with unknown words: {bad_topics}")


if __name__ == "__main__":
    main()
