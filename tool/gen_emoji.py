"""Builds assets/emoji/<language>.json from emojibase-data (MIT, names from Unicode CLDR).

    npm pack emojibase-data && tar xzf emojibase-data-*.tgz
    python3 tool/gen_emoji.py package

Each file is a list of groups: {"title": "...", "items": ["emoji|name|other words to search by", ...]}.
The English file also has the short codes (":rofl:") and is searched in every language. Turkish is
missing in emojibase, so only the English file is used for it.
"""
import json
import os
import sys

LANGUAGES = ["en", "ru", "es", "pt", "de", "fr", "zh", "ja", "uk"]


def codes(folder):
    """Short codes used by other messengers: emoji -> codes."""
    found = {}
    for name in ("github", "joypixels"):
        with open(os.path.join(folder, "en", "shortcodes", name + ".json"), encoding="utf-8") as f:
            for emoji, code in json.load(f).items():
                found.setdefault(emoji, []).extend([code] if isinstance(code, str) else code)
    return found


def groups(folder, extra):
    def read(name):
        with open(os.path.join(folder, name), encoding="utf-8") as f:
            return json.load(f)

    titles = {g["order"]: g["message"] for g in read("messages.json")["groups"]}
    by_group = {}
    for e in sorted(read("compact.json"), key=lambda x: x.get("order", 1 << 30)):
        g = e.get("group")
        if g is None or g == 2:  # components (skin tones and so on) are not shown separately
            continue
        words = [w.replace("_", " ") for w in e.get("tags", []) + extra.get(e["hexcode"], [])]
        rest = " ".join(dict.fromkeys(" ".join(words).lower().split())).replace("|", "")
        name = e["label"].lower().replace("|", "")
        by_group.setdefault(g, []).append(f"{e['unicode']}|{name}|{rest}")
    return [{"title": titles[g], "items": by_group[g]} for g in sorted(by_group)]


os.makedirs("assets/emoji", exist_ok=True)
for lang in LANGUAGES:
    data = groups(os.path.join(sys.argv[1], lang), codes(sys.argv[1]) if lang == "en" else {})
    with open(f"assets/emoji/{lang}.json", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=0)
        f.write("\n")
    print(lang, sum(len(g["items"]) for g in data))
