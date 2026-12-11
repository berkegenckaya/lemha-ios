#!/usr/bin/env python3
# Downloads the HadeethEnc categories used by build_library.py (TR + EN, ~10 min).
# Usage: curl -s -A curl/8.4.0 "https://hadeethenc.com/api/v1/categories/list/?language=tr" -o DIR/cats_tr.json; python3 -I store/fetch_hadeethenc.py DIR
import json, os, sys, urllib.request, concurrent.futures as cf
D = sys.argv[1]
UA = {"User-Agent": "curl/8.4.0"}
def get(url):
    for _ in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30) as r:
                return json.load(r)
        except Exception as e:
            err = e
    raise err
cats = json.load(open(f"{D}/cats_tr.json"))
kids = {}
for c in cats: kids.setdefault(c["parent_id"], []).append(c["id"])
def subtree(i):
    out = [i]
    for k in kids.get(i, []): out += subtree(k)
    return out
roots = ["5", "7", "66", "67", "12", "465", "511", "340", "341", "513", "526", "514", "524", "525", "457", "469", "484", "482", "483", "441", "443", "532", "338", "85", "83", "64", "75", "271", "88", "92", "94", "407"]
want = sorted({x for r in roots for x in subtree(r)}, key=int)
cat_ids = {}
def lst(cid):
    ids, page = [], 1
    while True:
        j = get(f"https://hadeethenc.com/api/v1/hadeeths/list/?language=tr&category_id={cid}&page={page}&per_page=100")
        ids += [h["id"] for h in j["data"]]
        if page >= int(j["meta"]["last_page"]): break
        page += 1
    return cid, ids
with cf.ThreadPoolExecutor(8) as ex:
    for cid, ids in ex.map(lst, want): cat_ids[cid] = ids
json.dump(cat_ids, open(f"{D}/cat_ids.json", "w"))
allids = sorted({i for v in cat_ids.values() for i in v}, key=int)
print("categories", len(want), "hadiths", len(allids), flush=True)
os.makedirs(f"{D}/tr", exist_ok=True); os.makedirs(f"{D}/en", exist_ok=True)
def one(args):
    lang, i = args
    p = f"{D}/{lang}/{i}.json"
    if os.path.exists(p): return
    json.dump(get(f"https://hadeethenc.com/api/v1/hadeeths/one/?language={lang}&id={i}"), open(p, "w"), ensure_ascii=False)
jobs = [(l, i) for l in ("tr", "en") for i in allids]
with cf.ThreadPoolExecutor(8) as ex:
    for n, _ in enumerate(ex.map(one, jobs)):
        if n % 200 == 0: print(n, flush=True)
print("done", flush=True)
