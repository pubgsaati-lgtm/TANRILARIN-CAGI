(() => {
  "use strict";
  const get = identifier => document.getElementById(identifier);
  let documents = {};
  const initial = {schema_version:1,regions:{}};
  for (const region of ["karakuyu","sile"]) initial.regions[region] = {culture:region==="sile"?"Kıyı köyü":"Orman köyü",prayer_offset:region==="sile"?10:0,roof:"#b39168",ground:"#ffffff",npcs:[],homes:[]};
  get("source").value = JSON.stringify(initial,null,2);
  function bundle() {
    const candidate = structuredClone(documents);
    candidate[get("kind").value] = JSON.parse(get("source").value);
    // The legacy export MUST include the live map canvas, never a stale blank copy.
    if(typeof globalThis.ToolkitMapSnapshot==="function"){
      const live=globalThis.ToolkitMapSnapshot();
      if(live.maplayout)candidate.maplayout=structuredClone(live.maplayout);
    }
    const base = Number(get("base").value);
    return {bridge_version:2,revision:base+1,parent_revision:base,documents:candidate};
  }
  function inspect() {
    try {
      const packet = bundle();
      const errors = ToolkitBridge.validate(packet,Number(get("base").value));
      if (errors.length) throw Error(errors.join("\n"));
      documents = packet.documents;
      const canvas = get("map"), context = canvas.getContext("2d");
      context.clearRect(0,0,canvas.width,canvas.height);
      for (const [index,region] of ["karakuyu","sile"].entries()) {
        const entry = documents.world?.regions[region];
        if (!entry) continue;
        const offset = index*500;
        context.fillStyle = "#e5d8b5"; context.fillText(region,offset+15,20);
        for (const home of entry.homes) { context.fillStyle = entry.roof; context.fillRect(offset+home.x/5,home.y/3,12,12); }
        for (const npc of entry.npcs) { context.fillStyle = "#6df1ae"; context.fillRect(offset+npc.x/5,npc.y/3,5,5); context.fillText(npc.name,offset+npc.x/5+6,npc.y/3); }
      }
      get("notice").textContent = `Geçerli paket · ${Object.keys(documents).join(", ")} · Revizyon ${packet.revision}`;
      return packet;
    } catch(error) { get("notice").textContent = error.message; return null; }
  }
  globalThis.ToolkitEditor = {getDocuments:()=>structuredClone(documents),setDocuments:next=>{documents=structuredClone(next);get("source").value=JSON.stringify(documents[get("kind").value]||initial,null,2);inspect();}};
  get("validate").onclick = ()=>{inspect();window.dispatchEvent(new Event("toolkit-documents"));};
  get("kind").onchange = () => { get("source").value = JSON.stringify(documents[get("kind").value] || LivingSchema.defaults[get("kind").value] || initial,null,2); };
  get("file").onchange = async event => {
    const file = event.target.files[0];
    if (!file) return;
    try {
      if (file.size>2000000) throw Error("En fazla 2 MB.");
      const payload = JSON.parse(await file.text());
      if (payload.bridge_version!==undefined) {
        const errors = ToolkitBridge.validate(payload,Number(get("base").value));
        if (errors.length) throw Error(errors.join("\n"));
        documents = structuredClone(payload.documents);
        get("kind").value = Object.keys(documents)[0];
        get("source").value = JSON.stringify(documents[get("kind").value],null,2);
      } else {
        const candidate = {bridge_version:2,parent_revision:Number(get("base").value),revision:Number(get("base").value)+1,documents:{[get("kind").value]:payload}};
        const errors = ToolkitBridge.validate(candidate,Number(get("base").value));
        if (errors.length) throw Error(errors.join("\n"));
        get("source").value = JSON.stringify(payload,null,2);
      }
      inspect(); window.dispatchEvent(new Event("toolkit-documents"));
    } catch(error) { get("notice").textContent = `İçe aktarma reddedildi; taslak korunuyor. ${error.message}`; }
    event.target.value = "";
  };
  get("export").onclick = () => {
    const packet = inspect();
    if (!packet) {window.alert("Paket doğrulanmadı: "+get("notice").textContent);return;}
    const url = URL.createObjectURL(new Blob([JSON.stringify(packet,null,2)],{type:"application/json"}));
    const link = document.createElement("a"); link.href = url; link.download = `world-bridge-r${packet.revision}.json`; link.click();
    setTimeout(() => URL.revokeObjectURL(url),1000);
  };
})();
