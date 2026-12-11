import json, subprocess, os
from PIL import Image
SP=os.path.dirname(os.path.abspath(__file__))  # raw/ (from cap.sh) and frames/ live here
REPO=os.path.abspath(os.path.join(SP,'../../..'))
FONTS=REPO+'/Shared/Resources/Fonts'
CHROME='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
SHOTS=[
 ('editor',{'tr':('WIDGET','Her bakışta\nbir ayet',"Kilit ve Ana Ekranında Kur'an, hadis ve zikir. Altı renk, altı süsleme."),
            'en':('WIDGETS','A verse at\nevery glance','Quran, hadith and dhikr on your Lock and Home Screen. Six colors, six ornaments.'),
            'ar':('الودجت','آيةٌ\nفي كل لمحة','القرآن والحديث والذكر على شاشة القفل والشاشة الرئيسية. ستة ألوان وست زخارف.')}),
 ('hadithtopics',{'tr':('YENİ · HADİS KÜTÜPHANESİ',"1.000'den fazla\nsahih hadis",'25 konu başlığında sahih ve hasen rivayetler, HadeethEnc kaynaklı.'),
            'en':('NEW · HADITH LIBRARY','More than 1,000\nauthentic hadith','Sahih and hasan narrations in 25 topics, from HadeethEnc.'),
            'ar':('جديد · مكتبة الحديث','أكثر من ١٠٠٠\nحديث صحيح','روايات صحيحة وحسنة في ٢٥ موضوعًا، من موسوعة الأحاديث النبوية.')}),
 ('hadith',{'tr':('ŞERH','Her hadisin\nşerhi yanında','Açıklaması ve hadisten çıkan dersler, Türkçe ve Arapça.'),
            'en':('EXPLANATION','Explanation for\nevery hadith','The commentary and the lessons drawn from it, in English and Arabic.'),
            'ar':('الشرح','شرحُ كل حديث\nوفوائده','الشرح والفوائد المستنبطة من كل حديث.')}),
 ('home',{'tr':('BUGÜN','Güne bir hadisle\nbaşla','Sabah, öğle, akşam: vakte göre ayet, hadis ve zikir.'),
            'en':('TODAY','Begin the day\nwith a hadith','Morning, noon, evening: verses, hadith and dhikr for the time of day.'),
            'ar':('اليوم','ابدأ يومك\nبحديث','آيات وأحاديث وأذكار تناسب وقتك، صباحًا وظهرًا ومساءً.')}),
 ('verse',{'tr':('TEFSİR','Her ayetin\ntefsiri yanında','El-Muhtasar tefsiri Türkçe, İngilizce ve Arapça. Tek dokunuşla.'),
            'en':('TAFSIR','Tafsir for\nevery verse','Al-Mukhtasar commentary in English, Turkish and Arabic. One tap away.'),
            'ar':('التفسير','تفسير كل آية\nبجانبها','المختصر في تفسير القرآن الكريم، بلمسة واحدة.')}),
 ('seerah',{'tr':('SİYER','Peygamberimizin\nhayatından','Hayatı, şemaili, ahlakı ve sünneti; sahabenin faziletleri.'),
            'en':('SEERAH',"From the\nProphet's life",'His life, appearance, character and Sunnah; the virtues of the Companions.'),
            'ar':('السيرة','من سيرة\nالنبي ﷺ','حياته وشمائله وأخلاقه وسنته، وفضائل الصحابة.')}),
 ('dhikr',{'tr':('DUA VE ZİKİR','Sünnetten dualar\nve zikirler','Sabah-akşam, namaz sonrası, uyku öncesi. Vakti gelen öne çıkar.'),
            'en':('PRAYERS AND DHIKR','Prayers and dhikr\nfrom the Sunnah','Morning and evening, after prayer, before sleep. The right ones come first.'),
            'ar':('الأدعية والأذكار','أدعية وأذكار\nمن السنة','أذكار الصباح والمساء وبعد الصلاة وقبل النوم، بحسب الوقت.')}),
]
CSS=f"""
@font-face{{font-family:Newsreader;src:url('file://{FONTS}/Newsreader.ttf');font-weight:200 800}}
@font-face{{font-family:Amiri;src:url('file://{FONTS}/Amiri-Regular.ttf')}}
@font-face{{font-family:Amiri;src:url('file://{FONTS}/Amiri-Bold.ttf');font-weight:700}}
body{{margin:0}}
"""
def page(name,lang,k,h1,sub):
    ar=lang=='ar'; d='rtl' if ar else 'ltr'
    h1f="'Amiri',serif;font-weight:700" if ar else "'Newsreader',serif;font-weight:500"
    h1s='136px' if ar else '128px'
    subf="'Amiri',serif" if ar else "'Inter',sans-serif"
    subs='52px' if ar else '44px'
    kf="'Amiri',serif;font-size:40px;letter-spacing:0" if ar else "'Inter',sans-serif;font-size:30px;letter-spacing:6px"
    return f"""<!doctype html><html><head><meta charset=utf-8>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&display=swap" rel=stylesheet>
<style>{CSS}</style></head><body>
<div dir={d} style="width:1320px;height:2868px;position:relative;overflow:hidden;background:radial-gradient(120% 60% at 50% 0%,#1A3A2F 0%,#0D1512 70%);color:#F4EEDF">
 <div style="position:absolute;left:0;right:0;top:180px;display:flex;flex-direction:column;align-items:center;gap:34px;padding:0 100px;text-align:center">
  <div style="font-family:{kf};font-weight:600;color:#E3B35C">{k}</div>
  <h1 style="margin:0;font-family:{h1f};font-size:{h1s};line-height:1.05;white-space:pre-line;color:#F7F3EA">{h1}</h1>
  <p style="margin:0;font-family:{subf};font-size:{subs};line-height:1.4;color:rgba(244,238,223,.78);max-width:1060px">{sub}</p>
 </div>
 <div style="position:absolute;left:180px;top:890px;width:960px;height:2088px;box-sizing:border-box;border:20px solid #050807;border-radius:150px;overflow:hidden;background:#000;box-shadow:0 60px 140px rgba(0,0,0,.6),0 0 0 3px rgba(227,179,92,.45)">
  <img src="file://{SP}/raw/{name}_{lang}.png" style="width:100%;height:100%;object-fit:cover;object-position:top;display:block">
 </div>
</div></body></html>"""
os.makedirs(SP+'/frames/html',exist_ok=True)
out69=REPO+'/store/screenshots/6.9'; out63=REPO+'/store/screenshots/6.3'
for i,(name,copy) in enumerate(SHOTS,1):
    for lang,(k,h1,sub) in copy.items():
        h=f'{SP}/frames/html/{lang}_{i}.html'; open(h,'w').write(page(name,lang,k,h1,sub))
        png=f'{out69}/{lang}_{i}.png'
        subprocess.run([CHROME,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',
            '--virtual-time-budget=4000','--force-device-scale-factor=1','--window-size=1320,2868',f'--screenshot={png}','file://'+h],capture_output=True)
        Image.open(png).convert('RGB').resize((1206,2622),Image.LANCZOS).save(f'{out63}/{lang}_{i}.png')
        print('ok',lang,i,Image.open(png).size)
