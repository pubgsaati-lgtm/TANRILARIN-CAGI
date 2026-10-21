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
root.StudioSave={load,save};
})(globalThis);
