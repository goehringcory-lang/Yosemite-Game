#!/usr/bin/env python3
"""Builds data/park/ranger_answers.json, the questions the Welcome Center
ranger (WelcomeRanger) can answer, from Cory's Yosemite Handbook.

The handbook (github.com/goehringcory-lang/Yosemite-Handbook, a December 2026
draft, not a National Park Service publication) keeps its visitor questions
in source/app/src/questions.js and its common mistakes in myths.js. Dump
them to JSON with node first, from a file dump.mjs in source/app/src:

    import { QA } from './questions.js';
    import { MYTHS } from './myths.js';
    import fs from 'fs';
    fs.writeFileSync('/tmp/qa.json', JSON.stringify({ QA, MYTHS }));

then: node dump.mjs && python3 tools/welcome/build_ranger_answers.py /tmp/qa.json

What's left out, on the handbook's own advice: anything in a Tribe's voice
or about their sacred stories (the ranger points to the Tribes and to the
Indian Cultural Museum instead), the peregrine nesting-pair count (its
sources disagree), where falcons nest, outside websites, and the night-sky
program's own laser question (that's Dara Whitlow's). Only myths the
handbook rates High go in. Text is put in the game's house style
(docs/WRITING.md): straight quotes, no dashes in prose.
"""
import json
import re
import sys

OUT = "data/park/ranger_answers.json"

SUBJECTS = [
    ["rock", "Rock and ice"],
    ["water", "Waterfalls and rivers"],
    ["animals", "Animals and bears"],
    ["trees", "Trees, flowers and fire"],
    ["people", "People and history"],
    ["sky", "Stars and the night"],
    ["visit", "Being here"],
]

SKIP = [
    "Where can I follow Yosemite bears online?",
    "Does your laser reach the stars?",
    "What did Native people call these stars?",
]

# Answers rewritten for the game: the falcon count is left out (the
# handbook's sources disagree), and the Native questions end by pointing to
# the Tribes in their own words.
OVERRIDE = {
    "Where is the falcon nest?": {
        "a": "Rangers keep nest sites to themselves, to protect the birds: startle an adult off its ledge and the eggs go cold. What we can celebrate is the comeback. Peregrines were gone from Yosemite for most of the 1970s, and they nest on these walls again.",
        "more": "Climbers help each spring by keeping off a few routes near active nests while the chicks are small.",
    },
    "What happened to the Native people?": {
        "more": "The people who know that history best are the Tribes themselves. Wahhoga, the Indian Cultural Center west of Camp 4, and the museum next door are good places to start.",
    },
    "Who lived here first?": {
        "more": "The seven traditionally associated Tribes are the Bishop Paiute Tribe, the Bridgeport Indian Colony, the Mono Lake Kootzaduka'a Tribe, the North Fork Rancheria of Mono Indians, the Picayune Rancheria of the Chukchansi Indians, the Southern Sierra Miwuk Nation and the Tuolumne Band of Me-Wuk Indians. Their own words are the place to learn their history.",
    },
}

MYTH_SKIP = ["1933 World", "Great Pyramid", "10% of what they read"]


def tidy(text: str) -> str:
    text = text.replace("\u2019", "'").replace("\u2018", "'")
    text = text.replace("\u201c", '"').replace("\u201d", '"')
    text = text.replace("\u2026", "...")
    text = re.sub(r"\s*[\u2014\u2013]\s*", ", ", text)
    text = text.replace(" Visit their official websites to read their history in their own words.", "")
    text = text.replace("Direct visitors to the Tribes' official websites listed on the First People page.", "")
    return re.sub(r"\s+", " ", text).strip()


def main() -> None:
    src = json.load(open(sys.argv[1], encoding="utf-8"))
    by_subject = {key: [] for key, _ in SUBJECTS}
    for q in src["QA"]:
        question, answer, back, more, subject, _page, source, _link = q
        if question in SKIP or subject not in by_subject:
            continue
        o = OVERRIDE.get(question, {})
        entry = {
            "q": tidy(question),
            "a": tidy(o.get("a", answer)),
            "back": tidy(o.get("back", back)),
            "more": tidy(o.get("more", more)),
            "source": tidy(source),
        }
        by_subject[subject].append(entry)
    myths = []
    for m in src["MYTHS"]:
        claim, verdict, why, say, confidence, _page = m
        if confidence != "High" or any(s in claim for s in MYTH_SKIP):
            continue
        myths.append({"claim": tidy(claim).strip('"'), "verdict": tidy(verdict), "why": tidy(why), "say": tidy(say).strip('"')})
    out = {
        "_note": "Written by tools/welcome/build_ranger_answers.py from the Yosemite Handbook (a December 2026 draft by Cory, not an NPS publication). Each answer keeps its source for writers; players don't see it.",
        "subjects": [{"id": key, "name": name, "questions": by_subject[key]} for key, name in SUBJECTS],
        "myths": myths,
    }
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f, indent="\t", ensure_ascii=False)
        f.write("\n")
    print("questions", sum(len(v) for v in by_subject.values()), "myths", len(myths))


if __name__ == "__main__":
    main()
