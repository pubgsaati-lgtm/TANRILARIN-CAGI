"""Original pixel art generator for TANRILARIN CAGI (CC0-like self-created project assets).
Python 3 + Pillow. Every raster was generated for this project; no external sprites.
"""
from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
import random, math
ROOT=Path(__file__).resolve().parents[1] / 'assets'
for x in ('characters','objects','terrain'): (ROOT/x).mkdir(parents=True,exist_ok=True)
R=random.Random(12871)

# Large, detailed walkable ground assembled from 32px pixel tiles.
W,H=2496,1664
im=Image.new('RGB',(W,H),(40,64,48)); d=ImageDraw.Draw(im)
for ty in range(0,H,32):
 for tx in range(0,W,32):
  r=random.Random(tx*2441+ty*337+19)
  dist=((tx+16-1250)/300)**2+((ty+16-812)/216)**2
  main_path=abs(ty+16-822)<49 or abs(tx+16-1250)<45
  side_path=(abs(ty-560)<26 and 600<tx<1900) or (abs(ty-1100)<25 and 430<tx<2100)
  road=dist<1 or main_path or side_path
  if road:
   base=r.choice([(77,74,61),(83,78,65),(89,82,67),(70,70,60)])
  else:
   base=r.choice([(40,65,47),(45,71,49),(36,59,44),(47,67,46),(52,71,49)])
  d.rectangle((tx,ty,tx+31,ty+31), fill=base)
  if road:
   for _ in range(r.randint(3,7)):
    x=tx+r.randint(1,29); y=ty+r.randint(2,29); w=r.randint(5,13); h=r.randint(3,8)
    dark=tuple(max(0,c-r.randint(10,17)) for c in base)
    d.rectangle((x,y,min(tx+31,x+w),min(ty+31,y+h)),fill=dark)
    d.line((x+1,y,x+w-1,y),fill=tuple(min(255,c+13) for c in base))
  else:
   for _ in range(r.randint(10,19)):
    x=tx+r.randint(1,30); y=ty+r.randint(1,30)
    c=r.choice([(53,82,53),(60,83,52),(31,55,42),(73,84,48),(69,72,51)])
    d.line((x,y,x+r.randint(-1,1),y-r.randint(2,5)),fill=c,width=1)
   if r.random()<.2:
    x=tx+r.randint(4,26); y=ty+r.randint(3,27)
    d.point((x,y),fill=(168,132,79)); d.point((x+1,y),fill=(129,85,87))
# Town square central slab, shrine footprint
for x,y in [(1151,690),(1300,698),(1430,706),(1170,932),(1420,928)]:
 d.rectangle((x,y,x+41,y+9),fill=(65,62,53));d.line((x+4,y+1,x+37,y+1),fill=(109,101,79),width=2)
# subtle track from northern woods
for k in range(55):
 x=1250+int(math.sin(k*.24)*9);y=70+k*12
 d.line((x-14,y,x+14,y),fill=(61,69,53))
im.save(ROOT/'terrain'/'karakuyu_ground.png',optimize=True)

# Standalone pixel art assets - hard edge pixel shading, original geometry.
def new(w,h): return Image.new('RGBA',(w,h),(0,0,0,0))
def build_house(kind,variant):
 r=random.Random(variant+190)
 w,h=144,134; im=new(w,h);d=ImageDraw.Draw(im)
 wall=[(105,94,77),(114,102,83),(91,90,80),(116,104,82),(101,83,72)][variant%5]
 roof=[(72,45,49),(57,63,66),(73,59,46),(61,47,53),(70,46,41)][variant%5]
 # heavy ground shadow and beams
 d.ellipse((16,116,136,131),fill=(14,24,22,112));d.polygon([(21,60),(121,60),(125,117),(18,117)],fill=(39,35,32))
 d.rectangle((24,61,118,113), fill=wall, outline=(48,47,43),width=2)
 for y in range(67,112,11):
  d.line((26,y,116,y),fill=(max(0,wall[0]-24),max(0,wall[1]-20),max(0,wall[2]-15)),width=1)
 for x in range(26,115,21):
  d.rectangle((x,62,x+3,112),fill=(66,53,44))
 # thick roof
 d.polygon([(9,66),(70,14),(135,67),(125,74),(70,37),(20,76)],fill=(35,32,35))
 d.polygon([(10,60),(70,12),(133,62),(124,66),(70,31),(19,68)],fill=roof)
 for yy in (32,42,52):
  for xx in range(34,106,13):
   if abs(xx-70)*.78+yy > 53:
    d.line((xx,yy,xx+7,yy+1),fill=(roof[0]+10,roof[1]+6,roof[2]+4),width=2)
 d.line((71,14,132,62),fill=(136,114,86),width=2)
 d.line((10,59,71,12),fill=(137,112,83),width=2)
 # central warm glowing window and door; vary placement
 d.rectangle((41,77,57,96),fill=(44,40,39));d.rectangle((44,80,54,92),fill=(218,163,78));d.line((49,80,49,92),fill=(80,50,36),width=2)
 d.rectangle((86,76,105,94),fill=(41,40,42));d.rectangle((89,79,101,91),fill=(192,141,73));d.line((95,79,95,91),fill=(69,47,35),width=2)
 d.rectangle((64,83,82,115),fill=(53,44,37));d.rectangle((67,87,79,115),fill=(84,56,42));d.ellipse((75,100,77,102),fill=(217,191,119))
 d.line((21,112,119,112),fill=(158,132,91),width=2)
 # chimney
 d.rectangle((101,18,113,42),fill=(61,57,54));d.rectangle((103,18,111,39),fill=(121,109,97));d.line((101,18,113,18),fill=(49,49,50),width=3)
 # dark timber plank door steps
 for y in (116,120,124):d.rectangle((59-(y-116),y,86+(y-116),y+3),fill=(87,78,65))
 return im
for i in range(5): build_house('cottage',i).save(ROOT/'objects'/f'house_{i}.png')

def tree(seed):
 r=random.Random(seed); im=new(74,100); d=ImageDraw.Draw(im)
 d.ellipse((13,88,63,98),fill=(13,24,23,80))
 d.rectangle((33,49,42,94),fill=(71,48,36));d.rectangle((34,53,36,92),fill=(120,81,47))
 c=r.choice([(36,72,56),(41,82,62),(53,77,57),(42,70,62),(52,82,58)])
 for cx,cy,rx,ry in [(29,56,21,20),(46,57,22,19),(38,41,29,23),(37,25,20,18)]:
  dark=tuple(max(0,k-20) for k in c)
  d.ellipse((cx-rx,cy-ry,cx+rx,cy+ry),fill=dark)
  for i in range(35):
   x=r.randrange(cx-rx+4,cx+rx-2);y=r.randrange(cy-ry+5,cy+ry-4)
   if ((x-cx)/rx)**2+((y-cy)/ry)**2 <.8:
    col=r.choice([c,tuple(min(255,k+15) for k in c),tuple(max(0,k-10) for k in c)])
    d.rectangle((x,y,x+r.randrange(2,7),y+r.randrange(2,5)),fill=col)
 for i in range(20):
  x=r.randint(18,55); y=r.randint(14,66)
  if im.getpixel((x,y))[3]>0: d.point((x,y),fill=(104,113,65))
 return im
for i in range(5):tree(i).save(ROOT/'objects'/f'tree_{i}.png')

def well():
 im=new(64,62); d=ImageDraw.Draw(im)
 d.ellipse((4,48,59,60),fill=(9,20,20,90))
 d.rectangle((15,26,50,48),fill=(82,81,70),outline=(39,46,47),width=2)
 d.ellipse((15,17,50,32),fill=(136,132,107),outline=(38,40,41),width=3)
 d.ellipse((22,21,43,30),fill=(19,48,57))
 for yy in (33,43):d.line((17,yy,49,yy),fill=(50,51,50))
 d.rectangle((12,8,16,27),fill=(89,60,41));d.rectangle((49,8,53,27),fill=(88,60,41))
 d.polygon([(10,12),(31,0),(55,12),(53,17),(31,7),(12,17)],fill=(86,48,45))
 d.line((31,8,31,24),fill=(160,137,83));d.rectangle((27,23,35,33),fill=(101,90,64))
 return im
well().save(ROOT/'objects'/'well.png')

def altar():
 im=new(90,84);d=ImageDraw.Draw(im)
 d.ellipse((8,67,86,79),fill=(11,20,22,96));d.polygon([(14,43),(74,43),(84,66),(6,66)],fill=(75,72,66))
 for i in range(6):
  x=13+i*11;d.line((x,49,x-3,61),fill=(121,110,91),width=2)
 d.rectangle((27,28,63,48),fill=(91,88,76),outline=(37,39,40),width=3)
 d.polygon([(35,27),(44,5),(53,27),(53,33),(35,33)],fill=(70,55,74))
 d.polygon([(43,10),(46,21),(43,28),(39,22)],fill=(217,148,76))
 d.rectangle((42,34,49,45),fill=(172,127,72))
 for x in (20,68):
  d.rectangle((x,24,x+3,43),fill=(85,76,60));d.ellipse((x-3,18,x+7,28),fill=(236,142,61))
 return im
altar().save(ROOT/'objects'/'altar.png')

def stage():
 im=new(125,71);d=ImageDraw.Draw(im)
 d.ellipse((4,54,120,68),fill=(10,20,21,100))
 d.polygon([(9,28),(117,28),(118,53),(10,53)],fill=(67,48,37))
 d.polygon([(8,27),(63,14),(119,28),(67,40)],fill=(132,95,61))
 for i in range(8):
  x=16+i*14;d.line((x,28,x+4,50),fill=(69,47,34),width=2)
 d.rectangle((50,25,75,48),fill=(75,54,40));d.rectangle((53,18,73,28),fill=(128,96,66))
 d.line((14,53,116,53),fill=(166,119,72),width=3)
 return im
stage().save(ROOT/'objects'/'stage.png')

def lantern():
 im=new(24,58);d=ImageDraw.Draw(im)
 d.ellipse((2,49,22,57),fill=(17,19,17,120))
 d.rectangle((10,15,13,53),fill=(80,73,59));d.rectangle((7,12,17,25),fill=(40,45,42))
 d.rectangle((9,15,15,23),fill=(248,178,82));d.polygon([(5,11),(12,5),(19,11)],fill=(71,69,61))
 d.rectangle((10,2,13,7),fill=(105,87,66))
 return im
lantern().save(ROOT/'objects'/'lantern.png')

# 4 directions x 4 animation frames (32x48 each) as a proper sprite sheet.
PALETTES=[('kurucu',(85,53,94),(180,155,124),(44,36,49)),('koylu_1',(91,83,61),(185,148,105),(64,50,42)),('koylu_2',(82,64,53),(198,159,118),(45,42,35)),('koylu_3',(62,85,76),(173,137,100),(59,44,36)),('koylu_4',(93,60,66),(199,162,128),(49,39,36)),('koylu_5',(71,73,92),(163,123,93),(80,57,44)),('koylu_6',(106,87,60),(191,161,119),(62,44,33))]
for name,coat,skin,hair in PALETTES:
 sheet=new(32*4,48*4)
 for row in range(4):
  for frame in range(4):
   img=new(32,48);d=ImageDraw.Draw(img)
   step=[0,2,0,-2][frame]
   # shadow
   d.ellipse((7,42,25,47),fill=(10,15,16,84))
   # boots with distinct moving legs
   d.rectangle((10,34,14,44+max(0,step)),fill=(36,33,31)); d.rectangle((18,34,22,44+max(0,-step)),fill=(42,36,32))
   d.rectangle((9+max(0,step//2),40+max(0,step),15+max(0,step//2),44+max(0,step)),fill=(29,28,28))
   d.rectangle((17+max(0,-step//2),40+max(0,-step),24+max(0,-step//2),44+max(0,-step)),fill=(34,31,29))
   # cape side shadow, tunic
   d.polygon([(9,17),(23,17),(26,38),(6,38)],fill=(max(0,coat[0]-22),max(0,coat[1]-20),max(0,coat[2]-19)))
   d.rectangle((10,19,22,36),fill=coat)
   d.line((16,20,16,35),fill=(min(255,coat[0]+27),min(255,coat[1]+22),min(255,coat[2]+18)),width=2)
   d.rectangle((9,28,23,30),fill=(58,44,35)); d.rectangle((15,28,18,31),fill=(183,145,77))
   # arms moving with frame
   d.rectangle((6,20+step//2,9,31+step//2),fill=coat)
   d.rectangle((23,20-step//2,26,31-step//2),fill=coat)
   d.rectangle((6,30+step//2,9,34+step//2),fill=skin);d.rectangle((23,30-step//2,26,34-step//2),fill=skin)
   # hair and face
   d.rectangle((11,8,21,21),fill=skin)
   d.rectangle((9,7,23,13),fill=hair)
   d.rectangle((9,10,11,17),fill=hair);d.rectangle((21,10,23,17),fill=hair)
   if row==0: # down
    d.point((14,16),fill=(35,31,34));d.point((19,16),fill=(35,31,34));d.line((15,19,18,19),fill=(98,66,54))
   elif row==1: # left
    d.rectangle((10,12,12,16),fill=skin);d.point((12,16),fill=(32,31,32))
   elif row==2: # right
    d.rectangle((20,12,22,16),fill=skin);d.point((19,16),fill=(32,31,32))
   else:
    d.rectangle((11,8,21,19),fill=hair)
    d.line((13,11,19,11),fill=(min(255,hair[0]+22),min(255,hair[1]+18),min(255,hair[2]+14)))
   if name=='kurucu':
    d.polygon([(9,12),(8,6),(16,2),(24,6),(23,12)],fill=(46,37,53))
    d.line((11,8,21,8),fill=(137,102,92))
   sheet.alpha_composite(img,(frame*32,row*48))
 sheet.save(ROOT/'characters'/f'{name}.png')

# Pixel light ramp for shrine/lantern PointLight2D
light=new(128,128); px=light.load()
for y in range(128):
 for x in range(128):
  dist=math.hypot(x-63.5,y-63.5)/63.5
  a=int(max(0,1-dist)**2*210)
  px[x,y]=(255,224,164,a)
light.save(ROOT/'terrain'/'light_glow.png')
print('Generated original pixel art:',len(list(ROOT.rglob('*.png'))),'PNGs; ground',W,H)
