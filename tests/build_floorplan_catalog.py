"""Rebuild the authored ready-home catalog from explicit room geometries."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
plans = {}
behaviors = {'bed':'bed','bookshelf':'bookshelf','divan':'seat','cushion':'seat','fireplace_unlit':'fireplace'}
sizes = {'bed':(128,88),'bookshelf':(88,86),'cabinet':(70,88),'table':(86,62),'divan':(125,66),'cushion':(42,30),'cauldron':(64,58),'herbs':(48,40),'mortar':(28,26),'fireplace_unlit':(110,90),'candle_unlit':(22,40),'rug':(160,84),'prayer_mat':(75,65),'rahle':(58,48),'mihrab':(95,100),'lantern':(25,42)}

def item(prefix, asset, x, y, **extra):
    w,h = sizes[asset]
    pack = 'dergah-kit' if asset in ['prayer_mat','rahle','mihrab','lantern'] else 'room-kit'
    solid = asset not in ['rug','prayer_mat','herbs','mortar','candle_unlit','lantern']
    result = dict(id=f'{prefix}_{asset}_{x}_{y}',asset=f'res://assets/packs/{pack}/{asset}.png',behavior=behaviors.get(asset,'decor'),x=x,y=y,width=w,height=h,angle=0,z=-1 if asset in ['rug','prayer_mat'] else 0,flip_x=False,flip_y=False,solid=solid,collision={'width':min(w*.65,65),'height':18})
    if asset in ['candle_unlit','lantern']:
        result['effect']={'kind':'candle','x':0,'y':-12,'scale':0.6,'enabled':True}
    result.update(extra)
    return result

def room(name, rect, floor='wood', wall='plaster'):
    return dict(id=name,rect=rect,floor=floor,wall=wall)

def furnish(prefix, r):
    x,y,w,h = r['rect']; name=r['id']; cx=x+w/2
    # Furniture hugs the room's north edge, leaving all doorway approaches open.
    p=prefix+'_'+name
    things=[]
    def add(asset,px,py,**kw): things.append(item(p,asset,round(px),round(py),**kw))
    if 'kitchen' in name:
        add('cauldron',x+48,y+48);add('table',x+w-68,y+48);add('mortar',x+w-68,y+38);add('herbs',x+48,y+h-35)
    elif 'store' in name:
        add('cabinet',x+48,y+55);add('cabinet',x+w-48,y+55);add('herbs',x+48,y+h-35)
    elif 'bed' in name:
        add('bed',x+80,y+55);add('cabinet',x+w-48,y+55);add('rug',cx,y+h-48,width=min(150,w-40),height=60)
    elif 'study' in name or 'library' in name:
        add('bookshelf',x+55,y+50);add('table',x+w-65,y+48);add('candle_unlit',x+w-65,y+38);add('cushion',x+w-65,y+100)
    elif 'prayer' in name:
        add('mihrab',cx,y+55);add('prayer_mat',cx-90,y+145);add('prayer_mat',cx+90,y+145);add('rahle',x+55,y+60)
    elif 'hall' in name or 'salon' in name or 'social' in name:
        if h<160:
            add('divan',x+90,y+45);add('rug',cx,y+75,width=min(220,w-50),height=70);add('candle_unlit',x+w-35,y+40)
            return things
        add('fireplace_unlit',cx,y+55)
        add('rug',cx,y+min(h*.52,190),width=min(240,w-50),height=min(120,h*.3))
        if w>=300:
            add('divan',x+76,y+h-65);add('table',x+76,y+h-130);add('candle_unlit',x+76,y+h-140)
        else:
            add('cushion',x+45,y+h-48);add('candle_unlit',x+w-28,y+50)
    else: # Dining room
        add('table',cx,y+60,width=110);add('cushion',cx-65,y+100);add('cushion',cx+65,y+100);add('candle_unlit',cx,y+50)
    return things

def floor(plan_id, rooms, connections=None, stairs=None, floor_id='ground', name='Zemin kat'):
    walls=[]; doors=[]
    # Each shared edge becomes a textured partition. Only named connections open.
    for i,a in enumerate(rooms):
        ax,ay,aw,ah=a['rect']
        for b in rooms[i+1:]:
            bx,by,bw,bh=b['rect']; edge=None
            if ax+aw==bx or bx+bw==ax:
                lo,hi=max(ay,by),min(ay+ah,by+bh)
                if hi>lo: edge=('v',max(ax,bx),lo,hi)
            elif ay+ah==by or by+bh==ay:
                lo,hi=max(ax,bx),min(ax+aw,bx+bw)
                if hi>lo: edge=('h',max(ay,by),lo,hi)
            if not edge: continue
            orient,c,lo,hi=edge
            linked=connections is None or frozenset([a['id'],b['id']]) in [frozenset(pair) for pair in connections]
            def rect(start,length): return [c-5,start,10,length] if orient=='v' else [start,c-5,length,10]
            if linked:
                mid=(lo+hi)/2; gap=min(88,hi-lo-30)
                walls.extend([rect(lo,mid-gap/2-lo),rect(mid+gap/2,hi-mid-gap/2)])
                doors.append(dict(id=f"{a['id']}_{b['id']}",rect=rect(mid-gap/2,gap)))
            else: walls.append(rect(lo,hi-lo))
    items=[obj for r in rooms for obj in furnish(plan_id+'_'+floor_id,r)]
    return dict(id=floor_id,name=name,rooms=rooms,walls=walls,doors=doors,stairs=stairs or [],items=items)

def add(key,name,rooms,connections=None):
    plans[key]={'name':name,'floors':[floor(key,rooms,connections)]}

add('rich_1','Şömineli konak',[
    room('hall',[470,190,340,410],'parquet','wall'),room('kitchen',[180,190,290,200],'limestone','stonewall'),room('store',[810,190,290,200],'planks','stonewall'),room('bedroom',[180,390,290,210],'wood','plaster'),room('study',[810,390,290,210],'parquet','wall')],
    [('hall',v) for v in ['kitchen','store','bedroom','study']])
add('rich_2','Galerili konak',[
    room('hall',[180,370,920,100],'parquet','wall'),room('bedroom',[180,190,310,180]),room('study',[490,190,300,180],'parquet','wall'),room('kitchen',[790,190,310,180],'limestone','plaster'),room('salon',[180,470,500,130],'parquet','wall'),room('dining',[680,470,420,130],'limestone','stonewall')],
    [('hall',v) for v in ['bedroom','study','kitchen','salon','dining']])
add('rich_3','Kütüphaneli konak',[
    room('salon',[180,190,400,410],'parquet','wall'),room('hall',[580,190,160,410],'limestone','stonewall'),room('library',[740,190,360,140],'wood','wall'),room('kitchen',[740,330,360,130],'limestone','plaster'),room('bedroom',[740,460,360,140],'planks','plaster')],
    [('hall',v) for v in ['salon','library','kitchen','bedroom']])
add('rich_4','Geniş salonlu konak',[
    room('salon',[180,410,920,190],'parquet','wall'),room('bedroom',[180,190,300,220],'wood','plaster'),room('study',[480,190,320,220],'planks','wall'),room('kitchen',[800,190,300,220],'limestone','stonewall')],
    [('salon',v) for v in ['bedroom','study','kitchen']])
add('rich_5','Yan sofalı konak',[
    room('hall',[750,190,350,410],'parquet','stonewall'),room('bedroom',[180,190,285,205],'planks','plaster'),room('study',[465,190,285,205],'wood','wall'),room('kitchen',[180,395,285,205],'limestone','stonewall'),room('dining',[465,395,285,205],'parquet','plaster')])
add('normal_1','İki odalı köy evi',[
    room('bedroom',[180,190,330,410],'planks','plaster'),room('hall',[510,190,590,410],'wood','plaster')])
add('normal_2','Üç odalı aile evi',[
    room('bedroom',[180,190,400,205],'wood','plaster'),room('kitchen',[180,395,400,205],'limestone','stonewall'),room('hall',[580,190,520,410],'planks','plaster')], [('hall','bedroom'),('hall','kitchen')])
add('normal_3','Ön sofalı taş ev',[
    room('hall',[180,420,920,180],'limestone','stonewall'),room('bedroom',[180,190,460,230],'wood','plaster'),room('kitchen',[640,190,460,230],'limestone','stonewall')], [('hall','bedroom'),('hall','kitchen')])
down=[room('social',[180,190,400,410],'wood','stonewall'),room('hall',[580,190,160,410],'limestone','stonewall'),room('prayer',[740,190,360,410],'parquet','plaster')]
up=[room('bedroom',[180,190,400,410],'planks','plaster'),room('hall',[580,190,160,410],'wood','stonewall'),room('study',[740,190,360,410],'parquet','plaster')]
plans['dergah_2floor']={'name':'İki katlı dergâh','floors':[
    floor('dergah_2floor',down,stairs=[dict(id='up',rect=[600,290,110,70],target=1)]),
    floor('dergah_2floor',up,stairs=[dict(id='down',rect=[600,290,110,70],target=0)],floor_id='upper',name='Üst kat · yaşam ve çalışma')]}

# Upstairs is a furnished residence, with a reading corner and bedside table.
upper=plans['dergah_2floor']['floors'][1]
for obj in upper['items']:
    if '_bedroom_rug_' in obj['id']:
        obj.update(x=380,y=450,width=260,height=170)
upper['items'].extend([
    item('dergah_2floor_upper_bedroom','table',385,250),
    item('dergah_2floor_upper_bedroom','candle_unlit',385,238),
    item('dergah_2floor_upper_bedroom','divan',290,520),
    item('dergah_2floor_upper_study','rug',930,425,width=250,height=140),
    item('dergah_2floor_upper_study','bookshelf',795,500),
    item('dergah_2floor_upper_study','divan',1000,520),
    item('dergah_2floor_upper_study','lantern',1040,460),
])

# Narrow circulation galleries are intentionally empty, preserving stair access.
for key,plan in plans.items():
    for f in plan['floors']:
        narrow=[r['id'] for r in f['rooms'] if r['id']=='hall' and (r['rect'][2]<200 or r['rect'][3]<140)]
        f['items']=[v for v in f['items'] if not any(f"_{r}_" in v['id'] for r in narrow)]

catalog=json.loads((ROOT/'content/living/ready_buildings.json').read_text(encoding='utf-8'))
for key,plan in plans.items():
    first=plan['floors'][0]
    exterior='res://assets/packs/dergah-kit/exterior.png' if key=='dergah_2floor' else 'res://assets/visual/buildings/'+('merchant' if key.startswith('rich') else 'cottage')+'.png'
    catalog['presets'][key]=dict(name=plan['name'],asset=exterior,service='house',building_kind='dergah' if key=='dergah_2floor' else 'house',floor=first['rooms'][0]['floor'],wall=first['rooms'][0]['wall'],floorplan=key,items=first['items'])
(ROOT/'content/living/floorplans.json').write_text(json.dumps({'schema_version':1,'plans':plans},ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
(ROOT/'content/living/ready_buildings.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
