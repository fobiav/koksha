"""Builds assets/emoji/animated from Noto Animated Emoji by Google (CC BY 4.0).

    python3 tool/gen_moving_emoji.py codes.json

codes.json is a list of the codes as in the addresses of the site ("1f44d_1f3fb", "2764_fe0f").
Numbers are rounded to three digits after the point, which is not seen and makes the files a third
smaller; each file is gzipped. In the names there is no "fe0f", the sign "as a picture".
"""
import concurrent.futures
import gzip
import json
import os
import sys
import urllib.request

SOURCE = "https://fonts.gstatic.com/s/e/notoemoji/latest/%s/lottie.json"
FOLDER = "assets/emoji/animated"


def rounded(x):
    if isinstance(x, float):
        r = round(x, 3)
        return int(r) if r == int(r) else r
    if isinstance(x, list):
        return [rounded(v) for v in x]
    if isinstance(x, dict):
        return {k: rounded(v) for k, v in x.items()}
    return x


def one(code):
    with urllib.request.urlopen(SOURCE % code, timeout=30) as r:
        data = rounded(json.load(r))
    name = "_".join(p for p in code.split("_") if p != "fe0f")
    text = json.dumps(data, separators=(",", ":"), ensure_ascii=False)
    with open(os.path.join(FOLDER, name + ".json.gz"), "wb") as f:
        f.write(gzip.compress(text.encode(), 9, mtime=0))


os.makedirs(FOLDER, exist_ok=True)
with open(sys.argv[1], encoding="utf-8") as f:
    codes = json.load(f)
with concurrent.futures.ThreadPoolExecutor(12) as pool:
    print(len(list(pool.map(one, codes))))
