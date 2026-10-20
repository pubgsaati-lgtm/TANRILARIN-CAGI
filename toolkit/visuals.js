(()=>{
  "use strict";
  const get=id=>document.getElementById(id);
  let documentData={schema_version:1,entries:{}}, png="";
  get("image").onchange=async()=>{
    const file=get("image").files[0];
    if (!file || file.size>1000000 || file.type!=="image/png") { png=""; get("notice").textContent="En fazla 1 MB PNG seç."; return; }
    const reader=new FileReader();
    reader.onload=()=>{
      const image=new Image();
      image.onload=()=>{if(image.width>4096||image.height>4096){png="";get("notice").textContent="Görsel en fazla 4096×4096 olabilir.";return;}png=String(reader.result).split(",")[1];get("preview").src=reader.result;get("preview").hidden=false;};
      image.onerror=()=>{png="";get("notice").textContent="PNG okunamadı.";};
      image.src=reader.result;
    };
    reader.readAsDataURL(file);
  };
  get("import").onchange=async()=>{
    try{
      const file=get("import").files[0]; if(!file||file.size>2000000)throw Error("JSON en fazla 2 MB olabilir.");
      const loaded=JSON.parse(await file.text());
      const data=loaded.documents?.visuals||loaded;
      const errors=VisualSchema.validate(data);if(errors.length)throw Error(errors.join("\n"));
      documentData=data;if(loaded.revision)get("revision").value=loaded.revision;
      get("notice").textContent=`${Object.keys(data.entries).length} atama yüklendi.`;
    }catch(error){get("notice").textContent=error.message;}
  };
  get("assign").onclick=()=>{
    if(!png){get("notice").textContent="Önce PNG seç.";return;}
    const id=get("identifier").value.trim(), candidate=structuredClone(documentData);
    if(!/^[a-zA-Z0-9_.-]{1,100}$/.test(id)||["__proto__","constructor","prototype"].includes(id)){get("notice").textContent="Kimlik geçersiz.";return;}
    candidate.entries[id]={...candidate.entries[id],[get("slot").value]:{png},width:Number(get("width").value),height:Number(get("height").value)};
    const errors=VisualSchema.validate(candidate);
    if(errors.length){get("notice").textContent=errors.join("\n");return;}
    documentData=candidate;get("notice").textContent=`${id} atandı; ${Object.keys(candidate.entries).length} kayıt.`;
  };
  get("export").onclick=()=>{
    const revision=Number(get("revision").value);
    const packet={bridge_version:2,parent_revision:revision,revision:revision+1,documents:{visuals:documentData}};
    const errors=ToolkitBridge.validate(packet,revision), text=JSON.stringify(packet,null,2);
    if(errors.length||new Blob([text]).size>2000000){get("notice").textContent=errors.join("\n")||"Paket 2 MB sınırını aşıyor.";return;}
    const url=URL.createObjectURL(new Blob([text],{type:"application/json"})), anchor=document.createElement("a");
    anchor.href=url;anchor.download="visuals-bridge.json";anchor.click();URL.revokeObjectURL(url);
  };
})();
