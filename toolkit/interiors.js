(()=>{
  "use strict";
  const get=id=>document.getElementById(id),canvas=get("canvas"),context=canvas.getContext("2d"),model=StudioModel;
  const history=new model.History({schema_version:1,rooms:{}});
  let room=get("room").value,selected=[],drag=null,preview=null,edited=false;
  if(window.location&&typeof URLSearchParams!=="undefined"){
    const requested=new URLSearchParams(window.location.search).get("room");
    if(requested&&/^[a-zA-Z0-9_.-]{1,120}$/.test(requested)){
      room=requested;get("room").value=requested;
    }
  }
  const images=new Map();
  const layerModel={
    infer(item){
      if(["floor","wall","object","ceiling"].includes(item.layer))return item.layer;
      const name=(item.asset||"").split("/").pop().toLowerCase();
      if(["hali","kilim","seccade","carpet","rug","floor","zemin","tile"].some(v=>name.includes(v)))return "floor";
      if(["avize","chandelier","sarkit","asma_kandil","pendant"].some(v=>name.includes(v)))return "ceiling";
      if(["mihrap","duvar","vitray","pencere","window","hat_levha","wall_","sconce","mumluk"].some(v=>name.includes(v)))return "wall";
      return "object";
    }
  };
  const fields={x:[200,1080,"Yatay konum"],y:[220,560,"Dikey konum"],width:[16,400,"Genişlik"],height:[16,400,"Yükseklik"],angle:[-180,180,"Açı"],z:[-20,20,"Çizim sırası"],collision_width:[1,400,"Çarpışma eni"],collision_height:[1,400,"Çarpışma boyu"],effect_x:[-200,200,"Efekt X"],effect_y:[-200,200,"Efekt Y"],effect_scale:[0.1,4,"Efekt ölçeği"]};
  const list=()=>history.data.rooms[room]||[];
  const current=()=>list().find(item=>selected.includes(item.id));
  const notice=text=>get("notice").textContent=text;
  const effect=item=>item.effect||(item.effect={kind:"none",x:0,y:0,scale:1,enabled:true});
  function change(action){edited=true;preview=null;history.change(data=>{data.rooms[room]??=[];action(data.rooms[room],data);});sync();}
  function image(asset){
    if(!images.has(asset)){const picture=new Image();picture.onload=draw;picture.onerror=()=>notice("Görsel bulunamadı: "+asset);picture.src="/"+asset.slice(6).split("/").map(encodeURIComponent).join("/");images.set(asset,picture);}
    return images.get(asset);
  }
  function draw(){
    const items=preview||list(),route=model.routes(items,get("building").value);
    context.clearRect(0,0,1280,720);context.strokeStyle="#967b51";context.strokeRect(180,181,920,422);
    if(get("grid").checked){const step=Number(get("grid-size").value);context.strokeStyle="#ffffff16";context.beginPath();for(let x=192;x<1100;x+=step){context.moveTo(x,181);context.lineTo(x,603);}for(let y=192;y<603;y+=step){context.moveTo(180,y);context.lineTo(1100,y);}context.stroke();}
    context.fillStyle="#8c7c69";for(const wall of route.walls)context.fillRect(...wall);
    for(const item of [...items].sort((left,right)=>left.z-right.z||left.y-right.y)){
      context.save();context.translate(item.x,item.y);context.rotate(item.angle*Math.PI/180);context.scale(item.flip_x?-1:1,item.flip_y?-1:1);
      const picture=image(item.asset);if(picture.complete&&picture.naturalWidth)context.drawImage(picture,-item.width/2,-item.height/2,item.width,item.height);
      context.strokeStyle=route.blocked.includes(item.id)?"#ff4f4f":"#fff2a1";
      if(selected.includes(item.id)||route.blocked.includes(item.id))context.strokeRect(-item.width/2,-item.height/2,item.width,item.height);
      if(item.solid){context.strokeStyle="#ff626299";context.strokeRect(-item.collision.width/2,-item.collision.height/2,item.collision.width,item.collision.height);}
      if(item.effect&&item.effect.kind!=="none"){context.fillStyle="#82e9f0";context.beginPath();context.arc(item.effect.x,item.effect.y,5*item.effect.scale,0,Math.PI*2);context.fill();}
      context.restore();
    }
    context.fillStyle=route.entryBlocked?"#ff4f4f":"#85d99c";context.fillRect(620,555,40,22);
    get("routes").textContent=(preview?"ŞABLON ÖNİZLEMESİ · ":"")+(route.entryBlocked?"GİRİŞ KAPALI":route.blocked.length?`${route.blocked.length} etkileşim noktasına kapıdan ulaşılamıyor`:"Giriş ve etkileşim yolları açık");
    get("routes").style.color=route.entryBlocked||route.blocked.length?"#ff7777":"#a5dca9";
  }
  function sync(){
    const item=current();get("objects").replaceChildren();
    for(const entry of list()){const option=new Option(entry.asset.split("/").pop()+" · "+entry.behavior,entry.id);option.selected=selected.includes(entry.id);get("objects").add(option);}
    for(const field of Object.keys(fields)){get(field).disabled=!item;if(item)get(field).value=field.startsWith("collision_")?item.collision[field.slice(10)]:field.startsWith("effect_")?(item.effect||{x:0,y:0,scale:1})[field.slice(7)]:item[field];}
    for(const field of ["flip_x","flip_y","solid"]){get(field).disabled=!item;get(field).checked=Boolean(item?.[field]);}
    get("render-layer").disabled=!item;
    get("render-layer").value=item?layerModel.infer(item):"object";
    get("behavior").value=item?.behavior||"decor";get("effect").value=item?.effect?.kind||"none";get("effect-enabled").checked=item?.effect?.enabled!==false;
    get("undo").disabled=!history.past.length;get("redo").disabled=!history.future.length;get("apply-template").disabled=!preview;draw();
  }
  for(const [field,range] of Object.entries(fields)){
    const label=document.createElement("label");label.textContent=range[2]+" ";
    const input=document.createElement("input");input.id=field;input.type="number";input.min=range[0];input.max=range[1];input.step=field==="effect_scale"?"0.1":"1";label.append(input);get("fields").append(label);
    input.onchange=()=>{if(!current())return;const id=current().id,value=Math.max(range[0],Math.min(range[1],Number(input.value)||0));change(items=>{const item=items.find(entry=>entry.id===id);if(field.startsWith("collision_"))item.collision[field.slice(10)]=value;else if(field.startsWith("effect_"))effect(item)[field.slice(7)]=value;else item[field]=value;});};
  }
  const captions={decor:"Dekor",bookshelf:"Kitaplık",seat:"Oturak",fireplace:"Şömine",door:"Gizli geçit",altar:"Ayin masası",bed:"Yatak"};
  for(const behavior of InteriorSchema.behaviors)get("behavior").add(new Option(captions[behavior]||behavior,behavior));
  for(const field of ["behavior","flip_x","flip_y","solid"])get(field).onchange=()=>{if(current()){const id=current().id,value=field==="behavior"?get(field).value:get(field).checked;change(items=>items.find(item=>item.id===id)[field]=value);}};
  get("render-layer").onchange=()=>{
    const target=current();if(!target)return;
    const id=target.id,layer=get("render-layer").value;
    change(items=>{const element=items.find(x=>x.id===id);element.layer=layer;if(layer!=="object")element.solid=false;});
  };
  get("fix-layers").onclick=()=>{
    if(!list().length)return notice("Odada nesne bulunamadı.");
    change(items=>{for(const item of items){item.layer=layerModel.infer(item);if(item.layer!=="object")item.solid=false;}});
    notice("Katmanlar düzenlendi. Halı/duvar/tavan nesnelerinin çarpışması kapatıldı. Kaydet'e bas.");
  };
  get("effect").onchange=()=>{if(current()){const id=current().id,value=get("effect").value;change(items=>effect(items.find(item=>item.id===id)).kind=value);}};
  get("effect-enabled").onchange=()=>{if(current()){const id=current().id,value=get("effect-enabled").checked;change(items=>effect(items.find(item=>item.id===id)).enabled=value);}};
  get("objects").onchange=()=>{selected=Array.from(get("objects").selectedOptions,option=>option.value);sync();};
  async function refresh(){
    try{
      const response=await fetch("/asset-index");if(!response.ok)throw Error();
      const assets=await response.json();get("assets").replaceChildren();const query=get("search").value.toLowerCase();
      for(const asset of assets.filter(entry=>entry.name.toLowerCase().includes(query))){
        const button=document.createElement("button"),picture=document.createElement("img");picture.src=asset.url;picture.loading="lazy";button.append(picture,document.createTextNode(asset.name));
        button.onclick=()=>{if(list().length>=100)return notice("En fazla 100 nesne.");const id="object_"+crypto.randomUUID();change(items=>items.push({id,asset:asset.path,x:640,y:380,width:100,height:80,angle:0,z:0,layer:layerModel.infer({asset:asset.path}),flip_x:false,flip_y:false,solid:false,collision:{width:80,height:40},behavior:"decor"}));selected=[id];sync();};get("assets").append(button);
      }notice(assets.length+" PNG tarandı.");
    }catch{notice("node tools/asset-studio.cjs çalıştır; http://127.0.0.1:8765 adresini aç.");}
  }
  function point(event){const rect=canvas.getBoundingClientRect();return {x:(event.clientX-rect.left)*1280/rect.width,y:(event.clientY-rect.top)*720/rect.height};}
  canvas.onpointerdown=event=>{
    if(preview)return;
    const at=point(event),item=[...list()].sort((left,right)=>right.z-left.z||right.y-left.y).find(entry=>{const angle=-entry.angle*Math.PI/180,dx=at.x-entry.x,dy=at.y-entry.y;return Math.abs(dx*Math.cos(angle)-dy*Math.sin(angle))<=entry.width/2&&Math.abs(dx*Math.sin(angle)+dy*Math.cos(angle))<=entry.height/2;});
    if(!item){selected=[];sync();return;}
    if(event.shiftKey||event.ctrlKey){selected=selected.includes(item.id)?selected.filter(id=>id!==item.id):[...selected,item.id];sync();return;}
    if(!selected.includes(item.id))selected=[item.id];
    drag={at,original:list().filter(entry=>selected.includes(entry.id)).map(entry=>({id:entry.id,x:entry.x,y:entry.y})),checkpoint:false};canvas.setPointerCapture(event.pointerId);sync();
  };
  canvas.onpointermove=event=>{
    if(!drag)return;const at=point(event),first=drag.original[0];if(!first)return;
    if(!drag.checkpoint){history.checkpoint();drag.checkpoint=true;edited=true;}
    const step=get("grid").checked?Number(get("grid-size").value):0;
    let dx=model.snap(first.x+at.x-drag.at.x,step)-first.x,dy=model.snap(first.y+at.y-drag.at.y,step)-first.y;
    dx=Math.max(...drag.original.map(item=>200-item.x),Math.min(dx,...drag.original.map(item=>1080-item.x)));
    dy=Math.max(...drag.original.map(item=>220-item.y),Math.min(dy,...drag.original.map(item=>560-item.y)));
    for(const original of drag.original){const item=list().find(entry=>entry.id===original.id);item.x=original.x+dx;item.y=original.y+dy;}draw();
  };
  canvas.onpointerup=canvas.onpointercancel=()=>{drag=null;sync();};
  function undo(){history.undo();preview=null;selected=[];edited=true;sync();}
  function redo(){history.redo();preview=null;selected=[];edited=true;sync();}
  function duplicate(){const additions=model.duplicate(list(),selected,()=> "object_"+crypto.randomUUID());if(!additions.length)return;if(list().length+additions.length>100)return notice("En fazla 100 nesne.");change(items=>items.push(...additions));selected=additions.map(item=>item.id);sync();}
  get("undo").onclick=undo;get("redo").onclick=redo;get("duplicate").onclick=duplicate;
  get("align").onchange=()=>{if(get("align").value){const mode=get("align").value;change((items,data)=>data.rooms[room]=model.align(items,selected,mode));get("align").value="";}};
  get("remove").onclick=()=>change((items,data)=>{data.rooms[room]=items.filter(item=>!selected.includes(item.id));selected=[];});
  get("load-room").onclick=()=>{const next=get("room").value.trim();if(!/^[a-zA-Z0-9_.-]{1,120}$/.test(next)||["__proto__","constructor","prototype"].includes(next))return notice("Geçersiz oda kimliği.");room=next;selected=[];preview=null;sync();};
  for(const item of model.templates)get("template").add(new Option(item.name,item.id));
  get("preview-template").onclick=()=>{preview=model.instantiate(get("template").value,()=>crypto.randomUUID());sync();};
  get("cancel-preview").onclick=()=>{preview=null;sync();};
  get("apply-template").onclick=()=>{if(!preview)return;if(list().length&&!window.confirm("Bu odanın stüdyo döşemesi değiştirilecek. Geri alabilirsin. Devam?"))return;const additions=preview;change((items,data)=>data.rooms[room]=additions);selected=[];sync();};
  for(const key of ["grid","grid-size","building"])get(key).onchange=draw;
  window.addEventListener("keydown",event=>{if(!(event.ctrlKey||event.metaKey)||["INPUT","TEXTAREA","SELECT"].includes(event.target.tagName))return;const key=event.key.toLowerCase();if(!["z","y","d"].includes(key))return;event.preventDefault();if(key==="d")duplicate();else if(key==="y"||event.shiftKey)redo();else undo();});
  get("refresh").onclick=refresh;get("search").onchange=refresh;
  get("import").onchange=async()=>{
 try{
  const file=get("import").files[0];if(!file||file.size>2000000)throw Error("Dosya en fazla 2 MB.");
  const parsed=JSON.parse(await file.text()),data=parsed.documents?.interiors||parsed,errors=InteriorSchema.validate(data);
  if(errors.length)throw Error(errors.join("\n"));
  if(!window.confirm("Dosyadaki odalar taslağa eklensin mi? Diğer odalar korunacak."))return;
  history.change(doc=>{doc.rooms??={};for(const [id,items] of Object.entries(data.rooms))doc.rooms[id]=structuredClone(items);});
  selected=[];preview=null;edited=true;sync();notice("Oda içe aktarıldı. Şimdi KAYDET'e bas.");
 }catch(error){notice(error.message);}
 get("import").value="";
};
  get("save-bottom").onclick=()=>get("save").click();
get("save").onclick=async()=>{
 const control=get("save");
 try{
  if(preview)throw Error("Şablon önizlemesini önce uygula veya kapat.");
  const errors=InteriorSchema.validate(history.data);
  if(errors.length)throw Error(errors.join(" / "));
  const routes=model.routes(list(),get("building").value);
  if(routes.entryBlocked||routes.blocked.length)throw Error("Giriş veya etkileşim yolu kapalı. Nesneleri düzelt.");
  control.disabled=true;notice("Oda kaydediliyor…");
  const result=await StudioSave.save("interiors",history.data,room);
  edited=false;
  notice("KAYDEDİLDİ ✓ "+result.path+" · Oda eşyaları projeye yazıldı; yedek alındı.");
 }catch(error){notice("KAYDEDİLEMEDİ: "+error.message);}
 finally{control.disabled=false;}
};
get("export").onclick=()=>{
    const revision=Number(get("revision").value),packet={bridge_version:2,parent_revision:revision,revision:revision+1,documents:{interiors:history.data}},errors=ToolkitBridge.validate(packet,revision);if(errors.length)return notice(errors.join("\n"));
    const route=model.routes(list(),get("building").value);if((route.entryBlocked||route.blocked.length)&&!window.confirm("Geçiş yolu kapalı. Uyarıya rağmen dışa aktarılsın mı?"))return;
    const blob=new Blob([JSON.stringify(packet,null,2)],{type:"application/json"});if(blob.size>2000000)return notice("Paket 2 MB sınırını aşıyor.");const url=URL.createObjectURL(blob),anchor=document.createElement("a");anchor.href=url;anchor.download="interiors-bridge.json";anchor.click();URL.revokeObjectURL(url);
  };
  Promise.all([StudioSave.load("interiors"),fetch("/content/living/bridge-revision.json").then(response=>response.json()).catch(()=>({revision:0}))]).then(([data,revision])=>{if(!edited&&!InteriorSchema.validate(data).length)history.data=data;get("revision").value=revision.revision;sync();}).catch(()=>{});
  window.addEventListener("beforeunload",event=>{if(edited){event.preventDefault();event.returnValue="";}});
  refresh();sync();
})();
