"""Builds the copy-paste page for App Store Connect from metadata.md and LAUNCH.md.
Run: python3 store/build_page.py <out.html>   (template: store/page_template.html)"""
import html
import json
import re
import sys
from pathlib import Path

here = Path(__file__).parent
meta = (here / "metadata.md").read_text(encoding="utf-8")
launch = (here / "LAUNCH.md").read_text(encoding="utf-8")


def inline(md: str) -> str:
    s = html.escape(md)
    s = re.sub(r"`([^`]+)`", r"<code>\1</code>", s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"(https://[^\s<)]+)", r'<a href="\1" target="_blank" rel="noopener">\1</a>', s)
    return s


def section(title: str) -> str:
    m = re.search(rf"^## {re.escape(title)}\n(.*?)(?=^## |\Z)", meta, flags=re.S | re.M)
    return m.group(1) if m else ""


def line(sec: str, label: str) -> str:
    m = re.search(rf"^\*\*{re.escape(label)}:\*\* (.+)$", sec, flags=re.M)
    return m.group(1).strip() if m else ""


def block(sec: str, label: str) -> str:
    m = re.search(rf"^\*\*{re.escape(label)}:\*\*\n(.+?)(?=\n\*\*|\n---|\Z)", sec, flags=re.S | re.M)
    return m.group(1).strip() if m else ""


LANGS = [
    ("en", "English (U.S.)", "English (U.S.)", ["Name", "Subtitle", "Keywords", "Promotional text", "Description", "What's New (1.0)"]),
    ("tr", "Türkçe", "Türkçe", ["Ad", "Alt başlık", "Anahtar kelimeler", "Tanıtım metni", "Açıklama", "Yenilikler (1.0)"]),
    ("ar", "العربية", "العربية", ["الاسم", "العنوان الفرعي", "الكلمات المفتاحية", "النص الترويجي", "الوصف", "الجديد (1.0)"]),
]
FIELDS = [("name", "Name", 30), ("subtitle", "Subtitle", 30), ("keywords", "Keywords", 100),
          ("promo", "Promotional Text", 170), ("description", "Description", 4000), ("whatsnew", "What's New", 4000)]

langs = []
for code, title, label, keys in LANGS:
    sec = section(title)
    values = [line(sec, keys[0]), line(sec, keys[1]), line(sec, keys[2]),
              block(sec, keys[3]), block(sec, keys[4]), line(sec, keys[5])]
    langs.append({"code": code, "label": label, "dir": "rtl" if code == "ar" else "ltr",
                  "fields": [{"id": f[0], "label": f[1], "limit": f[2], "value": v} for f, v in zip(FIELDS, values)]})

iap_sec = section("In-App Purchases (App Store Connect › Monetization)")
rows = []
for r in re.findall(r"^\| `([^`]+)` \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \|$", iap_sec, flags=re.M):
    rows.append({"id": r[0], "type": r[1].strip(), "ref": r[2].strip(), "usd": r[3].strip(), "try": r[4].strip(), "notes": r[5].strip()})
names = {}
current = None
for ln in iap_sec.splitlines():
    m = re.match(r"^\*\*(Monthly|Yearly|Lifetime)\*\*$", ln)
    if m:
        current = m.group(1)
        continue
    m = re.match(r"^- (EN|TR|AR): (.+?) · (.+)$", ln)
    if m and current:
        names.setdefault(m.group(1).lower(), []).append({"plan": current, "name": m.group(2), "desc": m.group(3)})
group = re.search(r"Group display name: (.+)$", iap_sec, flags=re.M).group(1)
review_iap = re.search(r"^Review information for each product: (.+)$", iap_sec, flags=re.M).group(1)

general = meta.split("---")[0]
urls = re.findall(r"^- (Privacy Policy URL|Support URL|Marketing URL): (.+)$", general, flags=re.M)
facts = re.findall(r"^(Category|Age rating|Price|Devices|Copyright): (.+)$", general, flags=re.M)
review_notes = section("App Review notes").strip()
privacy = section("App Privacy (questionnaire)").strip()

steps = []
for part in re.split(r"^## ", launch, flags=re.M)[1:]:
    head, *body = part.split("\n")
    items, notes = [], []
    for ln in body:
        m = re.match(r"^- \[( |x)\] (.+)$", ln)
        if m:
            items.append({"done": m.group(1) == "x", "html": inline(m.group(2))})
        elif ln.startswith("- ") or (ln.strip() and not ln.startswith("#")):
            notes.append(inline(ln[2:] if ln.startswith("- ") else ln))
    steps.append({"title": head.strip(), "items": items, "notes": notes})

data = {"langs": langs, "iap": {"rows": rows, "names": names, "group": group, "review": review_iap},
        "urls": [{"label": a, "value": b} for a, b in urls], "facts": [{"label": a, "value": b} for a, b in facts],
        "review": review_notes, "privacy": privacy, "steps": steps}

template = (here / "page_template.html").read_text(encoding="utf-8")
out = template.replace("/*DATA*/null", json.dumps(data, ensure_ascii=False).replace("</", "<\\/"))
Path(sys.argv[1]).write_text(out, encoding="utf-8")
print("wrote", sys.argv[1], len(out), "bytes;", len(rows), "products,", sum(len(s["items"]) for s in steps), "checklist items")
