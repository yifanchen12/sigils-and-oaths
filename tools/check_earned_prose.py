"""Measure shared passages only in dialogue and ending text present in earned saves.

Use with the native earned-reading test. This measures literal reuse, not meaning
or writing quality. Saves are read-only inputs, never restored to a user profile.
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
CHAPTERS = ROOT / "data/narrative/chapters"
NON_HAN = re.compile(r"[^\u3400-\u4dbf\u4e00-\u9fff\U00020000-\U0002ebef]")
SPLIT = re.compile(r"[。！？…\n]")


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def dialogue_and_ends(save, chapters):
    progress = read(save)["progress"]
    route = [*progress["completed"], progress]
    if [part["chapter_id"] for part in route] != list(chapters):
        raise ValueError("Expected a complete, ordered main campaign")
    for part in route:
        chapter = chapters[part["chapter_id"]]
        allowed = {line["id"] for node in chapter["nodes"].values()
                   if node["type"] == "dialogue" for line in node["lines"]}
        history = part["story"]["history"]
        last = chapter["nodes"][part["story"]["node"]]
        if last["type"] != "end" or not set(history) <= chapter["strings"].keys():
            raise ValueError(f"Unexpected history in {chapter['id']}")
        for key in history:
            if key in allowed:
                yield key, chapter["strings"][key]
        yield last["text"], chapter["strings"][last["text"]]


def retained(sentences, width):
    """Remove every character in any repeated window, including the first use."""
    windows = Counter(sentence[i:i + width] for sentence in sentences
                      for i in range(len(sentence) - width + 1))
    count = 0
    for sentence in sentences:
        end = 0
        for i in range(len(sentence) - width + 1):
            if windows[sentence[i:i + width]] > 1:
                count += max(0, i - end)
                end = i + width
        count += len(sentence) - end
    return count


def audit(saves):
    chapters = {p.stem: read(p) for p in sorted(CHAPTERS.glob("chapter_[0-9][0-9].json"))}
    if len(chapters) != 18:
        raise ValueError("Unexpected main campaign length")
    sentences = set()
    routes = {}
    for path in saves:
        entries = list(dialogue_and_ends(path, chapters))
        ending = entries[-1][0]
        if ending in routes:
            raise ValueError("Duplicate ending")
        routes[ending] = {"entries": len(entries), "paragraph_han": sum(map(len, {
            NON_HAN.sub("", text) for _, text in entries
        }))}
        for _, text in entries:
            sentences.update(filter(None, (NON_HAN.sub("", s) for s in SPLIT.split(text))))
    return {
        "scope": "Earned main story dialogue and endings. Exact Han-only sentence deduplication, "
                 "then remove all characters in any repeated within-sentence window, even the first "
                 "copy and overlaps. No semantic analysis. Check native reading evidence separately.",
        "routes": routes,
        "unique_sentences": len(sentences),
        "sentence_han": sum(map(len, sentences)),
        "retained_by_window": {str(w): retained(sentences, w) for w in (6, 8, 10, 12, 16)},
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("saves", nargs="+", type=Path)
    print(json.dumps(audit(parser.parse_args().saves), indent=2, ensure_ascii=False))
