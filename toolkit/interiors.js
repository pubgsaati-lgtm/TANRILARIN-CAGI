(()=>{
  "use strict";
  const get=id=>document.getElementById(id), canvas=get("canvas"), context=canvas.getContext("2d");
  let documentData={schema_version:1,rooms:{}}, room=get("room").value, selected="", drag=null;
  const images=new Map(), fields={x:[200,1080],y:[220,560],width:[16,400],height:[16,400],angle:[-180,180],z:[-20,20],collision_width:[1,400],collision_height:[1,400]};
  const list=()=>documentData.rooms[room]||(documentData.rooms[room]=[]);
  const current=()=>list().find(item=>item.id===selected);
  const notice=text=>get("notice").textContent=text;
  function image(asset) {
    if(!images.has(asset)) {const picture=new Image();picture.onload=draw;picture.src="/"+asset.slice(6).split("/").map(encodeURIComponent).join("/");images.set(asset,picture);}
    return images.get(asset);
  }
  function draw() {
    context.clearRect(0,0,1280,720);context.strokeStyle="#967b51";context.strokeRect(180,180,920,400);
    for(const item of [...list()].sort((left,right)=>left.z-right.z||left.y-right.y)) {
      context.save();context.translate(item.x,item.y);context.rotate(item.angle*Math.PI/180);context.scale(item.flip_x?-1:1,item.flip_y?-1:1);
      const picture=image(item.asset);if(picture.complete&&picture.naturalWidth)context.drawImage(picture,-item.width/2,-item.height/2,item.width,item.height);
      context.strokeStyle=item.id===selected?"#fff2a1":"#6c9c9c";
      if(item.id===selected) context.strokeRect(-item.width/2,-item.height/2,item.width,item.height);
      if(item.solid){context.strokeStyle="#ff6262";context.strokeRect(-item.collision.width/2,-item.collision.height/2,item.collision.width,item.collision.height);}
      context.restore();
    }
  }
  function sync() {
    const item=current();get("objects").replaceChildren();
    for(const entry of list()){const option=new Option(entry.id+" · "+entry.behavior,entry.id);option.selected=entry.id===selected;get("objects").add(option);}
    for(const field of Object.keys(fields)){get(field).disabled=!item;if(item)get(field).value=field.startsWith("collision_")?item.collision[field.slice(10)]:item[field];}
    for(const field of ["flip_x","flip_y","solid"]){get(field).disabled=!item;get(field).checked=Boolean(item?.[field]);}
    get("behavior").value=item?.behavior||"decor";draw();
  }
  for(const [field,range] of Object.entries(fields)) {
    const label=document.createElement("label");label.textContent=field+" ";
    const input=document.createElement("input");input.id=field;input.type="number";input.min=range[0];input.max=range[1];label.append(input);get("fields").append(label);
    input.onchange=()=>{const item=current();if(!item)return;const value=Math.max(range[0],Math.min(range[1],Number(input.value)||range[0]));if(field.startsWith("collision_"))item.collision[field.slice(10)]=value;else item[field]=value;sync();};
  }
  for(const behavior of InteriorSchema.behaviors)get("behavior").add(new Option(behavior,behavior));
  for(const field of ["behavior","flip_x","flip_y","solid"])get(field).onchange=()=>{if(current())current()[field]=field==="behavior"?get(field).value:get(field).checked;sync();};
  get("objects").onchange=()=>{selected=get("objects").value;sync();};
  async function refresh() {
    try {const assets=await(await fetch("/asset-index")).json();get("assets").replaceChildren();const query=get("search").value.toLowerCase();
      for(const asset of assets.filter(entry=>entry.name.toLowerCase().includes(query))){const button=document.createElement("button"), preview=document.createElement("img");preview.src=asset.url;preview.loading="lazy";button.append(preview,document.createTextNode(asset.name));button.onclick=()=>{if(list().length>=100)return notice("En fazla 100 nesne.");selected="object_"+crypto.randomUUID();list().push({id:selected,asset:asset.path,x:640,y:380,width:100,height:80,angle:0,z:0,flip_x:false,flip_y:false,solid:false,collision:{width:80,height:40},behavior:"decor"});sync();};get("assets").append(button);}
      notice(assets.length+" PNG tarandı.");
    }catch{notice("Önce node tools/asset-studio.cjs çalıştır; http://127.0.0.1:8765 adresini aç.");}
  }
  function point(event){const rect=canvas.getBoundingClientRect();return {x:(event.clientX-rect.left)*1280/rect.width,y:(event.clientY-rect.top)*720/rect.height};}
  canvas.onpointerdown=event=>{const at=point(event);const item=[...list()].sort((left,right)=>right.z-left.z||right.y-left.y).find(entry=>{const angle=-entry.angle*Math.PI/180,dx=at.x-entry.x,dy=at.y-entry.y;return Math.abs(dx*Math.cos(angle)-dy*Math.sin(angle))<=entry.width/2&&Math.abs(dx*Math.sin(angle)+dy*Math.cos(angle))<=entry.height/2;});if(item){selected=item.id;drag={x:at.x-item.x,y:at.y-item.y};canvas.setPointerCapture(event.pointerId);sync();}};
  canvas.onpointermove=event=>{if(!drag||!current())return;const at=point(event);current().x=Math.round(Math.max(200,Math.min(1080,at.x-drag.x)));current().y=Math.round(Math.max(220,Math.min(560,at.y-drag.y)));draw();};
  canvas.onpointerup=()=>{drag=null;sync();};
  get("remove").onclick=()=>{documentData.rooms[room]=list().filter(item=>item.id!==selected);selected="";sync();};
  get("load-room").onclick=()=>{const next=get("room").value.trim();if(!/^[a-zA-Z0-9_.-]{1,120}$/.test(next)||["__proto__","constructor","prototype"].includes(next))return notice("Geçersiz oda kimliği.");room=next;selected="";sync();};
  get("refresh").onclick=refresh;get("search").onchange=refresh;
  get("import").onchange=async()=>{try{const file=get("import").files[0];if(!file||file.size>2000000)throw Error("Dosya en fazla 2 MB.");const parsed=JSON.parse(await file.text()),data=parsed.documents?.interiors||parsed;const errors=InteriorSchema.validate(data);if(errors.length)throw Error(errors.join("\n"));documentData=data;sync();}catch(error){notice(error.message);}};
  get("export").onclick=()=>{const revision=Number(get("revision").value),packet={bridge_version:2,parent_revision:revision,revision:revision+1,documents:{interiors:documentData}};const errors=ToolkitBridge.validate(packet,revision);if(errors.length)return notice(errors.join("\n"));const blob=new Blob([JSON.stringify(packet,null,2)],{type:"application/json"});if(blob.size>2000000)return notice("Paket 2 MB sınırını aşıyor.");const url=URL.createObjectURL(blob),anchor=document.createElement("a");anchor.href=url;anchor.download="interiors-bridge.json";anchor.click();URL.revokeObjectURL(url);};
  Promise.all([fetch("/content/living/interiors.json").then(response=>response.json()),fetch("/content/living/bridge-revision.json").then(response=>response.json()).catch(()=>({revision:0}))]).then(([data,revision])=>{if(!InteriorSchema.validate(data).length)documentData=data;get("revision").value=revision.revision;sync();}).catch(()=>{});
  refresh();sync();
})();
