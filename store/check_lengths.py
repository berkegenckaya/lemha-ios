"""Checks App Store Connect field lengths in store/metadata.md. Run: python3 store/check_lengths.py"""
import re
import sys
from pathlib import Path

LIMITS = {"name": 30, "subtitle": 30, "keywords": 100, "promo": 170, "description": 4000}
LABELS = {
    "name": ["Name", "Ad", "الاسم"],
    "subtitle": ["Subtitle", "Alt başlık", "العنوان الفرعي"],
    "keywords": ["Keywords", "Anahtar kelimeler", "الكلمات المفتاحية"],
}
BLOCKS = {
    "promo": ["Promotional text", "Tanıtım metni", "النص الترويجي"],
    "description": ["Description", "Açıklama", "الوصف"],
}

text = Path(__file__).with_name("metadata.md").read_text(encoding="utf-8")
sections = re.split(r"^## ", text, flags=re.M)
failed = False
for sec in sections:
    title = sec.splitlines()[0] if sec else ""
    if title.startswith("English (U.K.)"):
        title = "English (U.K.)"
    if title not in ("English (U.S.)", "English (U.K.)", "Türkçe", "العربية"):
        continue
    print(f"[{title}]")
    for key, labels in LABELS.items():
        for label in labels:
            m = re.search(rf"^\*\*{re.escape(label)}:\*\* (.+)$", sec, flags=re.M)
            if m:
                value = m.group(1).strip()
                n, b = len(value), len(value.encode("utf-8"))
                ok = n <= LIMITS[key] and (key != "keywords" or b <= 100)
                failed |= not ok
                extra = f", {b} bytes" if key == "keywords" else ""
                print(f"  {'OK ' if ok else 'TOO LONG'} {key}: {n} chars{extra}")
    for key, labels in BLOCKS.items():
        for label in labels:
            m = re.search(rf"^\*\*{re.escape(label)}:\*\*\n(.+?)(?=\n\*\*|\n---|\Z)", sec, flags=re.S | re.M)
            if m:
                value = m.group(1).strip()
                ok = len(value) <= LIMITS[key]
                failed |= not ok
                print(f"  {'OK ' if ok else 'TOO LONG'} {key}: {len(value)} chars")

iap = re.findall(r"^- (EN|TR|AR): (.+?) · (.+)$", text, flags=re.M)
print("[In-app purchases]")
for lang, name, desc in iap:
    ok = len(name) <= 30 and len(desc) <= 45
    failed |= not ok
    print(f"  {'OK ' if ok else 'TOO LONG'} {lang}: name {len(name)}, description {len(desc)}")
sys.exit(1 if failed else 0)
