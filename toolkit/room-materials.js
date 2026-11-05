(()=>{'use strict';
 let doc=null,roomId=()=>'',redraw=()=>{},ready,shown='',busy=false;
 const dirty=new Set(),surfaces=new Map(),images=new Map(),names=new Map(),get=id=>document.getElementById(id);
 const url=ref=>ref.png?'data:image/png;base64,'+ref.png:'/'+ref.path.slice(6).split('/').map(encodeURIComponent).join('/');
 function picture(ref){const key=url(ref);if(!images.has(key)){const im=new Image();im.onload=redraw;im.src=key;images.set(key,im);}return images.get(key);}
 const message=text=>get('surface-status').textContent=text;
 function controls(){
  if(!doc)return;shown=roomId();
  for(const slot of ['floor','wall']){
   const select=get('surface-'+slot),settings=doc.rooms[shown]?.[slot];select.replaceChildren(new Option('Mevcut oda görünümü',''));
   for(const [id,entry] of Object.entries(doc.library)){select.add(new Option(names.get(id)||entry.source||id,id));}
   select.value=settings?.material||'';get(slot+'-tile').value=settings?.tile||160;get(slot+'-tint').value=settings?.tint||'#ffffff';
   let gallery=get(slot+'-gallery');if(!gallery){gallery=document.createElement('div');gallery.id=slot+'-gallery';gallery.style.cssText='display:flex;gap:6px;overflow:auto;max-width:440px;padding:6px';select.parentElement.append(gallery);}gallery.replaceChildren();
   for(const [id,entry] of Object.entries(doc.library)){const button=document.createElement('button'),image=document.createElement('img');button.type='button';button.title=names.get(id)||entry.source||id;image.src=url(entry.maps.color);image.width=64;image.height=64;image.loading='lazy';button.append(image);button.onclick=()=>{select.value=id;change(slot);};gallery.append(button);}
   thumbnail(slot);
  }
 }
 function thumbnail(slot){const settings=doc.rooms[roomId()]?.[slot],entry=doc.library[settings?.material],im=get(slot+'-thumb');im.hidden=!entry;if(entry)im.src=url(entry.maps.color);}
 function change(slot){
  if(!doc||busy)return;
  const id=get('surface-'+slot).value,tile=Number(get(slot+'-tile').value);
  if(!Number.isFinite(tile)||tile<16||tile>1024)return message('Doku boyutu 16–1024 arasında olmalı.');
  doc.rooms[roomId()]??={};
  if(id)doc.rooms[roomId()][slot]={material:id,tile,angle:0,wetness:0,parallax:0,tint:get(slot+'-tint').value};
  else delete doc.rooms[roomId()][slot];
  dirty.add(roomId());thumbnail(slot);redraw();message('Önizleme · KAYDET veya OYUNDA DENE ile projeye uygulanır.');
 }
 async function scan(){
  if(busy)return;busy=true;get('surface-scan').disabled=true;message('ZIP paketleri taranıyor…');
  try{const result=await StudioSave.scanMaterials();for(const entry of result.entries){doc.library[entry.id]={maps:entry.maps,source:entry.source};names.set(entry.id,entry.name);}
   controls();redraw();message(result.entries.length+' ZIP bulundu. '+(result.entries.length?'':'PNG malzeme ZIP’lerini assets klasörüne koy. ')+result.errors.map(e=>e.source+': '+e.error).join('\n'));
  }catch(e){message(e.message);}finally{busy=false;get('surface-scan').disabled=false;}
 }
 function init(currentRoom,draw){
  roomId=currentRoom;redraw=draw;
  const panel=document.createElement('fieldset');panel.style.cssText='margin:12px 0;padding:12px;border:1px solid #806647';
  panel.innerHTML='<legend>ZEMİN / DUVAR · Malzeme paketleri</legend><button id="surface-scan" type="button">ZIP klasörünü yeniden tara</button><p>assets/ altındaki PNG malzeme ZIP’leri otomatik okunur. En fazla 4K / 48 MB. Seçim kaydetmeden odada önizlenir.</p>'+['floor','wall'].map(slot=>'<div style="display:inline-block;margin:8px;vertical-align:top"><strong>'+(slot==='floor'?'Zemin':'Duvar')+'</strong><br><img id="'+slot+'-thumb" width="96" height="96" style="object-fit:cover" hidden><select id="surface-'+slot+'"></select><label>Doku boyutu <input id="'+slot+'-tile" type="number" min="16" max="1024" value="160"></label><label>Renk tonu <input id="'+slot+'-tint" type="color" value="#ffffff"></label></div>').join('')+'<pre id="surface-status"></pre>';
  const details=document.createElement('details');details.innerHTML='<summary>Zemin / duvar malzemelerini düzenle</summary>';details.append(panel);get('canvas').parentElement.insertBefore(details,get('canvas'));
  for(const slot of ['floor','wall'])for(const id of ['surface-'+slot,slot+'-tile',slot+'-tint'])get(id).onchange=()=>change(slot);
  get('surface-scan').onclick=scan;
  ready=StudioSave.load('materials').then(data=>{doc=data;controls();redraw();return scan();}).catch(e=>{message('Malzemeler yüklenemedi: '+e.message+' · Toolkit sunucusunu yeniden başlat.');});
  window.addEventListener('beforeunload',event=>{if(dirty.size){event.preventDefault();event.returnValue='';}});
 }
 function draw(ctx,floorPlan=null){
  if(!doc)return;if(shown!==roomId())controls();
  const areas=floorPlan?(floorPlan.rooms||[]).filter(r=>!r.outdoor).map(r=>['floor',r.rect]):[['floor',[185,171,910,424]],['wall',[155,83,970,82]]];
  for(const [slot,area] of areas){
   const settings=doc.rooms[roomId()]?.[slot],entry=doc.library[settings?.material];if(!entry)continue;
   const im=picture(entry.maps.color);if(!im.complete||!im.naturalWidth)continue;
   const signature=JSON.stringify([slot,settings,area,floorPlan?.stairs]);let layer=surfaces.get(signature);if(!layer){
   layer=document.createElement('canvas');layer.width=area[2];layer.height=area[3];const c=layer.getContext('2d');
   const pattern=c.createPattern(im,'repeat');pattern.setTransform(new DOMMatrix().rotate(-(settings.angle||0)).scale(settings.tile/im.naturalWidth,settings.tile/im.naturalHeight));c.fillStyle=pattern;c.fillRect(0,0,layer.width,layer.height);
   c.globalCompositeOperation='multiply';c.fillStyle=settings.tint||'#ffffff';c.fillRect(0,0,layer.width,layer.height);if(slot==='wall'){c.globalCompositeOperation='destination-out';for(const [x,y,w,h] of [[423,91,86,76],[713,91,86,76]])c.clearRect(x-area[0],y-area[1],w,h);}
   if(surfaces.size>8)surfaces.clear();surfaces.set(signature,layer);}
   ctx.save();ctx.beginPath();ctx.rect(area[0],area[1],area[2],area[3]);
   for(const stair of floorPlan?.stairs||[]){if(!stair.baked)continue;const [x,y,w,h]=stair.rect;const cut=stair.cutout||[x-8,y-90,w+16,h+98];ctx.rect(...cut);}
   ctx.clip('evenodd');ctx.drawImage(layer,area[0],area[1]);ctx.restore();
  }
 }
 async function save(room){
  await ready;if(!doc)throw Error('Malzemeler yüklenmedi; toolkit sunucusunu yeniden başlat.');if(!dirty.has(room))return;
  const snapshot=structuredClone(doc),refs=new Set(Object.values(snapshot.rooms[room]||{}).map(s=>s.material));
  snapshot.rooms={[room]:snapshot.rooms[room]||{}};snapshot.library=Object.fromEntries([...refs].map(id=>[id,snapshot.library[id]]));
  const before=JSON.stringify(doc.rooms[room]);await StudioSave.save('materials',snapshot,room);
  if(JSON.stringify(doc.rooms[room])!==before)throw Error('Kayıt sırasında malzeme değişti. Yeniden KAYDET.');
  dirty.delete(room);
 }
 window.RoomMaterials={init,draw,save};
})();
