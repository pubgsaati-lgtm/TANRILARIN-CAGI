(()=>{'use strict';const get=id=>document.getElementById(id),canvas=get('map-canvas'),ctx=canvas.getContext('2d'),history=new StudioModel.History({});let selected='',drag=null,preview=false,serial=Date.now(),dirty=false,selectedAsset='',assetEntries=[],paintDrag=null,housingDrag=null;const images=new Map(),region=()=>get('map-region').value;let nativeBuildings=[],buildingAnchors={},readyCatalog=null,mapLoaded=false,nativeLoaded=false;
// Preview dimensions only: never change authored dimensions or runtime world scale.
function mapDisplayItem(item){
 if(item.kind!=='building'||!Number.isInteger(item.model_3d))return item;
 const scale=Number.isFinite(item.scale_3d)?item.scale_3d:1;
 return {...item,width:item.width*scale,height:item.height*scale};
}
const modelPreview=id=>'res://assets/packs/village-3d-previews/'+String(id+1).padStart(2,'0')+'.png';
for(let i=0;i<16;i++)get('map-3d-model').add(new Option('Ev '+(i+1)+' · house_'+String(i+1).padStart(2,'0'),String(i)));
function show3dPreview(){get('map-3d-preview').src=modelPreview(Number(get('map-3d-model').value)).replace('res://','/');}
get('map-3d-model').onchange=show3dPreview;show3dPreview();
get('map-3d-place').onclick=()=>{selected='';get('map-tool').value='building3d';get('map-collision-tool').value='off';preview=false;get('map-tool').onchange();get('map-status').textContent='3D ev: haritaya tıkla, ardından KAYDET ve oyunu yeniden aç.';};
get('map-3d-apply').onclick=()=>{
 const chosen=items().find(v=>v.key===selected),model=Number(get('map-3d-model').value),scale=Number(get('map-3d-scale').value);
 if(!chosen||chosen.kind!=='building'||!selected.startsWith('extra.')||!Number.isInteger(model)||model<0||model>15||!Number.isFinite(scale)||scale<0.5||scale>2)return;
 mutate(doc=>Object.assign(doc.maplayout.regions[region()].find(v=>v.id===chosen.id),{model_3d:model,scale_3d:scale,asset:modelPreview(model)}));
};
const palettes={door:[],building:['house_0','house_1','house_2','house_3','house_4'],prop:['well','lantern'],vegetation:['tree_0','tree_1','tree_2','tree_3','tree_4'],road:['earth'],spawn:['player','visitor']};
const painterlyStyles=['cottage','farm','cottage','merchant','farm'];
function nativeItem(v){const saved=history.data.maplayout?.native_positions?.[region()]?.[v.id],key='native.'+v.id,override=history.data.maplayout?.visual_overrides?.[region()]?.[key];return {...v,kind:'native',key,x:Array.isArray(saved)?saved[0]:v.x,y:Array.isArray(saved)?saved[1]:v.y,asset:override?.asset||'res://assets/visual/buildings/'+v.visual+'.png',overrideAsset:override?.asset||'',width:144,height:160,angle:0};}
function drawNativeSprite(item){
 if(item.overrideAsset){
  const pic=image(item.overrideAsset);
  if(item.overrideAsset.includes("/anatolian-houses/"))ctx.filter="saturate(62%) brightness(72%)";
  if(pic.complete&&pic.naturalWidth)ctx.drawImage(pic,-item.width/2,-item.height,item.width,item.height);
  return true;
 }
 const visual=item.kind==='home'?painterlyStyles[Number(item.style)%5]:item.visual;
 const anchor=buildingAnchors[visual];if(!anchor)return false;
 const asset='res://assets/visual/buildings/'+visual+'.png',pic=image(asset);
 if(!pic.complete||!pic.naturalWidth)return true;
 const scale=Math.min(162/anchor.size[0],180/anchor.size[1]);
 ctx.drawImage(pic,-anchor.door[0]*scale,-anchor.door[1]*scale,pic.naturalWidth*scale,pic.naturalHeight*scale);
 return true;
}
function editableBuilding(item){return !!item&&(item.kind==='decor'&&MapModel.movableDecor(item.key)||item.kind==='home'||item.kind==='native'||String(item.key||'').startsWith('extra.')&&!['door','spawn'].includes(item.kind));}
function housePlacementBlocked(item,x,y){
 if(!item||!['home','native'].includes(item.kind))return false;
 if((x>=325&&x<=2275&&y>=755&&y<=870)||(x>=1160&&x<=1330&&y>=125&&y<=1575))return true;
 return items().some(other=>other.key!==item.key&&['home','native','building'].includes(other.kind)&&Math.hypot(x-other.x,y-other.y)<125);
}
function roomFor(item){
 if(item?.id==='founder'&&item.kind==='native')return region()+'.founder_home';
 if(!item)return '';
 if(item.kind==='home')return region()+'.home_'+item.id;
 if(item.kind==='native')return item.room_id?region()+'.'+item.room_id:'';
 if(item.kind==='door')return region()+'.toolkit_'+item.building_id;
 if(item.kind==='building'&&['house','shop','worship','inn'].includes(item.service))return region()+'.toolkit_'+item.id;
 return '';
}
const homes={karakuyu:[[550,722],[752,711],[958,711],[1665,742],[1880,832],[518,1392],[757,1422],[1004,1430],[1760,1425],[2015,1432]],sile:[[630,820],[840,820],[1060,720],[1640,920],[1830,1320],[970,1320]]};
// Non-save world props (source: World.gd) are inventoried alongside map objects.
// An editable visual is not a permission to delete a real home or collision.
let worldDecor=[];
fetch('/content/living/world-decor.json',{cache:'no-store'}).then(r=>{if(!r.ok)throw Error('Dekor kataloğu yüklenemedi');return r.json();}).then(data=>{worldDecor=data.regions||{};sync();}).catch(e=>get('map-status').textContent=e.message);
get('map-layers').onchange=()=>draw();
function visibleItem(item){return (!['zone','housing'].includes(item.kind)||get('map-show-zones').checked)&&(!item.hidden||get('map-show-hidden').checked)&&(!['tree','plant','shrub'].includes(item.type)||get('map-show-nature').checked);}
function items(){
 const doc=history.data,r=region(),result=[],visuals=doc.maplayout?.visual_overrides?.[r]||{};
 for(const [i,point] of homes[r].entries()){
  const v=doc.world?.regions[r]?.homes.find(v=>v.id===i)||{id:i,x:point[0],y:point[1],style:(i+(r==='sile'?2:0))%5};
  const saved=doc.maplayout?.home_positions?.[r]?.[String(i)],key='home.'+i,override=visuals[key];
  result.push({...v,x:Array.isArray(saved)?saved[0]:v.x,y:Array.isArray(saved)?saved[1]:v.y,key,kind:'home',width:144,height:160,asset:override?.asset||'res://assets/objects/house_'+v.style+'.png',overrideAsset:override?.asset||''});
 }
 for(const v of doc.world?.regions[r]?.npcs||[])result.push({...v,key:'npc.'+v.id,kind:'npc',width:24,height:36});
 for(const [id,v]of Object.entries(doc.zones?.regions[r]||{}).filter(([id])=>!['worship','meeting'].includes(id)))result.push({...v,id,key:'zone.'+id,kind:'zone'});
 for(const v of doc.maplayout?.regions[r]||[])result.push({...v,key:'extra.'+v.id});
 for(const [i,v] of (doc.maplayout?.housing_zones?.[r]||[]).entries())result.push({...v,key:'housing.'+v.id,kind:'housing',name:(v.purpose==='social'?'Sohbet alanı ':'Konut alanı ')+(i+1)});
 for(const native of nativeBuildings)result.push(nativeItem(native));
 if(r==='karakuyu')result.push(nativeItem({id:'founder',name:'EVİN · Baba yadigârı',x:1518,y:1163,visual:'cottage'}));
 for(const decor of worldDecor[r]||[]){if(r!=='karakuyu'&&['decor.watermill','decor.bench.0','decor.bench.1'].includes(decor.key))continue;const override=visuals[decor.key]||{};result.push({...decor,x:override.x??decor.x,y:override.y??decor.y,kind:'decor',asset:override.asset||decor.asset,overrideAsset:override.asset||'',hidden:override.hidden===true});}
 return result;
}
function mutate(action){dirty=true;history.change(action);publish();}
function publish(){ToolkitEditor.setDocuments(history.data);sync();}
function readyOwners(){return typeof BuildingPresets==='undefined'?history.data.world?.regions?.[region()]?.npcs||[]:BuildingPresets.owners(region(),history.data.world?.regions?.[region()]?.npcs||[]);}
function sync(){
const ownerSelect=get('map-ready-owner'),previousOwner=ownerSelect.value;
ownerSelect.replaceChildren();
for(const npc of readyOwners())ownerSelect.add(new Option((npc.name||'NPC')+' · '+npc.id,String(npc.id)));
if(Array.from(ownerSelect.options).some(option=>option.value===previousOwner))ownerSelect.value=previousOwner;
const chosenPreset=(readyCatalog?.presets||readyCatalog||{})[get('map-ready-preset').value];
ownerSelect.disabled=chosenPreset?.service!=='shop';
if(chosenPreset?.service!=='shop'){
 ownerSelect.replaceChildren(new Option(['dergah','dergah_2floor'].includes(get('map-ready-preset').value)?'Oyuncu / Kurucu':'Bu paket için NPC sahibi seçilmez',''));
}
get('map-ready-add').disabled=!readyCatalog||!mapLoaded||!nativeLoaded;
const list=items();get('map-selection').replaceChildren(new Option('Seçim yok',''));for(const item of list)get('map-selection').add(new Option(item.kind==='housing'?item.name:item.kind==='native'?'Oyun binası · '+item.name+' ('+item.x+', '+item.y+')':item.kind==='home'?'NPC evi '+(Number(item.id)+1)+' ('+item.x+', '+item.y+')':item.kind+' · '+(item.name||item.id),item.key));get('map-selection').value=selected;const item=list.find(v=>v.key===selected);get('map-3d-apply').disabled=!item||item.kind!=='building'||!selected.startsWith('extra.');if(Number.isInteger(item?.model_3d)){get('map-3d-model').value=String(item.model_3d);get('map-3d-scale').value=item.scale_3d??1;show3dPreview();}for(const field of ['width','height','angle']){get('map-'+field).value=item?.[field]|| (field==='angle'?0:100);get('map-'+field).disabled=!item||(!selected.startsWith('extra.')&&!selected.startsWith('housing.'))||(selected.startsWith('housing.')&&field==='angle');}get('map-roads').value=history.data.maplayout?.road_mode?.[region()]||'legacy';
get('map-collision-custom').disabled=!item||!selected.startsWith('extra.')||!['building','prop','vegetation'].includes(item?.kind);
get('map-collision-custom').checked=Boolean(item?.collision_custom);
get('map-solid').checked=Boolean(item?.solid);get('map-solid').disabled=!item||!selected.startsWith('extra.')||Boolean(item?.kind==='building'&&['house','shop','worship','inn'].includes(item?.service));
const houses=list.filter(x=>x.kind==='building'&&['house','shop','worship','inn'].includes(x.service)&&x.key.startsWith('extra.'));
const previouslyLinked=get('map-door-building').value;
get('map-door-building').replaceChildren();
for(const house of houses)get('map-door-building').add(new Option((house.name||house.id)+' · '+house.id,house.id));
const linked=item?.kind==='door'?item.building_id:item?.kind==='building'&&['house','shop','worship','inn'].includes(item.service)?item.id:previouslyLinked;
if(houses.some(h=>h.id===linked))get('map-door-building').value=linked;
const roomId=item?.kind==='home'?region()+'.home_'+item.id:item?.kind==='native'&&item.room_id?region()+'.'+item.room_id:region()+'.toolkit_'+(item?.kind==='door'?item.building_id:item?.kind==='building'?item.id:get('map-door-building').value);
const canEditRoom=Boolean(item?.kind==='home'||(item?.kind==='native'&&item.room_id)||(item?.kind==='door')||(item?.kind==='building'&&['house','shop','worship','inn'].includes(item.service)));
get('map-open-room').hidden=!canEditRoom;
get('map-open-room').href='interiors.html?room='+encodeURIComponent(roomId);
const allRooms=list.filter(x=>roomFor(x));
const picker=get('map-all-rooms'),previous=picker.value;
picker.replaceChildren();
for(const entry of allRooms)picker.add(new Option((entry.kind==='native'?'Orijinal ':entry.kind==='home'?'NPC evi ':'Toolkit ')+(entry.name||entry.id)+' · '+roomFor(entry),roomFor(entry)));
const activeRoom=roomFor(item)|| (allRooms.some(x=>roomFor(x)===previous)?previous:roomFor(allRooms[0]));
picker.value=activeRoom;
get('map-open-any-room').href='interiors.html?room='+encodeURIComponent(activeRoom||'karakuyu.founder_home');
get('map-open-any-room').hidden=!activeRoom;
if(item?.kind==='housing')get('map-living-purpose').value=item.purpose||'housing';
const movable=editableBuilding(item);
for(const field of ['x','y']){get('map-'+field).disabled=!movable;get('map-'+field).value=item?.[field]??'';}
get('map-reset-building').disabled=!item||!['native','home'].includes(item.kind);
const actualHouse=Boolean(item&&item.kind==='building'&&selected.startsWith('extra.'));
get('map-service').disabled=!actualHouse;get('map-service').value=actualHouse?(item.service||'decor'):'decor';
get('map-name').disabled=!actualHouse;get('map-name').value=actualHouse?(item.name||'Yeni köy evi'):'Yeni köy evi';
get('map-price').disabled=!actualHouse;get('map-price').value=actualHouse?(item.price||25):25;
get('map-shop-kind').disabled=!actualHouse||item?.service!=='shop';get('map-shop-kind').value=actualHouse?(item.shop_kind||'greengrocer'):'greengrocer';
get('map-staff-capacity').disabled=!actualHouse||item?.service!=='shop';get('map-staff-capacity').value=actualHouse?(item.staff_capacity??0):0;
get('map-owner-id').disabled=!actualHouse||item?.service!=='shop';get('map-owner-id').value=actualHouse?(item.owner_id??0):0;get('map-undo').disabled=!history.past.length;get('map-redo').disabled=!history.future.length;get('map-status').textContent=preview?'Önizleme: seçim ve ızgara gizli. Tekrar tıklayarak düzenle.':`${list.length} nesne · Sürükle / Delete · Ctrl+Z / Ctrl+Y · Paket indirilene kadar bu sekmede.`;
get('map-native-count').textContent=nativeBuildings.length+' orijinal bina · '+homes[region()].length+' NPC evi · '+worldDecor.length+' yerleşik dekor · harita ve save kayıtları korunur';
get('map-open-native-han').href='interiors.html?room='+encodeURIComponent(region()+'.native_han');
const visualId=item?.kind==='native'||item?.kind==='home'||item?.kind==='decor'?item.key:'';
const overrides=history.data.maplayout?.visual_overrides?.[region()]||{};
const supported=!!visualId&&!item?.locked;
const userAsset=Boolean(selectedAsset);
get('map-replace-asset').disabled=!item||(!supported&&!(selected.startsWith('extra.')&&['building','prop','vegetation'].includes(item.kind)));
get('map-reset-visual').disabled=!supported||!overrides[visualId];
get('map-toggle-visibility').disabled=!MapModel.safeHide(visualId);
get('map-toggle-visibility').textContent=item?.hidden?'DEKORU GERİ GETİR':'DEKORU KALDIR';
get('map-visual-info').textContent=!item?'Haritadaki nesneyi veya seçim listesini kullan.':item.kind==='housing'?'Living imar alanı · görsel değiştirilmez.':item.kind==='native'?'Orijinal dünya binası · tapu/oda korunur · yalnız PNG değiştirilebilir.':item.kind==='home'?'Orijinal NPC evi · hane ve ev tapusu korunur · yalnız PNG değiştirilebilir.':item.kind==='decor'?'World.gd yerleşik dekor · kaynak: '+item.key+(item.locked?' · oyun için korumalı':' · PNG değiştirilebilir'):selected.startsWith('extra.')?'Toolkit harita nesnesi · PNG değiştirmek kapıyı veya mevcut mülkü silmez.':'Kaynağı oyun / temel bölge · değiştirilemez.';
const livingCount=(history.data.maplayout?.housing_zones?.[region()]||[]).length,active=get('map-tool').value==='housing';
get('map-living-draw').textContent=active?'✓ LIVING ÇİZİMİ AÇIK':'▣ LIVING BÖLGESİ ÇİZ';
get('map-living-help').textContent=active?'Haritada basılı tutup sürükle: Living '+(livingCount+1)+' çiziyorsun. En az 200×200 çiz; ardından KAYDET.':'Living: '+livingCount+' bölge · Basılı tut-sürükle ile çiz, Seç / taşı ile düzenle.';
for(const key of ['width','height'])get('map-'+key).max=selected.startsWith('housing.')?'1000':'800';draw();}
function image(asset){if(!images.has(asset)){const img=new Image();img.onload=draw;img.onerror=()=>{get('map-status').textContent='PNG bulunamadı: '+asset;};img.src='/'+asset.slice(6).split('/').map(encodeURIComponent).join('/');images.set(asset,img);}return images.get(asset);}
function renderAssetLibrary(){
 const query=get('map-asset-query').value.trim().toLocaleLowerCase('tr-TR');
 const container=get('map-assets');container.replaceChildren();
 for(const item of assetEntries.filter(entry=>entry.name.toLocaleLowerCase('tr-TR').includes(query)).slice(0,450)){
  const button=document.createElement('button'),thumbnail=document.createElement('img');
  thumbnail.loading='lazy';thumbnail.src=item.url;thumbnail.alt=item.name;button.title=item.path;button.type='button';
  button.className=item.path===selectedAsset?'selected':'';
  const caption=document.createElement('span');caption.textContent=item.name.split('/').pop();
  button.append(thumbnail,caption);
  button.onclick=()=>{
    selectedAsset=item.path;
    get('map-assets-help').textContent='Seçilen PNG: '+item.path+' — ardından haritaya tıkla. Bina veya eşya araçlarından birini seç.';
    renderAssetLibrary();
  };
  container.append(button);
 }
 get('map-asset-count').textContent=assetEntries.length+' PNG · filtre: '+assetEntries.filter(entry=>entry.name.toLocaleLowerCase('tr-TR').includes(query)).length;
}
async function refreshAssetLibrary(){
 try{
  const response=await fetch('/asset-index',{cache:'no-store'});
  if(!response.ok)throw Error('Asset sunucusu bulunamadı');
  const data=await response.json();
  if(!Array.isArray(data))throw Error('Asset index geçersiz');
  assetEntries=data.filter(x=>x&&typeof x.path==='string'&&x.path.startsWith('res://assets/')&&x.path.endsWith('.png')&&typeof x.url==='string');
  assetEntries.sort((a,b)=>a.name.localeCompare(b.name,'tr'));
  renderAssetLibrary();
 }catch(error){
  get('map-asset-count').textContent='PNG taranamadı';
  get('map-assets-help').textContent='Toolkiti Node sunucusundan aç: node tools/asset-studio.cjs, ardından http://127.0.0.1:8765/toolkit/bridge.html';
 }
}
function draw(){ctx.setTransform(.5,0,0,.5,0,0);ctx.fillStyle='#405344';ctx.fillRect(0,0,2496,1664);if(get('map-roads').value!=='custom'){ctx.fillStyle='#8a7954';ctx.fillRect(400,780,1800,65);ctx.fillRect(1200,200,85,1300);}if(!preview&&Number(get('map-grid').value)){const step=Number(get('map-grid').value);ctx.strokeStyle='#ffffff0c';ctx.lineWidth=1;ctx.beginPath();for(let x=0;x<2496;x+=step){ctx.moveTo(x,0);ctx.lineTo(x,1664);}for(let y=0;y<1664;y+=step){ctx.moveTo(0,y);ctx.lineTo(2496,y);}ctx.stroke();}for(const item of items().map(mapDisplayItem).sort((a,b)=>(['zone','housing'].includes(a.kind)?-1:0)-(['zone','housing'].includes(b.kind)?-1:0)||a.y-b.y)){if(!visibleItem(item)||preview&&item.hidden)continue;if(item.kind==='housing'){ctx.fillStyle='rgba(142,224,206,0.055)';ctx.fillRect(item.x,item.y,item.width,item.height);ctx.strokeStyle=!preview&&item.key===selected?'#fff1a0':'#8ee0ce';ctx.lineWidth=!preview&&item.key===selected?4:2;ctx.strokeRect(item.x,item.y,item.width,item.height);ctx.fillStyle='#e1f3df';ctx.font='22px Source,sans-serif';ctx.fillText(item.name||'Living',item.x+6,item.y+25);continue;}if(item.kind==='zone'){ctx.strokeStyle='#8ee0ce';ctx.strokeRect(item.x,item.y,item.width,item.height);ctx.fillStyle='#e1f3df';ctx.font='22px Source,sans-serif';ctx.fillText(item.id,item.x+5,item.y+25);continue;}ctx.save();ctx.translate(item.x,item.y);ctx.rotate((item.angle||0)*Math.PI/180);if(item.kind==='decor'&&item.hidden){ctx.strokeStyle='#cc9966';ctx.strokeRect(-item.width/2,-item.height,item.width,item.height);}else if((item.kind==='home'||item.kind==='native')&&drawNativeSprite(item)){}else if(item.asset){if(item.asset.includes("/anatolian-houses/"))ctx.filter="saturate(62%) brightness(72%)";const img=image(item.asset);if(img.complete&&img.naturalWidth)ctx.drawImage(img,-item.width/2,-item.height*(item.anchor_y??1),item.width,item.height);}else if(item.kind==='road'){ctx.fillStyle='#a48b5d';ctx.fillRect(-item.width/2,-item.height/2,item.width,item.height);}else{ctx.fillStyle=item.kind==='spawn'?'#7cc9ff':item.kind==='door'?'#45e1ae':'#f1dc88';ctx.beginPath();ctx.arc(0,0,item.kind==='door'?19:12,0,Math.PI*2);ctx.fill();if(item.kind==='door'){ctx.font='bold 26px Source,Arial';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillStyle='#122624';ctx.fillText('E',0,0);}}if(item.kind==='native'){ctx.fillStyle='#e4d4ae';ctx.font='18px Source,Arial';ctx.fillText(item.name,item.x-item.x-48,-item.height-8);}
if(!preview&&item.key===selected){ctx.strokeStyle='#fff1a0';ctx.lineWidth=4;ctx.strokeRect(-item.width/2,-item.height,item.width,item.height);}ctx.restore();}
if(housingDrag){const s=housingDrag;ctx.fillStyle='rgba(65,210,110,.12)';ctx.fillRect(s.x,s.y,s.width,s.height);ctx.strokeStyle='#bfffd9';ctx.lineWidth=3;ctx.strokeRect(s.x,s.y,s.width,s.height);}
if(typeof CollisionPaint!=='undefined'&&(get('map-collision-view').checked||['draw','erase'].includes(get('map-collision-tool').value)))
 CollisionPaint.draw(ctx,history.data.maplayout?.collision_paths?.[region()]||[],'',paintDrag?.stroke||null);
}
function locate(e){const r=canvas.getBoundingClientRect();return [(e.clientX-r.left)*2496/r.width,(e.clientY-r.top)*1664/r.height];}
function updatePosition(doc,item,x,y){
if(item.kind==='decor'){if(!MapModel.movableDecor(item.key))return;const grid=Number(get('map-grid').value);x=StudioModel.snap(x,grid);y=StudioModel.snap(y,grid);doc.maplayout.visual_overrides??={};doc.maplayout.visual_overrides[region()]??={};const old=doc.maplayout.visual_overrides[region()][item.key]||{};doc.maplayout.visual_overrides[region()][item.key]={...old,x:Math.max(0,Math.min(2496,Math.round(x))),y:Math.max(0,Math.min(1664,Math.round(y)))};return;}
const r=region(),grid=Number(get('map-grid').value);x=Math.round(Math.max(100,Math.min(2300,StudioModel.snap(x,grid))));y=Math.round(Math.max(200,Math.min(1460,StudioModel.snap(y,grid))));if(item.kind==='housing'){const parcel=doc.maplayout.housing_zones?.[r]?.find(v=>v.id===item.id);if(parcel){parcel.x=Math.max(0,Math.min(2496-parcel.width,Math.round(x)));parcel.y=Math.max(0,Math.min(1664-parcel.height,Math.round(y)));}return;}if(item.kind==='home'||item.kind==='native'){

 if(!doc.maplayout)doc.maplayout={schema_version:1,regions:{karakuyu:[],sile:[]}};
 const key=item.kind==='home'?'home_positions':'native_positions';
 doc.maplayout[key]??={};
 doc.maplayout[key][r]??={};
 doc.maplayout[key][r][String(item.id)]=[x,y];
 }else if(item.kind==='npc'){Object.assign(doc.world.regions[r].npcs.find(v=>v.id===item.id),{x,y});}else if(item.kind==='zone'){const v=doc.zones.regions[r][item.id];v.x=Math.min(x,2400-v.width);v.y=Math.min(y,1560-v.height);}else {
 const records=doc.maplayout.regions[r],record=records.find(v=>v.id===item.id);
 if(!record)return;
 const deltaX=x-record.x,deltaY=y-record.y;
 Object.assign(record,{x,y});
 for(const stroke of doc.maplayout.collision_paths?.[r]||[])if(stroke.owner_id===record.id)stroke.points=stroke.points.map(([px,py])=>[Math.max(0,Math.min(2496,px+deltaX)),Math.max(0,Math.min(1664,py+deltaY))]);
 if(record.kind==='building')for(const child of records){
  if(child.kind==='door'&&child.building_id===record.id){
   child.x=Math.max(32,Math.min(2464,child.x+deltaX));
   child.y=Math.max(32,Math.min(1632,child.y+deltaY));
  }
 }
}}
canvas.onpointerdown=e=>{if(preview)return;const [x,y]=locate(e),tool=get('map-tool').value;
const paintTool=get('map-collision-tool').value;
if(paintTool==='erase'){
 const strokes=history.data.maplayout?.collision_paths?.[region()]||[];
 const hit=[...strokes].reverse().find(s=>CollisionPaint.hit(s,[x,y],10));
 if(hit){mutate(doc=>doc.maplayout.collision_paths[region()]=strokes.filter(s=>s.id!==hit.id));get('map-status').textContent='Çizgi silindi · Ctrl+Z ile geri al.';}return;
}
if(paintTool==='draw'){
 const width=Number(get('map-collision-width').value);
 if(!Number.isFinite(width)||width<2||width>16)return;
 const owner=selected.startsWith('extra.')?items().find(i=>i.key===selected):null;
 paintDrag={stroke:{id:'line_'+(++serial),points:[[Math.round(x),Math.round(y)]],width,...(owner&&['building','prop','vegetation'].includes(owner.kind)?{owner_id:owner.id}:{})},region:region()};
 canvas.setPointerCapture(e.pointerId);draw();return;
}if(tool==='housing'){housingDrag={region:region(),id:'housing_'+(++serial),x:Math.round(x),y:Math.round(y),width:0,height:0,startX:x,startY:y};canvas.setPointerCapture(e.pointerId);draw();return;}
if(tool==='building3d'){
 const model=Number(get('map-3d-model').value),scale=Number(get('map-3d-scale').value);
 if(!mapLoaded||!Number.isInteger(model)||model<0||model>15||!Number.isFinite(scale)||scale<0.5||scale>2){get('map-status').textContent='Harita yüklenmeli; boyut 0.5–2 arasında olmalı.';return;}
 const id='map_'+(++serial),entry={id,kind:'building',x:Math.round(x),y:Math.round(y),width:144,height:160,angle:0,solid:true,service:'house',name:'3D köy evi '+(model+1),price:25,model_3d:model,scale_3d:scale,asset:modelPreview(model)};
 mutate(doc=>{doc.maplayout.regions[region()].push(entry);updatePosition(doc,entry,x,y);doc.maplayout.regions[region()].push({id:id+'_door',kind:'door',building_id:id,x:entry.x,y:entry.y+30,width:40,height:40,angle:0,solid:false});});
 selected='extra.'+id;get('map-tool').value='select';sync();get('map-status').textContent='3D ev ve E kapısı eklendi. Sürükleyerek taşı; KAYDET ardından oyunu yeniden aç.';return;
}
if(tool!=='select'){const id='map_'+(++serial),entry={id,kind:tool,x:Math.round(x),y:Math.round(y),width:tool==='road'?200:tool==='door'?40:100,height:tool==='road'?48:tool==='door'?40:120,angle:0,solid:false};if(tool==='door'){const target=get('map-door-building').value;if(!target){get('map-status').textContent='Önce gerçek ev seçip bina işlevini EV yap; sonra kapı hotspot yerleştir.';return;}entry.building_id=target;}if(tool==='spawn')entry.role=get('map-palette').value;else if(tool!=='road'&&tool!=='door')entry.asset=selectedAsset||'res://assets/objects/'+get('map-palette').value+'.png';
if(tool==='building'){entry.service='decor';entry.name='Yeni köy evi';entry.price=25;}mutate(doc=>{doc.maplayout??={schema_version:1,regions:{karakuyu:[],sile:[]}};doc.maplayout.regions[region()].push(entry);updatePosition(doc,entry,x,y);});selected='extra.'+id;sync();return;}const hit=items().map(mapDisplayItem).filter(visibleItem).reverse().sort((a,b)=>(a.kind==='housing'?1:0)-(b.kind==='housing'?1:0)).find(v=>['zone','housing'].includes(v.kind)?x>=v.x&&x<=v.x+v.width&&y>=v.y&&y<=v.y+v.height:Math.abs(x-v.x)<=v.width/2+12&&y>=v.y-v.height*(v.anchor_y??1)&&y<=v.y+v.height*(1-(v.anchor_y??1))+15);selected=hit?.key||'';if(hit&&(hit.kind!=='decor'||MapModel.movableDecor(hit.key))){history.checkpoint();drag={item:hit,dx:x-hit.x,dy:y-hit.y};canvas.setPointerCapture(e.pointerId);}sync();};
canvas.onpointermove=e=>{if(housingDrag){const [x,y]=locate(e),s=housingDrag;const dx=Math.max(-1000,Math.min(1000,Math.max(0,Math.min(2496,x))-s.startX)),dy=Math.max(-1000,Math.min(1000,Math.max(0,Math.min(1664,y))-s.startY));s.x=Math.round(Math.min(s.startX,s.startX+dx));s.y=Math.round(Math.min(s.startY,s.startY+dy));s.width=Math.round(Math.abs(dx));s.height=Math.round(Math.abs(dy));draw();return;}if(paintDrag){const [x,y]=locate(e),p=paintDrag.stroke.points,q=[Math.round(Math.max(0,Math.min(2496,x))),Math.round(Math.max(0,Math.min(1664,y)))];if(p.length<CollisionPaint.MAX_POINTS&&Math.hypot(q[0]-p.at(-1)[0],q[1]-p.at(-1)[1])>=4){p.push(q);draw();}return;}if(!drag)return;const [x,y]=locate(e);const nx=x-drag.dx,ny=y-drag.dy;if(housePlacementBlocked(drag.item,nx,ny)){get('map-status').textContent='Ev yolu veya başka bir binayı kapatıyor; konum değiştirilmedi.';return;}updatePosition(history.data,drag.item,nx,ny);draw();};canvas.onpointerup=()=>{if(housingDrag){const zone=housingDrag;housingDrag=null;if(zone.width>=200&&zone.height>=200&&zone.x+zone.width<=2496&&zone.y+zone.height<=1664){const zones=history.data.maplayout?.housing_zones?.[zone.region]||[];if(zones.length<24){mutate(doc=>{doc.maplayout.housing_zones??={};doc.maplayout.housing_zones[zone.region]??=[];doc.maplayout.housing_zones[zone.region].push({id:zone.id,x:zone.x,y:zone.y,width:zone.width,height:zone.height,purpose:get('map-living-purpose').value});});selected='housing.'+zone.id;sync();}else get('map-status').textContent='En fazla 24 Living bölgesi.';}else{get('map-status').textContent='Living bölgesi en az 200x200 olmalı; yeni ev için kenarlarda güvenlik payı gerekir.';draw();}return;}if(paintDrag){
 const {stroke,region:target}=paintDrag;paintDrag=null;
 if(CollisionPaint.validStroke(stroke,2496,1664)){
 const existing=history.data.maplayout?.collision_paths?.[target]||[];
 if(existing.length<CollisionPaint.LIMIT)mutate(doc=>{doc.maplayout.collision_paths??={};doc.maplayout.collision_paths[target]??=[];doc.maplayout.collision_paths[target].push(stroke);});
 else get('map-status').textContent='En fazla 128 çizgi.';
 }else draw();return;}
 if(drag){drag=null;dirty=true;publish();}};
canvas.onpointercancel=()=>{if(housingDrag){housingDrag=null;draw();return;}if(paintDrag){paintDrag=null;draw();return;}if(drag){drag=null;history.undo();publish();}};
get('map-collision-custom').onchange=()=>{if(!selected.startsWith('extra.'))return;const item=items().find(v=>v.key===selected);if(!item||!['building','prop','vegetation'].includes(item.kind))return;const hasLines=(history.data.maplayout?.collision_paths?.[region()]||[]).some(s=>s.owner_id===item.id);if(get('map-collision-custom').checked&&!hasLines){get('map-status').textContent='Önce bu nesne seçiliyken çizgi çiz, sonra geniş kutuyu kapat.';get('map-collision-custom').checked=false;return;}mutate(doc=>{doc.maplayout.regions[region()].find(v=>v.id===item.id).collision_custom=get('map-collision-custom').checked;});};
get('map-collision-tool').onchange=draw;get('map-collision-view').onchange=draw;
get('map-tool').onchange=()=>{get('map-palette').replaceChildren();for(const name of palettes[get('map-tool').value]||[])get('map-palette').add(new Option(name,name));sync();};
get('map-living-draw').onclick=()=>{get('map-show-zones').checked=true;get('map-tool').value='housing';get('map-collision-tool').value='off';preview=false;get('map-tool').onchange();get('map-status').textContent='LIVING: Haritada basılı tutup bir kutu çiz. Yollar, evler ve özel bölgeler yine inşaata kapalı. Ardından KAYDET.';};
get('map-living-purpose').onchange=()=>{const item=items().find(v=>v.key===selected);if(item?.kind==='housing')mutate(doc=>{doc.maplayout.housing_zones[region()].find(v=>v.id===item.id).purpose=get('map-living-purpose').value;});};
get('map-living-select').onclick=()=>{get('map-show-zones').checked=true;get('map-tool').value='select';get('map-collision-tool').value='off';get('map-tool').onchange();};
get('map-all-rooms').onchange=()=>{
 const wanted=get('map-all-rooms').value;
 const roomItem=items().find(x=>roomFor(x)===wanted);
 if(roomItem){selected=roomItem.key;sync();}
};
get('map-reset-building').onclick=()=>{
 const item=items().find(x=>x.key===selected);
 if(!item||!['home','native'].includes(item.kind))return;
 const path=item.kind==='home'?'home_positions':'native_positions';
 mutate(doc=>{if(doc.maplayout?.[path]?.[region()])delete doc.maplayout[path][region()][String(item.id)];});
 get('map-status').textContent='Bina başlangıç koordinatlarına döndürüldü. Ctrl+Z ile geri al; KAYDET ile uygula.';
};
for(const axis of ['x','y'])get('map-'+axis).onchange=()=>{
 const item=items().find(x=>x.key===selected);
 if(!editableBuilding(item))return;
 const value=Number(get('map-'+axis).value),bounds=axis==='x'?[100,2300]:[200,1460];
 if(!Number.isFinite(value)||value<bounds[0]||value>bounds[1]){sync();return;}
 const nextX=axis==='x'?value:item.x,nextY=axis==='y'?value:item.y;
 if(housePlacementBlocked(item,nextX,nextY)){
  sync();get('map-status').textContent='Yolun veya başka evin üstüne yerleştirilemez.';return;
 }
 mutate(doc=>updatePosition(doc,item,nextX,nextY));
};
function selectedVisualKey(item){return item&&['native','home','decor'].includes(item.kind)?item.key:'';}
get('map-replace-asset').onclick=()=>{
 const item=items().find(x=>x.key===selected);
 if(!item||!selectedAsset){get('map-status').textContent='Önce listedeki bir nesneyi ve PNG kütüphanesinde görseli seç.';return;}
 if(!assetEntries.some(x=>x.path===selectedAsset)){get('map-status').textContent='PNG kütüphanede bulunamadı; Asset klasörünü tekrar tara.';return;}
 if(selected.startsWith('extra.')&&['building','prop','vegetation'].includes(item.kind)){
  mutate(doc=>{doc.maplayout.regions[region()].find(x=>x.id===item.id).asset=selectedAsset;});
 }else{
  const key=selectedVisualKey(item);
  if(!key||item.locked){get('map-status').textContent='Bu oyun nesnesinin görseli değiştirilemez.';return;}
  mutate(doc=>{doc.maplayout.visual_overrides??={};doc.maplayout.visual_overrides[region()]??={};doc.maplayout.visual_overrides[region()][key]={...doc.maplayout.visual_overrides[region()][key],asset:selectedAsset};});
 }
 get('map-status').textContent='Görsel seçildi. Haritada önizle; KAYDET · PROJEYE ile oyuna uygula. Tapu, NPC ve çarpışma aynı.';
};
get('map-reset-visual').onclick=()=>{
 const item=items().find(x=>x.key===selected),key=selectedVisualKey(item);
 if(!key||item.locked)return;
 mutate(doc=>{if(doc.maplayout.visual_overrides?.[region()])delete doc.maplayout.visual_overrides[region()][key];});
 get('map-status').textContent='Özgün görsel geri getirildi. KAYDET ile uygula.';
};
get('map-toggle-visibility').onclick=()=>{
 const item=items().find(x=>x.key===selected),key=selectedVisualKey(item);
 if(!MapModel.safeHide(key)){get('map-status').textContent='Bu nesne oyun sistemine bağlı; silinemez.';return;}
 mutate(doc=>{
  doc.maplayout.visual_overrides??={};doc.maplayout.visual_overrides[region()]??={};
  const records=doc.maplayout.visual_overrides[region()],current=records[key]||{};
  if(current.hidden){if(current.asset)records[key]={asset:current.asset};else delete records[key];}
  else records[key]={...current,hidden:true};
 });
 get('map-status').textContent='Dekor değişikliği taslağa uygulandı. Silinen bankta oturulmaz, silinen fener ışık vermez. KAYDET ile uygula; Ctrl+Z ile geri al.';
};
get('map-living-save').onclick=()=>get('map-save').click();get('map-region').onchange=()=>{selected='';sync();};get('map-grid').onchange=draw;get('map-roads').onchange=()=>{
	mutate(doc=>{doc.maplayout??={schema_version:1,regions:{karakuyu:[],sile:[]}};doc.maplayout.road_mode??={};doc.maplayout.road_mode[region()]=get('map-roads').value;});
};get('map-preview').onclick=()=>{preview=!preview;sync();};get('map-selection').onchange=()=>{selected=get('map-selection').value;sync();};
function deletionWarning(message){
 get('map-status').textContent=message;
 window.alert(message);
}
get('map-delete').onclick=()=>{
 if(preview)return;
 const item=items().find(value=>value.key===selected);
 if(!item)return;
 if(item.kind==='decor'&&MapModel.safeHide(item.key)){
  if(item.hidden)return;
  mutate(doc=>{
   doc.maplayout.visual_overrides??={};doc.maplayout.visual_overrides[region()]??={};
   const records=doc.maplayout.visual_overrides[region()];
   records[item.key]={...records[item.key],hidden:true};
  });
  get('map-status').textContent='Dekor kaldırıldı. KAYDET ile oyuna uygula; Ctrl+Z ile geri al.';
  return;
 }
 if(['native','home','npc'].includes(item.kind)||(item.kind==='building'&&(['house','shop','worship','inn'].includes(item.service)||items().some(other=>other.kind==='door'&&other.building_id===item.id)))||item.kind==='door'){
  deletionWarning('Bu nesne kapı, iç mekân, NPC veya mülkiyet kayıtlarına bağlı. Kalıcı silme sakinlerini, tapusunu veya görevini sahipsiz bırakır. Artık binayı taşıyabilirsin; kapısı ve bağlı konumları birlikte taşınır.');
  return;
 }
 if(item.kind==='decor'||item.kind==='zone'){
  deletionWarning('Bu alan veya nesne köyün oyun sistemlerine bağlı (sahne, su kaynağı veya üretim). Silinmedi. Uygun nesnelerde görsel değiştirmeyi kullan.');
  return;
 }
 mutate(doc=>{
  if(item.kind==='housing')doc.maplayout.housing_zones[region()]=doc.maplayout.housing_zones[region()].filter(value=>value.id!==item.id);
  else {
   doc.maplayout.regions[region()]=doc.maplayout.regions[region()].filter(value=>value.id!==item.id);
   if(doc.maplayout.collision_paths?.[region()])doc.maplayout.collision_paths[region()]=doc.maplayout.collision_paths[region()].filter(segment=>segment.owner_id!==item.id);
  }
 });
 selected='';sync();
};
for(const key of ['shop-kind','owner-id','staff-capacity'])get('map-'+key).onchange=()=>{
	if(!selected.startsWith('extra.'))return;
	const current=items().find(v=>v.key===selected);
	if(!current||current.kind!=='building'||current.service!=='shop')return;
	const field=key.replaceAll('-','_'),value=key==='shop-kind'?get('map-shop-kind').value:Number(get('map-'+key).value);
	if(key==='staff-capacity'&&(!Number.isInteger(value)||value<0||value>12))return;
	if(key==='owner-id'&&(!Number.isInteger(value)||value<0||value>31))return;
	if(key==='shop-kind'&&!['greengrocer','bakery','grocer','fisher','woodcutter','miner','tailor','smith','butcher','farmer','rancher','carpenter','herbalist'].includes(value))return;
	mutate(doc=>{doc.maplayout.regions[region()].find(v=>'extra.'+v.id===selected)[field]=value;});
};
for(const key of ['service','name','price'])get('map-'+key).onchange=()=>{
	if(!selected.startsWith('extra.'))return;
	const record=items().find(v=>v.key===selected);
	if(!record||record.kind!=='building')return;
	const value=key==='price'?Number(get('map-price').value):get('map-'+key).value;
	if(key==='service'&&!['decor','house','shop','worship','inn'].includes(value))return;
	if(key==='price'&&(!Number.isInteger(value)||value<1||value>1000))return;
	if(key==='name'&&(!value.trim()||value.length>64))return;
	mutate(doc=>{
		const entry=doc.maplayout.regions[region()].find(v=>'extra.'+v.id===selected);
		entry[key]=value;
		if(key==='service'&&['house','shop','worship','inn'].includes(value))entry.solid=true;
		if(key==='service'&&value==='shop'){entry.shop_kind??='greengrocer';entry.owner_id??=0;}
	});
};
for(const key of ['width','height','angle','solid'])get('map-'+key).onchange=()=>{if(selected.startsWith('housing.')){if(!['width','height'].includes(key))return;const zone=items().find(v=>v.key===selected),value=Number(get('map-'+key).value);if(!zone||!Number.isFinite(value)||value<200||value>1000||zone[key==='width'?'x':'y']+value>(key==='width'?2496:1664))return;mutate(doc=>doc.maplayout.housing_zones[region()].find(v=>v.id===zone.id)[key]=value);return;}if(!selected.startsWith('extra.'))return;const value=key==='solid'?get('map-solid').checked:Number(get('map-'+key).value);if(key==='solid'&&items().find(v=>v.key===selected)?.kind==='door')return;if(key!=='solid'&&(!Number.isFinite(value)||value<(key==='angle'?-180:8)||value>(key==='angle'?180:800)))return;mutate(doc=>{doc.maplayout.regions[region()].find(v=>'extra.'+v.id===selected)[key]=value;});};get('map-undo').onclick=()=>{history.undo();publish();};get('map-redo').onclick=()=>{history.redo();publish();};window.addEventListener('keydown',e=>{if(['INPUT','TEXTAREA','SELECT'].includes(e.target.tagName))return;if(e.ctrlKey&&['z','y'].includes(e.key.toLowerCase())){e.preventDefault();get(e.key.toLowerCase()==='z'?'map-undo':'map-redo').click();}else if(e.key==='Delete')get('map-delete').click();});window.ToolkitMapSnapshot=()=>structuredClone(history.data);
window.addEventListener('toolkit-documents',()=>{history.change(()=>{});history.data=ToolkitEditor.getDocuments();sync();});
window.addEventListener('beforeunload',event=>{if(dirty){event.preventDefault();event.returnValue='';}});
Promise.all(['world','zones','maplayout'].map(async kind=>{
 try{
  if(kind==='maplayout')return [kind,await StudioSave.load('maplayout')];
  const response=await fetch('/content/living/'+kind+'.json');
  if(response.ok)return [kind,await response.json()];
 }catch(error){if(kind==='maplayout')get('map-status').textContent='Kaydetme sunucusu bulunamadı: '+error.message;}
 return null;
})).then(results=>{if(dirty)return;const data=Object.fromEntries(results.filter(Boolean));data.world??={schema_version:1,regions:Object.fromEntries(['karakuyu','sile'].map(r=>[r,{culture:r,prayer_offset:0,roof:'#b39168',ground:'#ffffff',homes:[],npcs:[]}]))};data.zones??=structuredClone(LivingSchema.defaults.zones);data.maplayout??={schema_version:1,regions:{karakuyu:[],sile:[]}};history.data=data;mapLoaded=true;publish();});get('map-tool').onchange();get('map-example-house').onclick=()=>{
	if(!selectedAsset){get('map-status').textContent='Önce PNG kütüphanesinden bir EV görseli seç.';return;}
	const id='test_ev_'+(++serial),entry={id,kind:'building',service:'house',name:'Toolkit test evi',price:5,
		asset:selectedAsset,x:1830,y:1060,width:174,height:165,angle:0,solid:true};
	const door={id:'kapi_'+serial,kind:'door',building_id:id,x:1830,y:1116,width:40,height:40,angle:0,solid:false};
	mutate(doc=>{doc.maplayout??={schema_version:1,regions:{karakuyu:[],sile:[]}};doc.maplayout.regions[region()].push(entry,door);});
	selected='extra.'+id;sync();
	get('map-status').textContent='Test evi ve bağlı E kapısı çizildi! Satın alma: 5 altın (+9 döşeme). İç mekân için bağlantıya tıkla.';
};
get('map-save').onclick=async()=>{
 const control=get('map-save');
 try{
  const layout=structuredClone(history.data.maplayout);
  if(!layout)throw Error('Harita henüz açılmadı.');
  const savedDraft=JSON.stringify(history.data.maplayout);
  // Fix old Toolkit door IDs generated with Turkish dotless ı.
  let repaired=0;
  for(const region of ['karakuyu','sile']){
    for(const object of layout.regions[region]){
      if(object.kind==='door'&&object.id.startsWith('kapı_')){
        object.id='kapi_'+object.id.slice('kapı_'.length);
        repaired++;
      }
    }
  }
  const errors=MapModel.validate(layout);
  if(errors.length)throw Error(errors.slice(0,5).join(' / '));
  control.disabled=true;
  get('map-status').textContent='Harita kaydediliyor…';
  const result=await StudioSave.save('maplayout',layout);
  const unchanged=JSON.stringify(history.data.maplayout)===savedDraft;
  if(repaired&&unchanged){history.data.maplayout=layout;publish();}
  dirty=!unchanged;
  get('map-status').textContent=unchanged?'KAYDEDİLDİ ✓ '+result.path+' · Yedekli olarak projeye yazıldı. Oyunu yeniden aç.':'Kayıt tamamlandı, ancak bu sırada yeni değişiklik yapıldı. Tekrar KAYDET.';
 }catch(error){get('map-status').textContent='KAYDEDİLEMEDİ: '+error.message;}
 finally{control.disabled=false;}
};
Promise.all([
 fetch('/content/living/native-world-buildings.json',{cache:'no-store'}).then(x=>x.ok?x.json():{}),
 fetch('/assets/visual/buildings/anchors.json',{cache:'no-store'}).then(x=>x.ok?x.json():{})
]).then(([catalog,anchors])=>{
 nativeBuildings=Array.isArray(catalog.native_world_houses)?catalog.native_world_houses.filter(v=>v&&!v.retired&&typeof v.id==='string'&&typeof v.visual==='string'):[];
 buildingAnchors=anchors&&typeof anchors==='object'?anchors:{};nativeLoaded=nativeBuildings.length>0;
 sync();
}).catch(()=>{get('map-status').textContent='Mevcut bina kataloğu yüklenemedi; oyunun yerleşik binaları henüz listelenmiyor.';});
get('map-refresh-assets').onclick=refreshAssetLibrary;get('map-asset-query').oninput=renderAssetLibrary;get('map-door-building').onchange=()=>{
	if(!selected.startsWith('extra.'))return;
	const chosen=items().find(v=>v.key===selected);
	if(!chosen||chosen.kind!=='door')return;
	mutate(doc=>{doc.maplayout.regions[region()].find(v=>'extra.'+v.id===selected).building_id=get('map-door-building').value;});
};refreshAssetLibrary();
get('map-ready-add').onclick=()=>{
 try{
  if(!mapLoaded||!nativeLoaded||!readyCatalog)throw Error('Harita ve bina kataloğunun yüklenmesini bekle.');
  const ownerId=Number(get('map-ready-owner').value),preset=get('map-ready-preset').value;
  const definition=(readyCatalog.presets||readyCatalog)[preset];
  if(definition?.service==='shop'&&!readyOwners().some(npc=>npc.id===ownerId))throw Error('Bu köyde mevcut bir NPC sahibi seç.');
  const pair=BuildingPresets.create(history.data.maplayout,region(),preset,readyCatalog,{ownerId,occupied:items()});
  mutate(doc=>{doc.maplayout??={schema_version:1,regions:{karakuyu:[],sile:[]}};doc.maplayout.regions[region()].push(pair.building,pair.door);});
  selected='extra.'+pair.building.id;get('map-tool').value='select';sync();
  get('map-status').textContent=pair.building.name+' ve bağlı kapısı eklendi. Sürükleyerek taşı; ardından KAYDET.';
 }catch(error){get('map-status').textContent=error.message;}
};
get('map-ready-preset').onchange=sync;
fetch('/content/living/ready_buildings.json',{cache:'no-store'}).then(response=>{if(!response.ok)throw Error('Katalog bulunamadı');return response.json();}).then(catalog=>{
 if(typeof BuildingPresets==='undefined')return;
 const presets=catalog.presets||catalog;
 if(!BuildingPresets.ids.every(id=>presets[id]&&typeof presets[id].asset==='string'))throw Error('Bina kataloğu eksik');
 readyCatalog=catalog;
 get('map-ready-preset').replaceChildren(...BuildingPresets.ids.map(id=>new Option(BuildingPresets.labels[id]||presets[id].name,id)));
 get('map-ready-help').textContent='5 zengin ev, 3 normal ev ve iki katlı dergâh hazır döşelidir. Paket seç, EKLE, KAYDET: odalar ve mobilyalar oyunda otomatik kurulur.';sync();
}).catch(()=>{get('map-ready-help').textContent='Hazır bina kataloğu yüklenemedi; sayfayı yenile.';});
})();
