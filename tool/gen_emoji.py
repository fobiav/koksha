"""Builds assets/emoji/<language>.json from emojibase-data (MIT, names from Unicode CLDR).

    npm pack emojibase-data && tar xzf emojibase-data-*.tgz
    python3 tool/gen_emoji.py package

Each file is a list of groups: {"title": "...", "items": ["emoji|words to search by", ...]}.
Turkish is missing in emojibase, so the English file is used for it.
"""
import json
import os
import sys

LANGUAGES = ["en", "ru", "es", "pt", "de", "fr", "zh", "ja", "uk"]


def groups(folder):
    def read(name):
        with open(os.path.join(folder, name), encoding="utf-8") as f:
            return json.load(f)

    titles = {g["order"]: g["message"] for g in read("messages.json")["groups"]}
    by_group = {}
    for e in sorted(read("compact.json"), key=lambda x: x.get("order", 1 << 30)):
        g = e.get("group")
        if g is None or g == 2:  # components (skin tones and so on) are not shown separately
            continue
        words = [e["label"]] + e.get("tags", [])[:6]
        search = " ".join(dict.fromkeys(w.lower() for w in words)).replace("|", "")
        by_group.setdefault(g, []).append(f"{e['unicode']}|{search}")
    return [{"title": titles[g], "items": by_group[g]} for g in sorted(by_group)]


os.makedirs("assets/emoji", exist_ok=True)
for lang in LANGUAGES:
    data = groups(os.path.join(sys.argv[1], lang))
    with open(f"assets/emoji/{lang}.json", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=0)
        f.write("\n")
    print(lang, sum(len(g["items"]) for g in data))
