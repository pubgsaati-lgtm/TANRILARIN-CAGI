(function(root){"use strict";
// One click: writes project content/living/*.json through the local server.
const sessions={};
async function load(kind){
 const response=await fetch("/studio-state?kind="+encodeURIComponent(kind),{cache:"no-store"});
 const result=await response.json();
 if(!response.ok||!result.ok)throw Error(result.error||"Toolkit kayıt dosyası okunamadı.");
 sessions[kind]={baseline:result.sha,token:result.token};
 return result.document;
}
async function save(kind,document,room=""){
 const session=sessions[kind];
 if(!session)throw Error("Önce proje yüklenmesini bekle.");
 const response=await fetch("/studio-save",{method:"POST",headers:{"Content-Type":"application/json","X-Studio-Token":session.token},body:JSON.stringify({kind,document,room,baseline:session.baseline})});
 const result=await response.json();
 if(!response.ok||!result.ok)throw Error(result.error||"Kayıt başarısız. Önceki tasarım korunuyor.");
 session.baseline=result.sha;
 return result;
}
async function play(room){
 const session=sessions.interiors;
 if(!session)throw Error("Önce oda verisinin yüklenmesini bekle.");
 const response=await fetch("/studio-play",{method:"POST",headers:{"Content-Type":"application/json","X-Studio-Token":session.token},body:JSON.stringify({room})});
 if(response.status===405||response.status===404)throw Error("Toolkit sunucusunu kapatıp yeniden aç; ardından sayfayı yenile.");
 const result=await response.json();
 if(!response.ok||!result.ok)throw Error(result.error||"Oyun başlatılamadı.");
 return result;
}
async function scanMaterials(){
 const session=sessions.materials;
 if(!session)throw Error('Malzemeler yüklenmedi. Toolkit sunucusunu yeniden başlat.');
 const response=await fetch('/studio-materials',{method:'POST',headers:{'X-Studio-Token':session.token}});
 const result=await response.json();
 if(!response.ok||!result.ok)throw Error(result.error||'Malzeme taraması başarısız.');
 return result;
}
root.StudioSave={load,save,play,scanMaterials};
})(globalThis);
