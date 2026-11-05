(()=>{
  "use strict";
  const get=id=>document.getElementById(id),canvas=get("canvas"),context=canvas.getContext("2d"),model=StudioModel,mesh=InteriorWarp;
  const history=new model.History({schema_version:1,rooms:{}});
  let persistedInteriors=null;
  const draftKey="interior-studio-unsaved-v1";
  function preserveDraft(){try{localStorage.setItem(draftKey,JSON.stringify({document:history.data,baseline:persistedInteriors,room,updated:Date.now()}));}catch{}}
  const roomChanged=(a,b,key)=>["rooms","room_plans","collision_paths","window_lights"].some(field=>JSON.stringify(a?.[field]?.[key])!==JSON.stringify(b?.[field]?.[key]));
  let room=get("room").value,selected=[],drag=null,meshDrag=null,warpMode=false,preview=null,edited=false,collisionDrag=null,collisionSerial=0,seatMode="off",seatDrag=null;
  if(window.location&&typeof URLSearchParams!=="undefined"){
    const requested=new URLSearchParams(window.location.search).get("room");
    if(requested&&/^[a-zA-Z0-9_.-]{1,120}$/.test(requested)){
      room=requested;get("room").value=requested;get("house-floor").value=/\.floor_1$/.test(requested)?"1":"0";
    }
  }
  const images=new Map();
  // Keep asset search beside the canvas even while the material controls scroll.
  const assetAside=get("assets").parentElement;
  for(const id of ["refresh","search"])assetAside.insertBefore(get(id),get("assets"));
  let sampleFloor=null,sampleItems=null,roomFloor=null,replaceAssetId=null;
  get("sample-house").onclick=async()=>{
    const doc=await fetch("/content/living/floorplans.json").then(r=>r.json());
    sampleFloor=doc.plans["anatolian_"+(get("sample-house-type")?.value||"1")].floors[Number(get("house-floor")?.value||0)];
    sampleItems=[]; // House shells start empty; explicit furnishing templates remain available.
    preview=sampleItems;draw();notice("Örnek köy evi: aynı kat planı oyunda EVLERI_DENE.bat ile açılır. Önizlemeyi kapat mevcut döşemene döner; bu örnek kaydını değiştirmez.");
  };
  let resizeDrag=null,selectedSeat=null,lightPlacement=false,lightDrag=null;
  const lightGeometry=item=>({...item,warp:undefined});
  const resizeHandles=[[-1,-1],[0,-1],[1,-1],[-1,0],[1,0],[-1,1],[0,1],[1,1]];
  const handlePoint=(item,handle)=>mesh.project({...item,flip_x:false,flip_y:false},[handle[0]*item.width/2,handle[1]*item.height/2]);
  function automaticBoxes(item){
    const floor=layerModel.infer(item)==="floor";
    const count=floor?Math.min(get("building").value==="mescit"?1:Math.max(1,Math.min(6,Number(item.seat_count)||1)),Math.max(1,Math.floor(item.width/38))):1;
    const stride=Math.min(56,item.width/count);
    return Array.from({length:count},(_,index)=>({x:floor?(index-(count-1)/2)*stride:0,y:0,width:Math.min(20,item.width/count),height:Math.min(20,item.height)}));
  }
  // Same room-backplate texture and coordinates as V07Home.gd/InteriorBackplate.gd.
  // This preview intentionally keeps all project files untouched until Save.
  const gameRoom=new Image(),testActor=new Image();
  const avatar={x:640,y:565};
  gameRoom.onload=()=>draw();gameRoom.src="/assets/packs/lodge-demo/room.png";
  testActor.onload=()=>draw();testActor.src="/assets/characters/generated/adult.png";
  const layerModel={
    infer(item){
      if(["floor","wall","object","ceiling"].includes(item.layer))return item.layer;
      const name=(item.asset||"").split("/").pop().toLowerCase();
      if(["hali","halı","kilim","seccade","minder","cushion","carpet","rug","floor","zemin","tile"].some(v=>name.includes(v)))return "floor";
      if(["avize","chandelier","sarkit","asma_kandil","pendant"].some(v=>name.includes(v)))return "ceiling";
      if(["mihrap","duvar","vitray","pencere","window","hat_levha","wall_","sconce","mumluk"].some(v=>name.includes(v)))return "wall";
      return "object";
    }
  };
  const fields={x:[120,1160,"Yatay konum"],y:[55,620,"Dikey konum"],width:[16,400,"Genişlik"],height:[16,400,"Yükseklik"],angle:[-180,180,"Açı"],z:[-20,20,"Çizim sırası"],collision_width:[1,400,"Çarpışma eni"],collision_height:[1,400,"Çarpışma boyu"],effect_x:[-200,200,"Efekt X"],effect_y:[-200,200,"Efekt Y"],effect_scale:[0.1,4,"Efekt ölçeği"],effect_intensity:[0,5,"Işık şiddeti"]};
  const list=()=>history.data.rooms[room]||[];
  const current=()=>list().find(item=>selected.includes(item.id));
  const notice=text=>get("notice").textContent=text;
  const effect=item=>item.effect||(item.effect={kind:"none",x:0,y:0,scale:1,intensity:1,enabled:true});
  function change(action){edited=true;preview=null;history.change(data=>{data.rooms[room]??=[];action(data.rooms[room],data);});preserveDraft();sync();}
  function image(asset){
    if(!images.has(asset)){const picture=new Image();picture.onload=draw;picture.onerror=()=>notice("Görsel bulunamadı: "+asset);picture.src="/"+asset.slice(6).split("/").map(encodeURIComponent).join("/");images.set(asset,picture);}
    return images.get(asset);
  }
  function draw(){
    const items=preview||list(),route=model.routes(items,get("building").value,history.data.collision_paths?.[room]||[]);
    const sample=sampleFloor&&preview===sampleItems;
    let floorPlan=sample?sampleFloor:roomFloor;
    const stairs=items.filter(i=>i.behavior==="stair");
    if(floorPlan&&stairs.length)floorPlan={...floorPlan,stairs:stairs.map(i=>({rect:[i.x-i.width/2,i.y-i.height/2,i.width,i.height],target:i.target_floor,custom:true}))};
    const gameMode=Boolean(floorPlan)||Boolean(get("game-view").checked);
    context.clearRect(0,0,1280,720);
    context.fillStyle=gameMode?"#10151a":"#382d22";context.fillRect(0,0,1280,720);
    const backdrop=floorPlan?.presentation?image(get("house-night")?.checked&&floorPlan.presentation.night_backplate?floorPlan.presentation.night_backplate:floorPlan.presentation.backplate):gameRoom;
    if(gameMode&&backdrop.complete&&backdrop.naturalWidth){
      // Godot backplate exactly: ROOM(165,115,950,500) + (0,-40) + (0,40).
      context.drawImage(backdrop,165,75,950,540);
      context.fillStyle="#1b2025";context.fillRect(18,12,1244,54);
      context.fillRect(18,640,1244,64);
    }else{
      context.fillStyle="#594735";context.fillRect(165,115,950,500);
      context.fillStyle="#4b4c44";context.fillRect(155,83,970,82);
    }
    if(get("building").value!=="house"){
      const area={x:470,y:260,w:340,h:270};
      context.fillStyle={mescit:"#486858",dergah:"#714442",tekke:"#46566a",village_house:"#78634c"}[get("building").value]||"#78634c";
      // Godot overlays this floor design only when no room backplate exists.
      if(!gameMode||!gameRoom.naturalWidth)context.fillRect(area.x,area.y,area.w,area.h);
    }
    if(!floorPlan){context.fillStyle="#8c7c69";for(const wall of route.walls)context.fillRect(...wall);}
    const authoredBoxes=item=>Array.isArray(item.seat_boxes)?item.seat_boxes:null;
    const boxCorners=box=>[
      [box.x-box.width/2,box.y-box.height/2],
      [box.x+box.width/2,box.y-box.height/2],
      [box.x+box.width/2,box.y+box.height/2],
      [box.x-box.width/2,box.y+box.height/2]
    ];
    const seatLocations=item=>{
      if(item.seatable===false||(!item.seatable&&item.behavior!=="seat"))return [];
      if(authoredBoxes(item))return authoredBoxes(item).map(box=>{const [x,y]=mesh.project(item,[box.x,box.y]);return {x,y};});
      const floor=layerModel.infer(item)==="floor",requested=get("building").value==="mescit"?1:Math.max(1,Math.min(6,Number(item.seat_count)||1));
      const count=floor?Math.min(requested,Math.max(1,Math.floor(item.width/38))):1;
      const rotation=(Number(item.angle)||0)*Math.PI/180;
      const stride=Math.min(56,item.width/count);
      return Array.from({length:count},(_,i)=>{
        const dx=floor?(i-(count-1)/2)*stride:0;
        return {x:item.x+dx*Math.cos(rotation),y:item.y+dx*Math.sin(rotation)};
      });
    };
    const drawItem=item=>{
      context.save();
      context.translate(item.x,item.y);
      context.rotate(item.angle*Math.PI/180);
      context.scale(item.flip_x?-1:1,item.flip_y?-1:1);
      const pic=image(item.asset),layer=layerModel.infer(item);
      if(item.behavior==="standing"){context.fillStyle="rgba(70,170,190,.5)";context.fillRect(-16,-16,32,32);context.fillStyle="#fff";context.font="22px sans-serif";context.fillText(["↓","←","→","↑","↘","↙","↗","↖"][item.seat_facing??3],-10,7);}
      if(get("ceiling-fade").checked&&layer==="ceiling")context.globalAlpha=0.38;
      if(item.behavior!=="standing"&&pic.complete&&pic.naturalWidth){
        if(Array.isArray(item.warp)&&mesh.valid(item.warp))mesh.draw(context,pic,item);
        else context.drawImage(pic,-item.width/2,-item.height/2,item.width,item.height);
      }
      if(selected.includes(item.id)||route.blocked.includes(item.id)){
        context.strokeStyle=route.blocked.includes(item.id)?"#ff4f4f":"#fff2a1";
        context.lineWidth=2;
        context.strokeRect(-item.width/2,-item.height/2,item.width,item.height);
      }
      if(item.solid&&layer==="object"){
        context.strokeStyle="#ff626299";
        context.strokeRect(-item.collision.width/2,-item.collision.height/2,item.collision.width,item.collision.height);
      }
      if(item.effect&&item.effect.kind!=="none"){
        context.fillStyle="#82e9f0";context.beginPath();
        context.arc(item.effect.x,item.effect.y,5*item.effect.scale,0,Math.PI*2);context.fill();
      }
      context.restore();
    };
    const drawActor=()=>{
      if(!get("actor-preview").checked)return;
      context.save();
      context.fillStyle="#161c2188";context.beginPath();context.ellipse(avatar.x,avatar.y,16,6,0,0,Math.PI*2);context.fill();
      if(testActor.complete&&testActor.naturalWidth){
        const cw=testActor.naturalWidth/4,ch=testActor.naturalHeight/4;
        context.drawImage(testActor,0,0,cw,ch,avatar.x-32,avatar.y-60,64,64);
      }else{
        context.fillStyle="#b88e64";context.beginPath();context.arc(avatar.x,avatar.y-35,9,0,Math.PI*2);context.fill();
        context.fillStyle="#448c71";context.fillRect(avatar.x-10,avatar.y-26,20,26);
      }
      context.fillStyle="#ecdfb0";context.font="13px system-ui";
      context.fillText("KARAKTER ÖNİZLEME",avatar.x+20,avatar.y-52);
      context.restore();
    };
    const type=key=>items.filter(item=>layerModel.infer(item)===key).sort((a,b)=>(a.z||0)-(b.z||0)||a.y-b.y);
    window.RoomMaterials?.draw(context,floorPlan);if(!floorPlan)window.WindowLights?.draw(context);
    else {
      const style=floorPlan.presentation;
      for(const [x,y,w,h] of (style.baked_shell?[]:floorPlan.walls)){
        context.fillStyle="rgba(0,0,0,.22)";context.fillRect(x-3,y+4,style.wall_width+7,h);
        context.fillStyle=style.partition_color;context.fillRect(x-9,y,style.wall_width,h);
        context.strokeStyle=style.timber_color;context.lineWidth=5;context.strokeRect(x-9,y,style.wall_width,h);
        context.fillStyle=style.timber_color;for(const end of [y,y+h-8])context.fillRect(x-12,end,style.wall_width+6,8);
      }
      for(const [x,windowY] of floorPlan.windows){
        if(!style.window_panes){context.fillStyle="rgba(255,230,173,.24)";context.fillRect(x-24,105,48,52);}
        for(const room of floorPlan.rooms){
          const [rx,ry,rw,rh]=room.rect;if(x<rx||x>rx+rw||ry>windowY+45)continue;
          context.save();context.beginPath();context.rect(rx,ry,rw,rh);context.clip();
          const slant=floorPlan.presentation?.window_slant??.48,length=310;
          for(let strip=0;strip<4;strip++)for(let segment=0;segment<24;segment++){
            const t=segment/24,n=(segment+1)/24,ax=x-40+strip*22+length*t*slant,ay=ry+length*t,bx=x-40+strip*22+length*n*slant,by=ry+length*n;
            context.fillStyle=`rgba(255,229,170,${.28*.75*Math.pow(1-t,1.6)})`;
            context.beginPath();context.moveTo(ax,ay);context.lineTo(ax+17,ay);context.lineTo(bx+17,by);context.lineTo(bx,by);context.closePath();context.fill();
          }
          context.restore();
        }
      }
    }
    for(const stair of floorPlan?.stairs||[]){
      const [x,y,w,h]=stair.rect;
      if(!stair.baked&&!stair.custom){const img=image("res://assets/packs/multiroom/stairs.png");if(img.complete&&img.naturalWidth)context.drawImage(img,x,y,w,h);}
      context.save();context.strokeStyle="#ffd578";context.setLineDash([5,3]);context.strokeRect(x,y,w,h);context.fillStyle="#ffe5a6";context.font="14px system-ui";
      context.fillText(stair.target===0?"↓ Alt kata · E":"↑ Üst kata · E",x,y-7);context.restore();
    }
    type("floor").forEach(drawItem);
    type("wall").forEach(drawItem);
    const props=type("object").sort((a,b)=>(a.z||0)-(b.z||0)||(a.y+a.collision.height/2)-(b.y+b.collision.height/2));
    let actorDrawn=false;
    for(const item of props){
      if(!actorDrawn&&avatar.y<item.y+item.collision.height/2){drawActor();actorDrawn=true;}
      drawItem(item);
    }
    if(!actorDrawn)drawActor();
    type("ceiling").forEach(drawItem);
    if(get("show-seats").checked&&!preview){
      context.save();context.font="bold 13px system-ui";context.textAlign="center";
      for(const item of items){
        for(const [i,p] of seatLocations(item).entries()){
          context.beginPath();context.arc(p.x,p.y,11,0,Math.PI*2);
          context.fillStyle=selectedSeat?.id===item.id&&selectedSeat.index===i?"#b57422":"rgba(29,107,96,.82)";context.fill();
          context.strokeStyle="#e8d88d";context.lineWidth=1.5;context.stroke();
          const facing=Number.isInteger(item.seat_facing)?item.seat_facing:(get("building").value==="mescit"?3:0);
          const arrows=["↓","←","→","↑","↘","↙","↗","↖"];
          context.fillStyle="#fff";context.fillText(String(i+1),p.x,p.y+4);
          context.fillStyle="#f1dc7f";context.font="bold 19px system-ui";
          context.fillText(arrows[facing],p.x,p.y-17);
          context.font="bold 13px system-ui";
        }
      }
      context.restore();
    }
    if(get("show-seats").checked||seatMode!=="off"){
      context.save();context.lineWidth=2;
      for(const item of items){
        if(!authoredBoxes(item)||!selected.includes(item.id)&&seatMode!=="off")continue;
        const boxes=authoredBoxes(item);
        for(const box of boxes){
          const corners=boxCorners(box).map(q=>mesh.project(item,q));
          context.beginPath();corners.forEach(([x,y],i)=>i?context.lineTo(x,y):context.moveTo(x,y));context.closePath();
          context.fillStyle="rgba(32,154,115,.19)";context.fill();
          context.strokeStyle=selected.includes(item.id)?"#ffe08a":"#72bda2";context.stroke();
        }
      }
      if(seatDrag&&seatDrag.preview){
        const item=list().find(entry=>entry.id===seatDrag.itemId);
        if(item){
          const corners=boxCorners(seatDrag.preview).map(q=>mesh.project(item,q));
          context.beginPath();corners.forEach(([x,y],i)=>i?context.lineTo(x,y):context.moveTo(x,y));context.closePath();
          context.fillStyle="rgba(255,220,110,.25)";context.fill();
          context.strokeStyle="#ffca55";context.stroke();
        }
      }
      context.restore();
    }
    if(typeof CollisionPaint!=="undefined"&&(get("collision-view").checked||["draw","erase"].includes(get("collision-tool").value)))CollisionPaint.draw(context,history.data.collision_paths?.[room]||[],"",collisionDrag?.stroke||null);
    // Nine draggable 2D handles: corners, edges and centre.
    if(warpMode&&selected.length===1){
      const active=current();
      if(active){
        const points=mesh.input(active).map(p=>mesh.project(active,p));
        context.save();context.lineWidth=1.5;context.strokeStyle="#66f2df";
        for(let y=0;y<3;y++){context.beginPath();for(let x=0;x<3;x++){const p=points[y*3+x];if(x===0)context.moveTo(...p);else context.lineTo(...p);}context.stroke();}
        for(let x=0;x<3;x++){context.beginPath();for(let y=0;y<3;y++){const p=points[y*3+x];if(y===0)context.moveTo(...p);else context.lineTo(...p);}context.stroke();}
        points.forEach((p,i)=>{context.fillStyle=i===4?"#ffda78":"#5de0d4";context.fillRect(p[0]-6,p[1]-6,12,12);context.strokeStyle="#152125";context.strokeRect(p[0]-6,p[1]-6,12,12);});
        context.restore();
      }
    }
    // Technical overlays are always on top; turn them off for a clean scene.
    if(!preview&&!warpMode&&seatMode==="off"&&get("collision-tool").value==="off"&&selected.length===1){
      const active=current();
      if(active){context.save();context.fillStyle="#ffe08a";context.strokeStyle="#1b2025";
        for(const handle of resizeHandles){const [x,y]=handlePoint(active,handle);context.fillRect(x-5,y-5,10,10);context.strokeRect(x-5,y-5,10,10);}
        context.restore();
      }
    }
    context.strokeStyle=gameMode?"#d8ba7955":"#967b51";
    context.strokeRect(180,181,920,422);
    if(get("grid").checked){
      const step=Number(get("grid-size").value);context.strokeStyle="#ffffff22";context.beginPath();
      for(let x=192;x<1100;x+=step){context.moveTo(x,181);context.lineTo(x,603);}
      for(let y=192;y<603;y+=step){context.moveTo(180,y);context.lineTo(1100,y);}
      context.stroke();
    }
    const switchItem=current();
    if(switchItem?.behavior==="light_switch"&&switchItem.switch_area){const r=switchItem.switch_area;context.save();context.strokeStyle="#66e5ff";context.lineWidth=2;context.strokeRect(r.x,r.y,r.width,r.height);for(const lamp of list()){if(lamp.switchable&&lamp.effect?.kind==="light"&&lamp.effect.enabled&&lamp.behavior!=="fireplace"&&lamp.x>=r.x&&lamp.x<r.x+r.width&&lamp.y>=r.y&&lamp.y<r.y+r.height){context.strokeRect(lamp.x-lamp.width/2,lamp.y-lamp.height/2,lamp.width,lamp.height);}}context.restore();}
    context.fillStyle=route.entryBlocked?"#ff4f4f":"#85d99c";
    context.fillRect(620,555,40,22);
    get("routes").textContent=(preview?"ŞABLON ÖNİZLEMESİ · ":"")+
      (route.entryBlocked?"GİRİŞ KAPALI":route.blocked.length?`${route.blocked.length} etkileşim noktasına kapıdan ulaşılamıyor`:"Giriş ve etkileşim yolları açık")+
      " · "+(gameMode?"Oyun arka planı açık":"Düz düzenleme modu")+
      " · Halılar altta / avizeler üstte";
    get("routes").style.color=route.entryBlocked||route.blocked.length?"#ff7777":"#a5dca9";
  }
  function sync(){
    const sw=current();
    get("switchable").disabled=!sw;get("switchable").checked=!!sw?.switchable;
    get("switch-area").disabled=sw?.behavior!=="light_switch";
    get("switch-status").textContent=sw?.behavior==="light_switch"?"Alan çiz; yalnızca işaretli alevsiz ışıklar bağlanır.":"Önce anahtar PNG’sini seç; davranışını Işık anahtarı yap.";
    window.WindowLights?.sync();
    const item=current();get("objects").replaceChildren();
    get("quick-order").disabled=!item;get("quick-order").value=String(item?.z===20?20:item?.z===-20?-20:0);
    get("toggle-light").disabled=!item;get("toggle-light").checked=Boolean(item?.effect?.enabled&&["light","candle"].includes(item.effect.kind));
    get("place-light").disabled=!get("toggle-light").checked;
    for(const entry of list()){const option=new Option(entry.asset.split("/").pop()+" · "+entry.behavior,entry.id);option.selected=selected.includes(entry.id);get("objects").add(option);}
    for(const field of Object.keys(fields)){get(field).disabled=!item;if(item)get(field).value=field.startsWith("collision_")?item.collision[field.slice(10)]:field.startsWith("effect_")?({...{x:0,y:0,scale:1,intensity:1},...item.effect})[field.slice(7)]:item[field];}
    const canSit=Boolean(item&&(item.seatable??item.behavior==="seat"));
    for(const field of ["flip_x","flip_y","solid","seatable"]){get(field).disabled=!item;get(field).checked=field==="seatable"?canSit:Boolean(item?.[field]);}
    get("seat-count").disabled=!canSit;get("seat-count").value=item?.seat_count||1;
    get("seat-facing").disabled=!canSit&&item?.behavior!=="standing";
    get("seat-facing").value=item&&Number.isInteger(item.seat_facing)?String(item.seat_facing):"auto";
    get("seat-box-status").textContent=item?(Array.isArray(item.seat_boxes)?item.seat_boxes.length+" elle çizilmiş kutu · her birine 1 NPC": "Otomatik oturma · kutu çizerek konumları sen belirle"):"Önce bir mobilya, minder veya halı PNG'si seç.";
    get("render-layer").disabled=!item;
    get("render-layer").value=item?layerModel.infer(item):"object";
    get("behavior").value=item?.behavior||"decor";get("effect").value=item?.effect?.kind||"none";get("effect-enabled").checked=item?.effect?.enabled!==false;
    get("stair-target").disabled=!current()||current().behavior!=="stair";if(current()?.behavior==="stair")get("stair-target").value=current().target_floor;get("undo").disabled=!history.past.length;get("redo").disabled=!history.future.length;get("apply-template").disabled=!preview;draw();
  }
  for(const [field,range] of Object.entries(fields)){
    const label=document.createElement("label");label.textContent=range[2]+" ";
    const input=document.createElement("input");input.id=field;input.type="number";input.min=range[0];input.max=range[1];input.step=field.startsWith("effect_")?"0.1":"1";label.append(input);get("fields").append(label);
    input.onchange=()=>{if(!current())return;const id=current().id,value=Math.max(range[0],Math.min(range[1],Number(input.value)||0));change(items=>{const item=items.find(entry=>entry.id===id);if(field.startsWith("collision_"))item.collision[field.slice(10)]=value;else if(field.startsWith("effect_"))effect(item)[field.slice(7)]=value;else if(["width","height"].includes(field)){
      const original=item[field],ratio=value/original;
      if(Array.isArray(item.warp))item.warp=mesh.scaled(item.warp,field==="width"?ratio:1,field==="height"?ratio:1);
      if(Array.isArray(item.seat_boxes))for(const box of item.seat_boxes){
        if(field==="width"){
          box.width=Math.max(8,Math.min(value,Math.round(box.width*ratio*10)/10));
          box.x=Math.max(-value/2+box.width/2,Math.min(value/2-box.width/2,Math.round(box.x*ratio*10)/10));
        }else{
          box.height=Math.max(8,Math.min(value,Math.round(box.height*ratio*10)/10));
          box.y=Math.max(-value/2+box.height/2,Math.min(value/2-box.height/2,Math.round(box.y*ratio*10)/10));
        }
      }
      item[field]=value;
    }else item[field]=value;});};
  }
  get("replace-asset").onclick=()=>{if(!current())return notice("Önce bir eşya seç.");replaceAssetId=current().id;notice("Soldaki kütüphaneden yeni PNG seç.");};
  get("stair-target").onchange=()=>{if(!current()||current().behavior!=="stair")return;const id=current().id;change(items=>items.find(i=>i.id===id).target_floor=Number(get("stair-target").value));};
  get("add-stair").onclick=()=>{
    const id="stair_"+Date.now(),target=/\.floor_1$/.test(room)?0:1;
    change(items=>items.push(model.furnitureDefaults({id,asset:"res://assets/packs/multiroom/stairs.png",behavior:"stair",target_floor:target,x:700,y:430,width:110,height:90,angle:0,z:0,layer:"object",solid:false,seatable:false,flip_x:false,flip_y:false,collision:{width:20,height:20}})));
    selected=[id];sync();notice("Merdiveni sürükle; PNG’sini değiştir. Kaydedince bu kattaki varsayılan merdivenin yerini alır.");
  };
  get("add-standing").onclick=()=>{
    const id="standing_"+Date.now();
    change(items=>items.push({id,asset:"res://assets/characters/generated/adult.png",behavior:"standing",x:640,y:480,width:32,height:32,angle:0,z:0,layer:"floor",solid:false,seatable:false,seat_facing:3,flip_x:false,flip_y:false,collision:{width:1,height:1}}));
    selected=[id];sync();notice("Ayakta dinleme noktası eklendi. Sürükle, ok yönünü seç; Delete siler, Ctrl+Z geri alır.");
  };
  const captions={decor:"Dekor",bookshelf:"Kitaplık",seat:"Oturak",fireplace:"Şömine",door:"Gizli geçit",altar:"Ayin masası",bed:"Yatak",standing:"Ayakta dinleme noktası",light_switch:"Işık anahtarı",stair:"Merdiven · kat değiştir"};
  for(const behavior of InteriorSchema.behaviors)get("behavior").add(new Option(captions[behavior]||behavior,behavior));
  for(const field of ["behavior","flip_x","flip_y","solid","seatable"])get(field).onchange=()=>{if(current()){const id=current().id,value=field==="behavior"?get(field).value:get(field).checked;change(items=>{const item=items.find(item=>item.id===id);item[field]=value;if(field==="behavior"&&value==="light_switch"){item.switch_area??={x:120,y:55,width:1040,height:565};item.seatable=false;item.solid=false;}if(field==="behavior"&&value==="stair")item.target_floor=/\.floor_1$/.test(room)?0:1;});}};
  get("seat-count").onchange=()=>{
    const active=current(),count=Number(get("seat-count").value);
    if(!active||!active.seatable||!Number.isInteger(count)||count<1||count>6){sync();return;}
    const id=active.id;change(items=>items.find(item=>item.id===id).seat_count=count);
  };
  get("seat-facing").onchange=()=>{
    const active=current(),value=get("seat-facing").value;
    if(!active||(active.behavior!=="standing"&&(active.seatable===false||(!active.seatable&&active.behavior!=="seat")))||!(value==="auto"||["0","1","2","3","4","5","6","7"].includes(value))){sync();return;}
    const id=active.id;
    change(items=>{const item=items.find(entry=>entry.id===id);if(value==="auto")delete item.seat_facing;else item.seat_facing=Number(value);});
  };
  get("all-prayer-facing").onclick=()=>{
    let adjusted=0;
    change(items=>{
      for(const item of items){
        if(!item.seatable||layerModel.infer(item)!=="floor")continue;
        if(item.seat_facing!==3){item.seat_facing=3;adjusted++;}
      }
    });
    notice(adjusted+" oturulabilir zemin PNG'sinin yönü mihraba ayarlandı. Yeşil noktaların üstündeki ↑ oklarına bak; sonra KAYDET.");
  };
  get("auto-seats").onclick=()=>{
    let count=0;
    change(items=>{
      for(const item of items){
        const basename=String(item.asset||"").split("/").pop().toLocaleLowerCase("tr-TR");
        if(!["minder","cushion","seccade","kilim","rug","carpet","hali","halı"].some(t=>basename.includes(t)))continue;
        item.seatable=true;item.layer="floor";item.solid=false;
        item.seat_count=1; // Each authored rug / seccade has its own single worship position.
        count++;
      }
    });
    notice(count+" minder / halı oturulabilir yapıldı. Oturma noktalarını kontrol edip KAYDET'e bas.");
  };
  get("show-seats").onchange=draw;
  get("quick-order").onchange=()=>{const active=current();if(!active)return;const id=active.id,value=Number(get("quick-order").value);change(items=>{
    for(const item of items)if(item.id!==id&&layerModel.infer(item)===layerModel.infer(active)&&item.z===value&&value!==0)item.z=value>0?19:-19;
    items.find(item=>item.id===id).z=value;
  });};
  get("toggle-light").onchange=()=>{const active=current();if(!active)return;const id=active.id,enabled=get("toggle-light").checked;
    change(items=>{const item=items.find(item=>item.id===id);item.effect={...effect(item),kind:enabled?"light":"none",enabled};});
    lightPlacement=enabled;seatMode="off";warpMode=false;get("collision-tool").value="off";
    notice(enabled?"Işık noktasını koymak için eşyanın istediğin yerine tıkla.":"Işık etkileşimi kaldırıldı.");
  };
  get("place-light").onclick=()=>{lightPlacement=true;seatMode="off";warpMode=false;get("collision-tool").value="off";notice("Işık noktasının yerini tıkla.");};
  function seatTool(mode){
    seatMode=seatMode===mode?"off":mode;
    seatDrag=null;
    get("collision-tool").value="off";
    warpMode=false;get("warp-mode").textContent="Şekli bük · 9 kontrol noktası";
    for(const [key,kind] of [["seat-box-draw","draw"],["seat-box-move","move"],["seat-box-erase","erase"]]){
      get(key).textContent=(seatMode===kind?"✓ ":"")+(kind==="draw"?"Oturma kutusu çiz":kind==="move"?"Kutuyu taşı":"Kutuyu sil");
    }
    draw();
  }
  get("seat-box-draw").onclick=()=>seatTool("draw");
  get("seat-box-move").onclick=()=>seatTool("move");
  get("seat-box-erase").onclick=()=>seatTool("erase");
  get("seat-box-auto").onclick=()=>{
    const active=current();if(!active)return notice("Önce bir eşya seç.");
    const id=active.id;
    change(items=>delete items.find(item=>item.id===id).seat_boxes);
    notice("Elle çizilen kutular kaldırıldı. Oturma noktaları otomatik hesaplanacak. Ctrl+Z geri al.");
  };
  const seatClamp=(value,min,max)=>Math.max(min,Math.min(max,value));
  const seatLocal=(item,at)=>mesh.unproject(item,at);
  const boxAt=(item,local)=>(item.seat_boxes||[]).findIndex(box=>Math.abs(local[0]-box.x)<=box.width/2&&Math.abs(local[1]-box.y)<=box.height/2);
  const seatBoxDraft=(item,start,end)=>{
    const w=item.width/2,h=item.height/2;
    const a=[seatClamp(start[0],-w+4,w-4),seatClamp(start[1],-h+4,h-4)];
    const b=[seatClamp(end[0],-w+4,w-4),seatClamp(end[1],-h+4,h-4)];
    let left=Math.min(a[0],b[0]),right=Math.max(a[0],b[0]),top=Math.min(a[1],b[1]),bottom=Math.max(a[1],b[1]);
    if(right-left<8){const mid=(left+right)/2;left=seatClamp(mid-6,-w,w-12);right=left+12;}
    if(bottom-top<8){const mid=(top+bottom)/2;top=seatClamp(mid-6,-h,h-12);bottom=top+12;}
    return {x:Math.round((left+right)/2*10)/10,y:Math.round((top+bottom)/2*10)/10,width:Math.round((right-left)*10)/10,height:Math.round((bottom-top)*10)/10};
  };
  function shapePreset(kind){
    const active=current();if(!active)return notice("Önce bir eşya seç.");
    const id=active.id;
    change(items=>{const entry=items.find(i=>i.id===id);if(kind==="reset")delete entry.warp;else entry.warp=mesh.preset(entry,kind);});
    warpMode=true;get("warp-mode").textContent="Şekli bük: AÇIK (9 nokta)";
    draw();
  }
  get("warp-mode").onclick=()=>{
    if(selected.length!==1)return notice("Şekli bükmek için tek PNG seç.");
    warpMode=!warpMode;
    get("warp-mode").textContent=warpMode?"Şekli bük: AÇIK (9 nokta)":"Şekli bük: KAPALI";
    draw();
  };
  get("warp-reset").onclick=()=>shapePreset("reset");
  get("warp-trapezoid").onclick=()=>shapePreset("trapezoid");
  get("warp-arch").onclick=()=>shapePreset("arch");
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
  function selectIdentical(asset){
    if(!asset)return;
    selected=list().filter(item=>item.asset===asset).map(item=>item.id);
    sync();notice(selected.length+" kopya seçildi. Delete ile sil, Ctrl+Z ile geri al.");
  }
  get("select-identical").onclick=()=>{
    const item=current();if(!item)return notice("Önce bir eşya seç.");
    selectIdentical(item.asset);
  };
  get("objects").ondblclick=event=>{
    const item=list().find(i=>i.id===event.target?.value);
    if(item)selectIdentical(item.asset);
  };
  function removeSelected(){
    if(selectedSeat&&selected.includes(selectedSeat.id)){
      const {id,index}=selectedSeat,active=list().find(item=>item.id===id);
      if(active){
        const boxes=active.seat_boxes||automaticBoxes(active);
        change(items=>{items.find(item=>item.id===id).seat_boxes=boxes.filter((_,i)=>i!==index);});
        selectedSeat=null;draw();
        return notice("Yalnız oturma noktası silindi; eşya korundu. Ctrl+Z geri alır.");
      }
    }
    if(!selected.length)return;
    const amount=selected.length;
    change((items,data)=>{
      data.rooms[room]=items.filter(item=>!selected.includes(item.id));
      selected=[];
    });
    notice(amount+" eşya silindi. Ctrl+Z geri getirir.");
  }
  get("delete-identical").onclick=removeSelected;
  function snapToWall(side){
    if(!selected.length)return notice("Önce duvar eşyası seç.");
    const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
    change(items=>{
      for(const entry of items.filter(i=>selected.includes(i.id))){
        // Snap the actual reshaped silhouette, not just the old rectangular bounds.
        const projected=mesh.input(entry).map(point=>mesh.project(entry,point));
        const minX=Math.min(...projected.map(p=>p[0])),maxX=Math.max(...projected.map(p=>p[0]));
        const minY=Math.min(...projected.map(p=>p[1])),maxY=Math.max(...projected.map(p=>p[1]));
        if(side==="top")entry.y=clamp(entry.y+185-maxY,55,620);
        if(side==="middle")entry.y=clamp(entry.y+125-(minY+maxY)/2,55,620);
        if(side==="left")entry.x=clamp(entry.x+180-minX,120,1160);
        if(side==="right")entry.x=clamp(entry.x+1100-maxX,120,1160);
        if(layerModel.infer(entry)!=="object")entry.solid=false;
      }
    });
  }
  get("collision-tool").onchange=()=>{
    const mode=get("collision-tool").value;
    if(mode!=="off"){
      if(seatMode!=="off")seatTool(seatMode);
      get("collision-tool").value=mode;
      warpMode=false;lightPlacement=false;seatDrag=null;lightDrag=null;
      get("warp-mode").textContent="Şekli bük · 9 kontrol noktası";
      get("collision-view").checked=true;
      if(preview)notice("Önizleme açık: çizmek için önce ‘Seçili ev tipini bu kata uygula’ veya ‘Önizlemeyi kapat’ seç. Eşyaların korunur.");
      else notice((mode==="draw"?"Basılı tutup sürükleyerek çiz":"Çizgiye tıklayarak sil")+" · Yalnız bu kat: "+room);
    }
    draw();
  };get("collision-view").onchange=draw;
  for(const [key,side] of [["snap-top","top"],["snap-left","left"],["snap-right","right"],["snap-wall-center","middle"]]){
    get(key).onclick=()=>snapToWall(side);
  }
  async function refresh(){
    try{
      const response=await fetch("/asset-index");if(!response.ok)throw Error();
      const assets=await response.json();get("assets").replaceChildren();const query=get("search").value.toLowerCase();
      for(const asset of assets.filter(entry=>entry.name.toLowerCase().includes(query))){
        const button=document.createElement("button"),picture=document.createElement("img");picture.src=asset.url;picture.loading="lazy";button.append(picture,document.createTextNode(asset.name));
        button.onclick=()=>{if(replaceAssetId){const id=replaceAssetId;replaceAssetId=null;change(items=>{const item=items.find(e=>e.id===id);if(item)item.asset=asset.path;});return notice("Görsel değişti; etkileşim ve konum korundu.");}if(list().length>=100)return notice("En fazla 100 nesne.");const id="object_"+crypto.randomUUID();change(items=>items.push(model.furnitureDefaults({id,asset:asset.path,x:640,y:380,width:100,height:80,angle:0,z:0,layer:layerModel.infer({asset:asset.path}),flip_x:false,flip_y:false,solid:false,collision:{width:80,height:40},behavior:"decor"})));selected=[id];sync();};get("assets").append(button);
      }notice(assets.length+" PNG tarandı.");
    }catch{notice("node tools/asset-studio.cjs çalıştır; http://127.0.0.1:8765 adresini aç.");}
  }
  // Default standalone stairs are plan markers until first selection. Promote
  // them to ordinary furniture so the existing drag/resize/save path owns them.
  function selectDefaultStair(at){
    if(!roomFloor||list().some(item=>item.behavior==="stair"))return;
    const stairs=roomFloor.stairs||[];
    const index=stairs.findIndex(stair=>!stair.baked&&!stair.custom&&at.x>=stair.rect[0]&&at.x<=stair.rect[0]+stair.rect[2]&&at.y>=stair.rect[1]&&at.y<=stair.rect[1]+stair.rect[3]);
    if(index<0)return;
    if(list().length+stairs.length>100)return notice("Merdiven için nesne sınırı dolu.");
    const prefix="plan_stair_"+Date.now()+"_";
    change(items=>stairs.forEach((stair,i)=>{
      if(stair.baked||stair.custom)return;
      const [x,y,width,height]=stair.rect;
      items.push(model.furnitureDefaults({id:prefix+i,asset:"res://assets/packs/multiroom/stairs.png",behavior:"stair",target_floor:stair.target,x:x+width/2,y:y+height/2,width,height,angle:0,z:0,layer:"object",solid:false,seatable:false,flip_x:false,flip_y:false,collision:{width:20,height:20}}));
    }));
    selected=[prefix+index];
  }
  function point(event){const rect=canvas.getBoundingClientRect();return {x:(event.clientX-rect.left)*1280/rect.width,y:(event.clientY-rect.top)*720/rect.height};}
  let switchDrawing=false,switchStart=null;
  get("switchable").onchange=()=>{const item=current();if(!item)return;const id=item.id,value=get("switchable").checked;change(items=>{const lamp=items.find(i=>i.id===id);lamp.switchable=value;});};
  get("switch-area").onclick=()=>{switchDrawing=true;notice("Odanın kontrol alanını sürükleyerek çiz.");};
  const stopSwitch=event=>{event.stopImmediatePropagation();event.preventDefault();};
  canvas.addEventListener("pointerdown",event=>{if(!switchDrawing||preview)return;stopSwitch(event);switchStart={...point(event),id:current()?.id};canvas.setPointerCapture(event.pointerId);},true);
  canvas.addEventListener("pointermove",event=>{if(!switchStart)return;stopSwitch(event);draw();const p=point(event);context.save();context.setTransform(1,0,0,1,0,0);context.strokeStyle="#66e5ff";context.lineWidth=3;context.strokeRect(switchStart.x,switchStart.y,p.x-switchStart.x,p.y-switchStart.y);context.restore();},true);
  canvas.addEventListener("pointerup",event=>{if(!switchStart)return;stopSwitch(event);const p=point(event),start=switchStart;switchStart=null;switchDrawing=false;const x=Math.max(0,Math.min(start.x,p.x)),y=Math.max(0,Math.min(start.y,p.y)),right=Math.min(1280,Math.max(start.x,p.x)),bottom=Math.min(720,Math.max(start.y,p.y));if(right-x<4||bottom-y<4)return sync();change(items=>{const item=items.find(i=>i.id===start.id);if(item)item.switch_area={x,y,width:right-x,height:bottom-y};});},true);
  canvas.onpointerdown=event=>{
    if(preview){notice("Önizlemede düzenleme kapalı. Kat planını uygula veya önizlemeyi kapat; sonra çiz.");return;}
    const at=point(event);
    selectedSeat=null;
    const lightItem=current();
    if(lightItem&&lightItem.effect?.enabled&&["light","candle"].includes(lightItem.effect.kind)){
      const [lx,ly]=mesh.project(lightGeometry(lightItem),[lightItem.effect.x,lightItem.effect.y]);
      if(lightPlacement||(!warpMode&&seatMode==="off"&&get("collision-tool").value==="off"&&Math.hypot(at.x-lx,at.y-ly)<=9)){
        history.checkpoint();edited=true;lightDrag={id:lightItem.id};lightPlacement=false;canvas.setPointerCapture(event.pointerId);
        canvas.onpointermove(event);return;
      }
    }
    lightPlacement=false;
    if(seatMode==="off"&&!warpMode&&get("collision-tool").value==="off"&&get("show-seats").checked&&!event.altKey){
      for(const item of [...list()].reverse()){
        if(item.seatable===false||(!item.seatable&&item.behavior!=="seat"))continue;
        const boxes=item.seat_boxes||automaticBoxes(item);
        const index=boxes.findIndex(box=>{const [x,y]=mesh.project(item,[box.x,box.y]);return Math.hypot(at.x-x,at.y-y)<=12;});
        if(index<0)continue;
        selected=[item.id];selectedSeat={id:item.id,index};sync();
        notice("Oturma noktası seçildi · Delete yalnız bu noktayı siler. Eşyayı düzenlemek için numaranın dışına tıkla.");
        return;
      }
    }
    if(seatMode!=="off"){
      const active=current()&&mesh.hit(current(),at)?current():[...list()].reverse().find(item=>mesh.hit(item,at));
      if(!active)return notice("Kutuyu çizeceğin mobilya, seccade veya koltuğun üstüne tıkla.");
      if(!selected.includes(active.id)){selected=[active.id];sync();}
      const local=seatLocal(active,at);
      if(seatMode==="erase"){
        const boxes=Array.isArray(active.seat_boxes)?active.seat_boxes:(active.seatable||active.behavior==="seat"?automaticBoxes(active):[]);
        const index=boxes.findIndex(box=>Math.abs(local[0]-box.x)<=Math.max(12,box.width/2)&&Math.abs(local[1]-box.y)<=Math.max(12,box.height/2));
        if(index<0)return notice("Silmek için çizili oturma kutusunun içine tıkla.");
        const id=active.id;
        change(items=>{const item=items.find(e=>e.id===id);item.seat_boxes=boxes.filter((_,slot)=>slot!==index);});
        return notice("Oturma kutusu silindi. Ctrl+Z ile geri al veya Otomatik yerleşime dön.");
      }
      if(seatMode==="move"){
        const index=boxAt(active,local);
        if(index<0)return notice("Taşımak için mevcut bir oturma kutusunu tut.");
        const box=active.seat_boxes[index];
        seatDrag={kind:"move",itemId:active.id,index,offset:[box.x-local[0],box.y-local[1]],preview:{...box}};
      }else{
        if((active.seat_boxes||[]).length>=6)return notice("Bir eşya için en fazla 6 oturma kutusu. Fazlası için ayrı bir PNG seç.");
        seatDrag={kind:"draw",itemId:active.id,start:local,preview:seatBoxDraft(active,local,local)};
      }
      canvas.setPointerCapture(event.pointerId);
      draw();return;
    }
    if(event.altKey){
      avatar.x=Math.max(190,Math.min(1085,at.x));
      avatar.y=Math.max(220,Math.min(575,at.y));draw();return;
    }
    const collisionTool=get("collision-tool").value;
    if(collisionTool==="erase"){
      const strokes=history.data.collision_paths?.[room]||[];
      const found=[...strokes].reverse().find(s=>CollisionPaint.hit(s,[at.x,at.y],10));
      if(found){history.checkpoint();history.data.collision_paths[room]=strokes.filter(s=>s.id!==found.id);edited=true;sync();notice("Çarpışma çizgisi silindi · Ctrl+Z geri al.");}return;
    }
    if(collisionTool==="draw"){
      const width=Number(get("collision-width").value);
      if(!Number.isFinite(width)||width<2||width>16)return notice("Fırça kalınlığı 2–16 olmalı.");
      collisionDrag={stroke:{id:"stroke_"+Date.now()+"_"+(++collisionSerial),width,points:[[Math.round(at.x),Math.round(at.y)]]},room};
      canvas.setPointerCapture(event.pointerId);draw();return;
    }
    if(warpMode&&selected.length===1){
      const active=current();
      const handle=mesh.input(active).findIndex(p=>{
        const projected=mesh.project(active,p);
        return Math.hypot(projected[0]-at.x,projected[1]-at.y)<=16;
      });
      if(handle>=0){
        history.checkpoint();edited=true;preview=null;
        if(!active.warp)active.warp=mesh.fresh(active.width,active.height);
        meshDrag={id:active.id,handle};
        canvas.setPointerCapture(event.pointerId);
        return;
      }
    }
    if(!warpMode&&selected.length===1){
      const active=current();
      const handle=active&&resizeHandles.find(handle=>{const [x,y]=handlePoint(active,handle);return Math.hypot(x-at.x,y-at.y)<=10;});
      if(handle){resizeDrag={original:structuredClone(active),handle,checkpoint:false};canvas.setPointerCapture(event.pointerId);return;}
    }
    if(!warpMode)selectDefaultStair(at);
    const item=[...list()].sort((left,right)=>right.z-left.z||right.y-left.y).find(entry=>mesh.hit(entry,at));
    if(!item){selected=[];sync();return;}
    if(event.shiftKey){selected=selected.includes(item.id)?selected.filter(id=>id!==item.id):[...selected,item.id];sync();return;}
    if(!selected.includes(item.id))selected=[item.id];
    drag={at,original:list().filter(entry=>selected.includes(entry.id)).map(entry=>({id:entry.id,x:entry.x,y:entry.y})),checkpoint:false};canvas.setPointerCapture(event.pointerId);sync();
  };
  canvas.ondblclick=event=>{
    if(preview||event.altKey)return;
    const at=point(event);
    const hit=[...list()].sort((a,b)=>b.z-a.z||b.y-a.y).find(entry=>mesh.hit(entry,at));
    if(hit)selectIdentical(hit.asset);
  };
  canvas.onpointermove=event=>{
    if(lightDrag){const item=list().find(item=>item.id===lightDrag.id);if(!item)return;const [x,y]=mesh.unproject(lightGeometry(item),point(event));item.effect.x=Math.max(-200,Math.min(200,Math.round(x*10)/10));item.effect.y=Math.max(-200,Math.min(200,Math.round(y*10)/10));draw();return;}
    if(resizeDrag){
      const item=list().find(entry=>entry.id===resizeDrag.original.id);if(!item)return;
      const next=model.resize(resizeDrag.original,resizeDrag.handle,point(event),Boolean(event.shiftKey));
      if(next.warp&&!mesh.valid(next.warp))return;
      if(!resizeDrag.checkpoint){history.checkpoint();resizeDrag.checkpoint=true;edited=true;}
      Object.assign(item,next);draw();return;
    }
    if(seatDrag){
      const item=list().find(e=>e.id===seatDrag.itemId);
      if(!item){seatDrag=null;return;}
      const at=seatLocal(item,point(event));
      if(seatDrag.kind==="draw")seatDrag.preview=seatBoxDraft(item,seatDrag.start,at);
      else {
        const prev=seatDrag.preview,w=item.width/2,h=item.height/2;
        seatDrag.preview={...prev,x:Math.round(seatClamp(at[0]+seatDrag.offset[0],-w+prev.width/2,w-prev.width/2)*10)/10,
          y:Math.round(seatClamp(at[1]+seatDrag.offset[1],-h+prev.height/2,h-prev.height/2)*10)/10};
      }
      draw();return;
    }
    if(collisionDrag){
      const at=point(event),p=collisionDrag.stroke.points,q=[Math.round(Math.max(0,Math.min(1280,at.x))),Math.round(Math.max(0,Math.min(720,at.y)))];
      if(p.length<CollisionPaint.MAX_POINTS&&Math.hypot(q[0]-p.at(-1)[0],q[1]-p.at(-1)[1])>=3){p.push(q);draw();}return;
    }
    if(meshDrag){
      const active=list().find(i=>i.id===meshDrag.id);
      if(!active)return;
      const where=mesh.unproject(active,point(event));
      const candidate=mesh.input(active).map(p=>p.slice());
      candidate[meshDrag.handle]=where.map(n=>Math.max(-600,Math.min(600,Math.round(n*10)/10)));
      if(mesh.valid(candidate)){active.warp=candidate;edited=true;draw();}
      return;
    }
    if(!drag)return;const at=point(event),first=drag.original[0];if(!first)return;
    if(!drag.checkpoint){history.checkpoint();drag.checkpoint=true;edited=true;}
    const step=event.ctrlKey?0:get("grid").checked?Number(get("grid-size").value):0;
    const factor=event.ctrlKey?0.1:1;
    const previous=drag.lastAt||drag.at;
    drag.dx=(drag.dx||0)+(at.x-previous.x)*factor;drag.dy=(drag.dy||0)+(at.y-previous.y)*factor;drag.lastAt=at;
    let dx=model.snap(first.x+drag.dx,step)-first.x,dy=model.snap(first.y+drag.dy,step)-first.y;
    dx=Math.max(...drag.original.map(item=>120-item.x),Math.min(dx,...drag.original.map(item=>1160-item.x)));
    dy=Math.max(...drag.original.map(item=>55-item.y),Math.min(dy,...drag.original.map(item=>620-item.y)));
    for(const original of drag.original){const item=list().find(entry=>entry.id===original.id);item.x=original.x+dx;item.y=original.y+dy;}draw();
  };
  canvas.addEventListener("pointerup",()=>{if(edited)preserveDraft();});
  canvas.onpointerup=()=>{if(lightDrag){lightDrag=null;sync();return;}if(resizeDrag){resizeDrag=null;sync();return;}if(seatDrag){
    const {kind,itemId,index,preview:box}=seatDrag;seatDrag=null;
    if(box){
      change(items=>{
        const item=items.find(e=>e.id===itemId);
        if(!item)return;
        item.seat_boxes??=[];
        if(kind==="draw"&&item.seat_boxes.length<6)item.seat_boxes.push(box);
        else if(kind==="move"&&item.seat_boxes[index])item.seat_boxes[index]=box;
        item.seatable=true;
      });
      notice("Oturma kutusu PNG'ye bağlandı; NPC bu kutunun tam ortasına oturacak. KAYDET ile oyuna aktar.");
    }else sync();
    return;
  }if(collisionDrag){
    const {stroke,room:target}=collisionDrag;collisionDrag=null;
    if(CollisionPaint.validStroke(stroke,1280,720)){
      const strokes=history.data.collision_paths?.[target]||[];
      if(strokes.length<CollisionPaint.LIMIT){history.checkpoint();history.data.collision_paths??={};history.data.collision_paths[target]??=[];history.data.collision_paths[target].push(stroke);edited=true;}
      else notice("En fazla 128 çarpışma çizgisi.");
    }
    drag=null;meshDrag=null;sync();return;
  }drag=null;meshDrag=null;sync();};
  canvas.onpointercancel=()=>{if(resizeDrag?.checkpoint||lightDrag)history.undo();lightDrag=null;resizeDrag=null;seatDrag=null;collisionDrag=null;drag=null;meshDrag=null;sync();};
  function undo(){history.undo();loadFloor();preview=null;selected=[];selectedSeat=null;edited=true;sync();}
  function redo(){history.redo();loadFloor();preview=null;selected=[];selectedSeat=null;edited=true;sync();}
  function duplicate(){const additions=model.duplicate(list(),selected,()=> "object_"+crypto.randomUUID());if(!additions.length)return;if(list().length+additions.length>100)return notice("En fazla 100 nesne.");change(items=>items.push(...additions));selected=additions.map(item=>item.id);sync();}
  get("undo").onclick=undo;get("redo").onclick=redo;get("duplicate").onclick=duplicate;
  get("align").onchange=()=>{if(get("align").value){const mode=get("align").value;change((items,data)=>data.rooms[room]=model.align(items,selected,mode));get("align").value="";}};
  get("remove").onclick=removeSelected;
  get("load-room").onclick=()=>{const next=get("room").value.trim();if(!/^[a-zA-Z0-9_.-]{1,120}$/.test(next)||["__proto__","constructor","prototype"].includes(next))return notice("Geçersiz oda kimliği.");room=next;selected=[];preview=null;loadFloor();sync();};
  for(const item of model.templates)get("template").add(new Option(item.name,item.id));
  get("preview-template").onclick=()=>{preview=model.instantiate(get("template").value,()=>crypto.randomUUID());sync();};
  get("cancel-preview").onclick=()=>{preview=null;sync();};
  get("apply-template").onclick=()=>{if(!preview)return;if(list().length&&!window.confirm("Bu odanın stüdyo döşemesi değiştirilecek. Geri alabilirsin. Devam?"))return;const additions=preview;change((items,data)=>data.rooms[room]=additions);selected=[];sync();};
  for(const key of ["grid","grid-size","building","game-view","actor-preview","ceiling-fade"])get(key).onchange=draw;
  window.addEventListener("keydown",event=>{if(["INPUT","TEXTAREA","SELECT"].includes(event.target.tagName))return;
    const key=event.key.toLowerCase();
    if(event.ctrlKey&&["arrowleft","arrowright","arrowup","arrowdown"].includes(key)&&selected.length){event.preventDefault();change(items=>{for(const item of items.filter(i=>selected.includes(i.id))){item.x=Math.max(120,Math.min(1160,item.x+(key==="arrowright"?1:key==="arrowleft"?-1:0)));item.y=Math.max(55,Math.min(620,item.y+(key==="arrowdown"?1:key==="arrowup"?-1:0)));}});return;}
    if(!event.ctrlKey&&!event.metaKey&&["delete","backspace"].includes(key)){
      if(selected.length){event.preventDefault();removeSelected();}
      return;
    }
    if(!(event.ctrlKey||event.metaKey)||!["z","y","d"].includes(key))return;
    event.preventDefault();
    if(key==="d")duplicate();else if(key==="y"||event.shiftKey)redo();else undo();});
  get("refresh").onclick=refresh;get("search").onchange=refresh;
  get("import").onchange=async()=>{
 try{
  const file=get("import").files[0];if(!file||file.size>2000000)throw Error("Dosya en fazla 2 MB.");
  const parsed=JSON.parse(await file.text()),data=parsed.documents?.interiors||parsed,errors=InteriorSchema.validate(data);
  if(errors.length)throw Error(errors.join("\n"));
  if(!window.confirm("Dosyadaki odalar taslağa eklensin mi? Diğer odalar korunacak."))return;
  history.change(doc=>{doc.rooms??={};for(const [id,items] of Object.entries(data.rooms)){doc.rooms[id]=structuredClone(items);for(const field of ["collision_paths","window_lights","room_plans"]){if(Object.hasOwn(data[field]||{},id)){doc[field]??={};doc[field][id]=structuredClone(data[field][id]);}}}});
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
  const routes=model.routes(list(),get("building").value,history.data.collision_paths?.[room]||[]);
  const routeWarning=routes.entryBlocked||routes.blocked.length;
  preserveDraft();
  control.disabled=true;notice("Oda kaydediliyor…");
  const savingRoom=room, snapshot=structuredClone(history.data), savedRoomJSON=JSON.stringify(snapshot.rooms[savingRoom]), savedPathsJSON=JSON.stringify(snapshot.collision_paths?.[savingRoom]||[]),savedLightsJSON=JSON.stringify(snapshot.window_lights?.[savingRoom]||[]);
  let result;
  const pending=Object.keys(snapshot.rooms).filter(key=>key===savingRoom||roomChanged(snapshot,persistedInteriors,key));
  for(const key of pending){
   result=await StudioSave.save("interiors",snapshot,key);
   persistedInteriors??={};
   for(const field of ["rooms","room_plans","collision_paths","window_lights"]){
    if(snapshot[field]&&Object.hasOwn(snapshot[field],key)){persistedInteriors[field]??={};persistedInteriors[field][key]=structuredClone(snapshot[field][key]);}
   }
  }
  await window.RoomMaterials?.save(savingRoom);
  const unchanged=room===savingRoom&&[...new Set([...Object.keys(snapshot.rooms),...Object.keys(history.data.rooms)])].every(key=>!roomChanged(snapshot,history.data,key));
  edited=!unchanged;
  if(unchanged){try{localStorage.removeItem(draftKey);}catch{}}else preserveDraft();
  notice(unchanged?"KAYDEDİLDİ ✓ "+result.path+" · Düzenlenen katlar projeye yazıldı."+(routeWarning?" UYARI: bazı geçişler kapalı; döşemen yine de kaydedildi.":""):"Oda kaydedildi, ancak açık odada yeni değişiklikler var. Yeniden KAYDET.");
  return unchanged?savingRoom:null;
 }catch(error){preserveDraft();notice("KAYDEDİLEMEDİ: "+error.message);window.alert("Kayıt tamamlanamadı. Taslağın bu tarayıcıda korundu.\n"+error.message);}
 finally{control.disabled=false;}
};
get("play-game").onclick=async()=>{
 const control=get("play-game");
 if(get("save").disabled)return;
 control.disabled=true;
 try{
  const savedRoom=await get("save").onclick();
  if(!savedRoom)return;
  notice("Oyun deneme odasında açılıyor…");
  const result=await StudioSave.play(savedRoom);
  notice(result.message+" · Değişiklikten sonra deneme penceresini kapatıp yeniden OYUNDA DENE’ye bas.");
 }catch(error){notice("OYUN AÇILAMADI: "+error.message);}
 finally{control.disabled=false;}
};
get("export").onclick=()=>{
    const revision=Number(get("revision").value),packet={bridge_version:2,parent_revision:revision,revision:revision+1,documents:{interiors:history.data}},errors=ToolkitBridge.validate(packet,revision);if(errors.length)return notice(errors.join("\n"));
    const route=model.routes(list(),get("building").value,history.data.collision_paths?.[room]||[]);if((route.entryBlocked||route.blocked.length)&&!window.confirm("Geçiş yolu kapalı. Uyarıya rağmen dışa aktarılsın mı?"))return;
    const blob=new Blob([JSON.stringify(packet,null,2)],{type:"application/json"});if(blob.size>2000000)return notice("Paket 2 MB sınırını aşıyor.");const url=URL.createObjectURL(blob),anchor=document.createElement("a");anchor.href=url;anchor.download="interiors-bridge.json";anchor.click();URL.revokeObjectURL(url);
  };
  Promise.all([StudioSave.load("interiors"),fetch("/content/living/bridge-revision.json").then(response=>response.json()).catch(()=>({revision:0}))]).then(([data,revision])=>{if(!edited&&!InteriorSchema.validate(data).length){for(const key of Object.keys(data.rooms))data.rooms[key]=data.rooms[key].map(model.furnitureDefaults);persistedInteriors=structuredClone(data);history.data=data;
try{const draft=JSON.parse(localStorage.getItem(draftKey)||"null");if(draft?.document&&!InteriorSchema.validate(draft.document).length&&window.confirm("Kaydedilmemiş oda taslağı bulundu. Geri yüklensin mi?")){for(const key of Object.keys(draft.document.rooms)){
if(draft.baseline&&!roomChanged(draft.document,draft.baseline,key))continue;
for(const field of ["rooms","room_plans","collision_paths","window_lights"]){if(draft.document[field]&&Object.hasOwn(draft.document[field],key)){history.data[field]??={};history.data[field][key]=draft.document[field][key];}}
}edited=true;}}catch{}
loadFloor();}get("revision").value=revision.revision;sync();}).catch(()=>{});
  window.addEventListener("beforeunload",event=>{if(edited){preserveDraft();event.preventDefault();event.returnValue="";}});
  // Look up the selected Toolkit building type; worship rooms preview as mescit.
  async function loadFloor(){
    const selectedRoom=room,base=room.replace(/\.floor_\d+$/,""),index=Number(/\.floor_(\d+)$/.exec(room)?.[1]||0);
    roomFloor=null;
    try{
      const choice=history.data.room_plans?.[selectedRoom];
      if(choice){const catalog=await fetch("/content/living/floorplans.json").then(r=>r.json());if(room===selectedRoom){roomFloor=catalog.plans[choice.plan]?.floors[choice.floor]||null;draw();}return;}

      const doc=await StudioSave.load("maplayout"),match=/^(karakuyu|sile)\.toolkit_(.+)$/.exec(base);
      if(!match)return;
      const asset=doc.regions?.[match[1]]?.find(e=>e.id===match[2]&&e.kind==="building");
      if(asset?.ready_preset?.startsWith("anatolian_")){
        const catalog=await fetch("/content/living/floorplans.json").then(r=>r.json());
        if(room===selectedRoom){roomFloor=catalog.plans[asset.ready_preset]?.floors[index]||null;draw();}
      }
      if(asset?.service==="worship"){get("building").value="mescit";draw();}
    }catch{}
  }
  get("apply-house-plan").onclick=async()=>{
    const plan="anatolian_"+get("sample-house-type").value,index=Number(get("house-floor").value);
    const catalog=await fetch("/content/living/floorplans.json").then(r=>r.json());
    room=room.replace(/\.floor_\d+$/,"")+(index?".floor_1":"");get("room").value=room;
    change((items,data)=>{data.room_plans??={};data.room_plans[room]={plan,floor:index};});
    sampleFloor=null;preview=null;roomFloor=catalog.plans[plan].floors[index];draw();
    notice("Bu katın planı değişti; eşyaların korundu. Yeni duvarlara denk gelen eşyaları taşı, ardından KAYDET.");
  };
  if(get("house-floor"))get("house-floor").onchange=()=>{
    const wasSample=preview===sampleItems;
    room=room.replace(/\.floor_\d+$/,"")+(get("house-floor").value==="1"?".floor_1":"");
    get("room").value=room;selected=[];preview=null;loadFloor();sync();if(wasSample)get("sample-house").onclick();
  };
  if(get("house-night"))get("house-night").onchange=draw;
  loadFloor();
  window.RoomMaterials?.init(()=>room,draw);
  window.WindowLights?.init(()=>room,()=>history.data,change,draw);
  refresh();sync();
})();
