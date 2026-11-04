(function(root){'use strict';
const ids=Object.freeze(['village','farm','merchant','tailor','carpenter','herbalist','dergah','rich_1','rich_2','rich_3','rich_4','rich_5','normal_1','normal_2','normal_3','dergah_2floor','anatolian_1','anatolian_2','anatolian_3','anatolian_4','anatolian_5']);
const labels={village:'Köy evi',farm:'Çiftlik',merchant:'Tüccar',tailor:'Terzi',carpenter:'Marangoz',herbalist:'Şifacı',dergah:'Dergâh',rich_1:'Zengin 1 · Şömineli konak',rich_2:'Zengin 2 · Galerili konak',rich_3:'Zengin 3 · Kütüphaneli konak',rich_4:'Zengin 4 · Geniş salonlu konak',rich_5:'Zengin 5 · Yan sofalı konak',normal_1:'Normal 1 · İki odalı ev',normal_2:'Normal 2 · Üç odalı aile evi',normal_3:'Normal 3 · Ön sofalı taş ev',dergah_2floor:'Dergâh · İki katlı, döşeli'};
// Karakuyu's world.json is an override document; its empty NPC list retains Game.gd's ten authored residents.
function owners(region,overrides=[]){
 const base=region==='karakuyu'?['Ahmet','Leyla','İlyas','Meryem','Hasan','Zehra','Davut','Suna','Emre','Ayla'].map((name,id)=>({id,name})):[];
 const people=new Map(base.map(person=>[person.id,person]));
 for(const person of overrides)if(Number.isInteger(person.id)&&person.id>=0&&person.id<=31)people.set(person.id,{...people.get(person.id),...person});
 return [...people.values()];
}
function box(item){const a=(item.angle||0)*Math.PI/180,w=Number(item.width)||144,h=Number(item.height)||160,cx=item.x,cy=item.y-(item.kind==='road'?0:h/2);const rw=Math.abs(Math.cos(a))*w+Math.abs(Math.sin(a))*h,rh=Math.abs(Math.sin(a))*w+Math.abs(Math.cos(a))*h;return [cx-rw/2,cy-rh/2,cx+rw/2,cy+rh/2];}
function overlap(a,b,gap=28){return a[0]<b[2]+gap&&a[2]>b[0]-gap&&a[1]<b[3]+gap&&a[3]>b[1]-gap;}
// Fixed footpaths from VillageDecor.ROADS; conservative segment bounds protect automatic placement.
const paths=[[[420,885],[1050,870],[1260,870],[1550,930],[2110,920]],[[1250,340],[1250,800],[1280,1130],[1280,1550]],[[510,720],[900,720],[1190,840]],[[1320,900],[1690,730],[1990,750]],[[650,1110],[935,1215],[1275,1050]],[[1280,1100],[1700,1210],[2050,1240]]];
const pathBounds=paths.flatMap(path=>path.slice(1).map((b,i)=>{const a=path[i];return [Math.min(a[0],b[0])-42,Math.min(a[1],b[1])-42,Math.max(a[0],b[0])+42,Math.max(a[1],b[1])+42];}));
function blocked(item,occupied,roadMode){const area=box(item);area[3]+=48;
 if(area[0]<64||area[1]<64||area[2]>2432||area[3]>1600)return true;
 if(roadMode!=='custom'&&[[325,755,2275,870],[1160,125,1330,1575],[600,534,1900,586],[430,1074,2100,1126]].some(r=>overlap(area,r,20)))return true;
 if(roadMode!=='custom'&&pathBounds.some(r=>overlap(area,r,12)))return true;
 return occupied.some(other=>!['npc','zone','housing','spawn','door'].includes(other.kind)&&Number.isFinite(other.x)&&Number.isFinite(other.y)&&overlap(area,box(other)));
}
function create(layout,region,presetId,catalog,options={}){
 if(!ids.includes(presetId)||!['karakuyu','sile'].includes(region))throw Error('Hazır bina türü geçersiz.');
 const presets=catalog.presets||catalog,preset=presets[presetId];
 if(!preset||typeof preset.asset!=='string')throw Error('Hazır bina kataloğu yüklenemedi.');
 if(preset.service==='shop'&&(!Number.isInteger(options.ownerId)||options.ownerId<0||options.ownerId>31))throw Error('Geçerli bir NPC sahibi seç.');
 const records=layout?.regions?.[region]||[],used=new Set(records.map(item=>item.id));let serial=1;
 while(used.has('ready_'+presetId+'_'+serial)||used.has('ready_'+presetId+'_'+serial+'_door'))serial++;
 const id='ready_'+presetId+'_'+serial;
 const building={id,kind:'building',ready_preset:presetId,name:preset.name||labels[presetId],asset:preset.asset,service:preset.service,width:174,height:165,angle:0,solid:true,x:0,y:0};
 if(preset.service==='house')building.price=25;
 if(preset.service==='shop'){building.shop_kind=preset.shop_kind;building.owner_id=options.ownerId;building.staff_capacity=preset.staff_capacity??0;}
 const strokes=(layout?.collision_paths?.[region]||[]).filter(stroke=>Array.isArray(stroke.points)&&stroke.points.length).map(stroke=>{
 const xs=stroke.points.map(p=>p[0]),ys=stroke.points.map(p=>p[1]),padding=Number(stroke.width)||4;
 return {kind:'road',x:(Math.min(...xs)+Math.max(...xs))/2,y:(Math.min(...ys)+Math.max(...ys))/2,width:Math.max(...xs)-Math.min(...xs)+padding,height:Math.max(...ys)-Math.min(...ys)+padding};
});
 const occupied=[...(options.occupied||[]),...records,...strokes];let found=false;
 for(let y=240;y<=1536&&!found;y+=48)for(let x=160;x<=2336;x+=48){building.x=x;building.y=y;if(!blocked(building,occupied,layout?.road_mode?.[region])){found=true;break;}}
 if(!found)throw Error('Boş ve yoldan uzak bir yer bulunamadı. Önce haritada yer aç.');
 const door={id:id+'_door',kind:'door',building_id:id,x:building.x,y:building.y+30,width:40,height:40,angle:0,solid:false};
 return {building,door};
}
const api={ids,labels,create,blocked,owners};if(typeof module!=='undefined')module.exports=api;else root.BuildingPresets=api;
})(globalThis);
