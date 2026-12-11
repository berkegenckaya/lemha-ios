#!/usr/bin/env python3
"""Builds App/Resources/library.json and App/Resources/sharh.json from a HadeethEnc download.

Usage: python3 -I store/build_library.py <download dir with cats_tr.json, cat_ids.json, tr/, en/>

HadeethEnc text is never shortened or reworded. The only processing is splitting off the narrator
line (HadeethEnc's own hadeeth_intro) and, for Arabic, taking the quoted saying when the narration
holds exactly one «…» quote.
"""
import json, re, sys, unicodedata
from pathlib import Path

SRC = Path(sys.argv[1])
ROOT = Path(__file__).resolve().parent.parent
OUT_LIB = ROOT / "App/Resources/library.json"
OUT_SHARH = ROOT / "App/Resources/sharh.json"
OUT_POOL = ROOT / "Shared/Resources/pool.json"

cats = json.load(open(SRC / "cats_tr.json"))
cat_ids = json.load(open(SRC / "cat_ids.json"))
kids = {}
for c in cats:
    kids.setdefault(c["parent_id"], []).append(c["id"])


def subtree(i):
    out = [i]
    for k in kids.get(i, []):
        out += subtree(k)
    return out


def ids_of(*cids):
    out = []
    for cid in cids:
        for i in cat_ids.get(str(cid), []):
            if i not in out:
                out.append(i)
    return out


# Review-safety filter (store/ROADMAP.md): jihad, al-wala wal-bara, hudud and crimes, rebellion,
# battles, and harsh texts about other faiths stay out.
EXCLUDED_CATS = set()
for root in ["68", "110", "127", "128", "139", "354", "403", "409", "576"]:
    EXCLUDED_CATS |= set(subtree(root))
# Whole words at the start, checked on the hadith text only (the explanation often names these to rule them out).
EXCLUDED_WORDS = re.compile(r"(?<![\wçğıöşüâîû])(yahudi|hristiyan|nasrani|nasran|müşrik|kâfir|kafir|cihad|cihat|savaş|öldür|kılıç|recm|zina|zinâ|hırsız)", re.I)

records = {}


def load(i):
    if i in records:
        return records[i]
    tr = json.load(open(SRC / "tr" / f"{i}.json"))
    enp = SRC / "en" / f"{i}.json"
    en = json.load(open(enp)) if enp.exists() else None
    records[i] = (tr, en)
    return records[i]


def grade_label(text):
    t = (text or "").lower()
    if "isnad" in t:
        return None  # a sound chain alone is not a grade for the hadith
    if "sahih" in t and "hasen" in t:
        return {"tr": "Hasen sahih", "en": "Hasan sahih", "ar": "حسن صحيح"}
    if "sahih" in t:
        return {"tr": "Sahih", "en": "Sahih", "ar": "صحيح"}
    if "hasen" in t:
        return {"tr": "Hasen", "en": "Hasan", "ar": "حسن"}
    return None


COLLECTORS = [
    ("Buhârî", "Bukhari", "البخاري"), ("Müslim", "Muslim", "مسلم"), ("Ebû Dâvûd", "Abu Dawud", "أبو داود"),
    ("Tirmizî", "Tirmidhi", "الترمذي"), ("Nesâî", "Nasa'i", "النسائي"), ("İbn Mâce", "Ibn Majah", "ابن ماجه"),
    ("Ahmed", "Ahmad", "أحمد"), ("Mâlik", "Malik", "مالك"), ("Dârimî", "Darimi", "الدارمي"),
]


def collectors(attribution):
    a = attribution.lower()
    names = []
    if "muttefekun" in a:
        names += [COLLECTORS[0], COLLECTORS[1]]
    for c in COLLECTORS:
        key = c[0].lower().replace("â", "a").replace("î", "i").replace("û", "u")
        plain = a.replace("â", "a").replace("î", "i").replace("û", "u")
        if key in plain and c not in names:
            names.append(c)
    order = {c: n for n, c in enumerate(COLLECTORS)}
    names.sort(key=lambda c: order[c])
    if not names:
        return None
    return {"tr": ", ".join(c[0] for c in names), "en": ", ".join(c[1] for c in names), "ar": "، ".join(c[2] for c in names)}


def body(full, intro):
    full = full.strip()
    intro = (intro or "").strip()
    if intro and full.startswith(intro):
        rest = full[len(intro):].strip()
        if rest:
            return rest, intro
    return full, None


def arabic_saying(text):
    """The saying without the narrator chain: the one «…» quote, or from the first « to the last »."""
    quotes = re.findall(r"«([^«»]+)»", text)
    if len(quotes) == 1 and len(quotes[0]) > 12:
        return quotes[0].strip()
    if len(quotes) > 1:
        start, end = text.find("«"), text.rfind("»")
        prefix = text[:start].strip()
        # Only a short narrator chain ("عن فلان ... قال:") is split off, never part of the story.
        if 0 <= start < end and len(prefix) < 160 and prefix.endswith(":"):
            return text[start:end + 1].strip()
    return text.strip()


def clean_hint(h):
    return h.replace("\r", "").strip()


items = {}
sharh = {}


def take(i):
    """Returns the item id for a HadeethEnc record, or None when it is left out."""
    tr, en = load(i)
    if set(tr.get("categories", [])) & EXCLUDED_CATS:
        return None
    grade = grade_label(tr.get("grade"))
    if grade is None:
        return None
    if EXCLUDED_WORDS.search(tr["hadeeth"]):
        return None
    source = collectors(tr.get("attribution", ""))
    if source is None:
        return None
    iid = f"he{i}"
    if iid in items:
        return iid
    tr_text, tr_intro = body(tr["hadeeth"], tr.get("hadeeth_intro"))
    if en:
        en_text, en_intro = body(en["hadeeth"], en.get("hadeeth_intro"))
    else:
        en_text, en_intro = tr_text, None
    items[iid] = {
        "id": iid, "type": "hadith",
        "arabic": arabic_saying(tr["hadeeth_ar"]),
        "text": {"tr": tr_text, "en": en_text},
        "source": source, "grade": grade, "tags": [],
    }
    entry = {"tr": {"intro": tr_intro, "explanation": tr["explanation"].strip(), "hints": [clean_hint(h) for h in tr.get("hints", []) if h.strip()],
                    "attribution": tr.get("attribution"), "gradeText": tr.get("grade")},
             "ar": {"intro": None, "explanation": tr["explanation_ar"].strip(), "hints": [clean_hint(h) for h in tr.get("hints_ar", []) if h.strip()],
                    "attribution": tr.get("attribution_ar"), "gradeText": tr.get("grade_ar")}}
    if en:
        entry["en"] = {"intro": en_intro, "explanation": en["explanation"].strip(), "hints": [clean_hint(h) for h in en.get("hints", []) if h.strip()],
                       "attribution": en.get("attribution"), "gradeText": en.get("grade")}
    sharh[iid] = entry
    return iid


def L(tr, en, ar):
    return {"tr": tr, "en": en, "ar": ar}


def group(gid, title, sub, ids, arabic=None):
    taken = []
    for i in ids:
        iid = take(i)
        if iid and iid not in taken:
            taken.append(iid)
    g = {"id": gid, "title": title, "subtitle": sub, "items": taken}
    if arabic:
        g["arabic"] = arabic
    return g


def keyword_ids(pattern, pool):
    rx = re.compile(pattern, re.I)
    out = []
    for i in pool:
        tr, _ = load(i)
        if rx.search(tr["hadeeth"]):
            out.append(i)
    return out


all_downloaded = sorted({i for v in cat_ids.values() for i in v}, key=int)

hadith_topics = [
    group("ahlak", L("Güzel Ahlak", "Good Character", "حسن الخلق"), L("Yumuşaklık, cömertlik, tevazu", "Gentleness, generosity, humility", "الرفق والكرم والتواضع"), ids_of(282), "الأخلاق"),
    group("aile", L("Anne-Baba ve Akraba", "Parents and Relatives", "الوالدان والأرحام"), L("İyilik, sıla-i rahim", "Kindness, family ties", "البر وصلة الرحم"), ids_of(273, 274), "البر"),
    group("kalp", L("Kalbin Amelleri", "Deeds of the Heart", "أعمال القلوب"), L("İhlas, tevekkül, niyet", "Sincerity, trust, intention", "الإخلاص والتوكل والنية"), ids_of(280, 314), "القلوب"),
    group("tovbe", L("Tövbe ve Bağışlanma", "Repentance and Forgiveness", "التوبة والمغفرة"), L("Rahmet, istiğfar", "Mercy, seeking forgiveness", "الرحمة والاستغفار"), ids_of(321), "التوبة"),
    group("ilim", L("İlim", "Knowledge", "العلم"), L("Öğrenmek ve öğretmek", "Learning and teaching", "التعلم والتعليم"), ids_of(270, 629, 284), "العلم"),
    group("salih", L("Salih Ameller", "Good Deeds", "الأعمال الصالحة"), L("Küçük iyilikler, sadaka", "Small kindnesses, charity", "صغار الحسنات والصدقة"), ids_of(277, 281, 511), "الأعمال"),
    group("kuran", L("Kur'an'ın Fazileti", "Virtues of the Qur'an", "فضائل القرآن"), L("Okumak, ezberlemek", "Reciting, memorising", "التلاوة والحفظ"), ids_of(272, 39, 40, 285), "القرآن"),
    group("dunya", L("Dünya ve Ahiret", "This World and the Next", "الدنيا والآخرة"), L("Zühd, kanaat", "Detachment, contentment", "الزهد والقناعة"), ids_of(316, 319, 317, 320), "الزهد"),
    group("selam", L("Selam ve Sohbet", "Greeting and Speech", "السلام والكلام"), L("Konuşma adabı", "Manners of speech", "آداب الكلام"), ids_of(286, 287, 636), "الآداب"),
    group("adap", L("Günlük Adaplar", "Daily Manners", "آداب يومية"), L("Yemek, uyku, yolculuk", "Eating, sleep, travel", "الطعام والنوم والسفر"), ids_of(290, 292, 293, 295, 296, 297, 298, 291, 294), "الآداب"),
    group("komsu", L("Komşu ve Misafir", "Neighbours and Guests", "الجار والضيف"), L("Hak ve ikram", "Rights and hospitality", "الحق والإكرام"), keyword_ids(r"komşu|misafir", all_downloaded), "الجار"),
    group("hayvan", L("Hayvanlara Merhamet", "Mercy to Animals", "الرفق بالحيوان"), L("Şefkat ve hak", "Kindness and rights", "الرحمة والحق"), ids_of(341), "الرحمة"),
    group("nefis", L("Nefsin Terbiyesi", "Refining the Self", "تزكية النفس"), L("Sabır, haya, kanaat", "Patience, modesty, contentment", "الصبر والحياء والقناعة"), ids_of(322, 315), "التزكية"),
    group("namaz", L("Namaz", "Prayer", "الصلاة"), L("Fazileti, cemaat, gece namazı", "Its virtue, congregation, night prayer", "فضلها والجماعة وقيام الليل"), ids_of(457, 469, 484, 482, 483), "الصلاة"),
    group("oruc", L("Oruç ve Ramazan", "Fasting and Ramadan", "الصيام ورمضان"), L("Fazileti, sahur, Kadir Gecesi", "Its virtue, suhur, Laylat al-Qadr", "فضله والسحور وليلة القدر"), ids_of(513, 514, 524, 525, 526), "الصيام"),
    group("temizlik", L("Abdest ve Temizlik", "Wudu and Purity", "الوضوء والطهارة"), L("Fazileti ve adabı", "Its virtue and manners", "فضله وآدابه"), ids_of(441, 443), "الطهارة"),
    group("hac", L("Hac ve Umre", "Hajj and Umrah", "الحج والعمرة"), L("Fazileti", "Its virtue", "فضله"), ids_of(532), "الحج"),
    group("iman", L("Tevhid ve İman", "Faith and Tawhid", "التوحيد والإيمان"), L("İmanın şubeleri, artması", "Branches of faith, its growth", "شعب الإيمان وزيادته"), ids_of(271, 88, 92, 94), "الإيمان"),
    group("kader", L("Kader ve Tevekkül", "Decree and Trust", "القدر والتوكل"), L("Allah'ın takdirine rıza", "Contentment with God's decree", "الرضا بقضاء الله"), ids_of(64), "القدر"),
    group("melekler", L("Melekler", "Angels", "الملائكة"), L("Görevleri ve halleri", "Their roles and states", "أعمالهم وأحوالهم"), ids_of(75), "الملائكة"),
    group("ahiret", L("Cennet ve Ahiret", "Paradise and the Hereafter", "الجنة والآخرة"), L("Kabir, kıyamet, cennet", "The grave, the Last Day, Paradise", "القبر والقيامة والجنة"), ids_of(324, 85, 83, 323), "الآخرة"),
    group("gunah", L("Günahlardan Sakınmak", "Guarding Against Sins", "اجتناب الذنوب"), L("Büyük ve küçük günahlar", "Major and minor sins", "الكبائر والصغائر"), ids_of(318), "التقوى"),
    group("guzellik", L("İslam'ın Güzellikleri", "The Beauty of Islam", "محاسن الإسلام"), L("Haklar, kolaylık, adalet", "Rights, ease, justice", "الحقوق واليسر والعدل"), ids_of(338, 340), "الإسلام"),
    group("kissalar", L("Geçmiş Ümmetlerden", "Stories of Earlier Peoples", "قصص الأمم السابقة"), L("Kıssalar ve ibretler", "Stories and lessons", "قصص وعبر"), ids_of(407), "القصص"),
    group("sakinilacak", L("Sakınılacak Huylar", "Traits to Avoid", "أخلاق مذمومة"), L("Öfke, kibir, haset", "Anger, arrogance, envy", "الغضب والكبر والحسد"), ids_of(283), "الأخلاق"),
]
hadith_topics = [t for t in hadith_topics if len(t["items"]) >= 3]

semail = ids_of(*[i for i in subtree("406") if i not in subtree("646") and i not in subtree("647")])
ahlaki = ids_of(646)
sunneti = ids_of(647)
life_exclude = set(semail) | set(ahlaki) | set(sunneti) | set(ids_of(403, 404))
hayati = [i for i in ids_of(367) if i not in life_exclude]

seerah = [
    group("hayati", L("Hayatı", "His Life", "حياته"), L("Ailesi · Hicret · Vefatı", "Family · Hijra · Passing", "أهله · الهجرة · الوفاة"), hayati),
    group("semail", L("Şemail", "Appearance", "شمائله"), L("Görünüşü · Yemesi ve içmesi · Giyimi", "Appearance · Food and drink · Dress", "صفته · طعامه وشرابه · لباسه"), semail),
    group("ahlaki", L("Ahlakı", "Character", "أخلاقه"), L("Cömertliği · Tevazusu · Rahmeti", "Generosity · Humility · Mercy", "كرمه · تواضعه · رحمته"), ahlaki),
    group("sunneti", L("Sünneti", "His Way", "سنته"), L("Namazı · Ailesiyle · Günlük hayatı", "Prayer · Family · Daily life", "صلاته · أهله · يومه"), sunneti),
    group("sahabe", L("Sahabe", "Companions", "الصحابة"), L("Faziletleri", "Their virtues", "فضائلهم"), ids_of(276, 101, 103, 631, 275, 105, 106)),
]
seerah = [t for t in seerah if len(t["items"]) >= 3]

dhikr = [
    group("sabahaksam", L("Sabah-Akşam", "Morning and Evening", "الصباح والمساء"), L("Sabah ve akşam", "Morning and evening", "الصباح والمساء"), ids_of(301)),
    group("namaz", L("Namaz sonrası", "After Prayer", "بعد الصلاة"), L("Namazda ve sonrasında", "In and after prayer", "في الصلاة وبعدها"), ids_of(465)),
    group("uyku", L("Uyku", "Sleep", "النوم"), L("Yatarken ve uyanınca", "At bedtime and waking", "عند النوم والاستيقاظ"), ids_of(293)),
    group("sikinti", L("Sıkıntı anında", "In Hardship", "عند الكرب"), L("Daraldığında", "When distressed", "عند الضيق"), ids_of(307, 308)),
    group("gunluk", L("Ev ve mescit", "Home and Mosque", "البيت والمسجد"), L("Girerken ve çıkarken", "Entering and leaving", "عند الدخول والخروج"), ids_of(303, 305, 306)),
    group("dualar", L("Sünnetten dualar", "Prayers from the Sunnah", "أدعية من السنة"), L("Her zaman", "Any time", "في كل وقت"), ids_of(313)),
    group("fazilet", L("Zikrin fazileti", "Virtue of Remembrance", "فضل الذكر"), L("Zikir", "Remembrance", "الذكر"), ids_of(278, 300, 299, 302)),
    group("adab", L("Duanın adabı", "Manners of Prayer", "آداب الدعاء"), L("Dua", "Supplication", "الدعاء"), ids_of(279, 311, 312)),
]
dhikr = [t for t in dhikr if len(t["items"]) >= 2]

# Sharh for the hadiths already in content.json, matched on the Arabic text.
def norm_ar(s):
    s = unicodedata.normalize("NFKD", s)
    s = "".join(ch for ch in s if not (0x064B <= ord(ch) <= 0x065F or ord(ch) in (0x0670, 0x0640) or 0x06D6 <= ord(ch) <= 0x06ED))
    s = re.sub(r"[أإآٱ]", "ا", s).replace("ة", "ه").replace("ى", "ي")
    return re.findall(r"[ء-ي]+", s)


content = json.load(open(ROOT / "Shared/Resources/content.json"))
corpus = []
for i in all_downloaded:
    tr, _ = load(i)
    corpus.append((i, set(norm_ar(tr["hadeeth_ar"]))))
matched = {}
for item in content:
    if item["type"] != "hadith":
        continue
    words = set(norm_ar(item["arabic"]))
    if len(words) < 4:
        continue
    best, score = None, 0
    for i, cw in corpus:
        s = len(words & cw) / len(words)
        if s > score:
            best, score = i, s
    if score >= 0.85:
        tr, en = load(best)
        if take(best):
            sharh[item["id"]] = sharh[f"he{best}"]
            matched[item["id"]] = (best, round(score, 2))

used = {i for g in hadith_topics + seerah + dhikr for i in g["items"]}
library = {
    "source": "HadeethEnc.com",
    "downloaded": "2026-12-11",
    "hadith": hadith_topics,
    "seerah": seerah,
    "dhikr": dhikr,
    "items": [items[i] for i in sorted(used, key=lambda x: int(x[2:]))],
}
sharh = {k: v for k, v in sharh.items() if k in used or k in matched}
OUT_LIB.write_text(json.dumps(library, ensure_ascii=False, separators=(",", ":")))
OUT_SHARH.write_text(json.dumps(sharh, ensure_ascii=False, separators=(",", ":")))

for name, groups in (("hadith", hadith_topics), ("seerah", seerah), ("dhikr", dhikr)):
    print(name, [(g["id"], len(g["items"])) for g in groups])
print("items", len(used), "sharh", len(sharh), "matched content hadiths", len(matched))
print(matched)


# Widget pool: library hadiths whose full translation fits the medium widget (140 characters; the
# Arabic line is left out there when it is longer). Shared with the widget through pool.json.
WIDGET_MAX = 140
# Kept in the library, left out of the widget: rulings and texts that read wrong alone on a home
# screen without their explanation, praise of particular Companions, and a garbled record.
WIDGET_SKIP = {
    "he2986", "he4521", "he5830", "he58102", "he65371", "he65081", "he65082", "he8914", "he8945",
    "he8951", "he65553", "he65739", "he11148", "he11169", "he3773", "he10416", "he6982", "he65043",
    "he6265", "he65022", "he65038",
}
NEED_TAGS = {"tovbe": "forgiveness", "ilim": "knowledge", "aile": "family", "kader": "patience", "kuran": "quran"}
group_of = {}
for g in hadith_topics + seerah + dhikr:
    for i in g["items"]:
        group_of.setdefault(i, []).append(g["id"])
twins = {f"he{v[0]}" for v in matched.values()}
pool, seen_text = [], set()
for iid in sorted(used, key=lambda x: int(x[2:])):
    it = items[iid]
    text = it["text"]["tr"]
    if len(text) > WIDGET_MAX or iid in WIDGET_SKIP or iid in twins or text in seen_text:
        continue
    seen_text.add(text)
    groups = group_of[iid]
    tags = ["hadeethenc"]
    tags += sorted({NEED_TAGS[g] for g in groups if g in NEED_TAGS})
    if "oruc" in groups:
        tags.append("ramadan")
    if any(g in {x["id"] for x in seerah} for g in groups):
        tags.append("seerah")
    if any(g in {x["id"] for x in dhikr} for g in groups):
        tags.append("dhikr")
    if "sabahaksam" in groups or "uyku" in groups:
        tags.append("evening" if re.search(r"gece|akşam|yat", text, re.I) else "morning")
    pool.append({**it, "tags": tags})
OUT_POOL.write_text(json.dumps(pool, ensure_ascii=False, indent=0))
print("widget pool", len(pool))
