"""Illustrative composition of in-project PNG sprites; not an actual Godot capture."""
from PIL import Image, ImageDraw, ImageFont, ImageEnhance
from pathlib import Path
import random, math
R=Path(__file__).resolve().parents[1]
assets=R/'assets'
ui_font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
ui_bold='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
font=lambda size,bold=False:ImageFont.truetype(ui_bold if bold else ui_font,size)
W,H=1280,720
bg=Image.new('RGBA',(W,H),(0,0,0,255))
ground=Image.open(assets/'terrain'/'karakuyu_ground.png').convert('RGBA')
# Camera composition at scale 1.3 - pull exact terrain tiles, nearest scaling.
scale=1.30
cw,ch=math.ceil(W/scale),math.ceil(H/scale)
cx,cy=1250,820
bx,by=int(cx-cw/2),int(cy-ch/2)
region=ground.crop((bx,by,bx+cw,by+ch))
bg.alpha_composite(region.resize((W,H),Image.Resampling.NEAREST))
items=[]
def obj(path,x,y):items.append((y,path,x,y))
for variant,x,y in [(0,610,514),(1,920,428),(2,1605,494),(3,1950,560),(4,552,1105),(1,930,1210),(0,1710,1182)]:
 obj(assets/'objects'/f'house_{variant}.png',x,y)
rg=random.Random(4618)
for j in range(52):
 x=rg.randint(500,1960); y=rg.randint(420,1230)
 if ((x-1260)/470)**2+((y-810)/310)**2<1: continue
 if abs(x-920)<120 and abs(y-428)<80:continue
 obj(assets/'objects'/f'tree_{j%5}.png',x,y)
for x,y in [(1000,800),(1530,850),(1200,1080),(1610,615)]:obj(assets/'objects'/'lantern.png',x,y)
obj(assets/'objects'/'stage.png',1250,780)
obj(assets/'objects'/'well.png',1475,830)
obj(assets/'objects'/'altar.png',1250,1032)
charimgs=[assets/'characters'/f'koylu_{i}.png' for i in range(1,7)]
rg=random.Random(8)
for j in range(19):
 x=1250+rg.randint(-200,200); y=850+rg.randint(-140,175)
 items.append((y,(charimgs[j%6],True),x,y))
items.append((887,(assets/'characters'/'kurucu.png',True),1250,887))
for y,p,x,z in sorted(items,key=lambda v:v[0]):
 sx=int((x-bx)*scale); sy=int((z-by)*scale)
 if isinstance(p,tuple):
  src=Image.open(p[0]).convert('RGBA').crop((0,0,32,48))
 else:src=Image.open(p).convert('RGBA')
 tw,th=int(src.width*scale),int(src.height*scale)
 if sx+tw <0 or sx-tw>W or sy<-60 or sy>H+120:continue
 sprite=src.resize((tw,th),Image.Resampling.NEAREST)
 bg.alpha_composite(sprite,(sx-tw//2,sy-th))
# Night haze, but not too heavy
shade=Image.new('RGBA',(W,H),(20,32,39,42));bg=Image.alpha_composite(bg,shade)
d=ImageDraw.Draw(bg)
boxbg=(16,26,29,238); border=(117,95,65,255)
def panel(x,y,w,h):
 d.rounded_rectangle((x+4,y+5,x+w+4,y+h+5),radius=9,fill=(0,0,0,80))
 d.rounded_rectangle((x,y,x+w,y+h),radius=9,fill=boxbg,outline=border,width=2)
def text(x,y,s,size=15,color=(231,217,185,255),bold=False):d.text((x,y),s,font=font(size,bold),fill=color)
panel(14,10,1252,63)
text(29,18,'TANRILARIN ÇAĞI',24,(236,192,122,255),True)
text(31,50,'KARAKUYU • GODOT 0.1',10,(183,173,151,255))
text(614,18,'12. GÜN    08:47    İLKBAHAR',18,(237,225,199,255),True)
text(616,49,'AÇIK  |  KÜLLERİN YOLU  |  VAAZ 1',11,(185,181,167,255))
panel(14,85,262,438)
text(29,104,'İNANCIN • YÖNETİM',16,(227,192,127,255),True)
for i,ln in enumerate(['İnanç: Küllerin Yolu','Mürit: 0 / 30 köylü','Altın: 16','Odun: 8   Taş: 3','Vaaz: 6 saatte bir']):text(29,140+i*24,ln,14)
def btn(x,y,w,t):
 d.rounded_rectangle((x,y,x+w,y+34),radius=5,fill=(48,53,47,255),outline=(111,104,77,255),width=1)
 text(x+12,y+8,t,12,(233,198,141,255),True)
btn(29,285,232,'V • CANLI VAAZ BAŞLAT')
btn(29,333,111,'+1 SAAT');btn(148,333,113,'+1 GÜN')
btn(29,376,232,'OYUN HIZI 1×')
btn(29,421,111,'KAYDET');btn(148,421,113,'YÜKLE')
btn(29,466,232,'SUNAK İNŞA ET')
panel(14,531,262,172)
text(29,545,'KÖY GÜNLÜĞÜ',16,(227,192,127,255),True)
for i,ln in enumerate(['Köylüler meydanda.','Ahmet odunculuk yapıyor.','Vaaz başlatılmayı bekliyor.','WASD: yürü • V: vaaz']):text(29,582+i*24,ln,12)
panel(987,85,278,618)
text(1001,102,'KÖYLÜLER & MÜRİTLER',16,(227,192,127,255),True)
for i,ln in enumerate(['Ahmet • 36 yaşında','Oduncu • Gelenekçi','Gelir: 17 / gün','Cüzdan: 28 altın','','İlgi: 38/100','Güven: 29/100','Şüphe: 19/100']):text(1002,146+i*24,ln,13)
text(1002,358,'MÜRİT LİSTESİ',15,(227,192,127,255),True)
d.rounded_rectangle((1001,387,1248,497),radius=4,fill=(20,33,37,255),outline=(77,73,58,255))
text(1013,403,'Henüz müridin yok.',13,(185,177,155,255))
btn(1001,536,115,'ODUN TOPLA');btn(1131,536,115,'TAŞ TOPLA')
btn(1001,579,115,'BAĞIŞ TOPLA');btn(1131,579,115,'DİNLEN')
text(1000,658,'E: Konuş • NPC’ye tıkla: incele',11)
panel(300,485,660,216)
text(319,501,'CANLI VAAZ • 1. SÖZ / 3',16,(236,192,122,255),True)
text(319,530,'Köylüler yaklaşırken söylediğin sözleri seçiyorsun.',12)
for i,s in enumerate(['1. Aç kalan komşunu doyur!','2. Karanlığa boyun eğmeyin!','3. Eski tanrılar bizi terk etti!']):btn(319,562+i*43,618,s)
# Non-engine capture warning always explicit.
text(308,465,'SANAT + ARAYÜZ ÖNİZLEMESİ • GERÇEK GODOT EKRAN YAKALAMASI DEĞİL',10,(255,241,186,255),True)
out=R/'docs'/'SAHNE_ONIZLEMESI.png'
bg.convert('RGB').save(out,optimize=True)
print(out)
