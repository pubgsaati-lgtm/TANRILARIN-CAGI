(function(root){
'use strict';
const defaults=Object.freeze({schema_version:1,carry:24,dig:12,lower:5,cover:8,prayer:10,invitation_timeout:120,mourning_days:3});
const labels={carry:'Cenazenin taşınması (oyun dakikası)',dig:'Mezarın kazılması (oyun dakikası)',lower:'Kefenin indirilmesi (oyun dakikası)',cover:'Toprağın örtülmesi (oyun dakikası)',prayer:'Dua (10 oyun dakikası, sabit)',invitation_timeout:'İmam çağrısı yanıt süresi (oyun dakikası)',mourning_days:'Ailenin mezarlığa dönüş süresi (gün)'};
function validate(value){
 if(!value||typeof value!=='object'||Array.isArray(value)||value.schema_version!==1)return ['Şema sürümü 1 olan bir nesne gerekli.'];
 const errors=[];
 for(const key of Object.keys(labels)){
  const max=key==='mourning_days'?30:1440;
  if(!Number.isInteger(value[key])||value[key]<1||value[key]>max)errors.push(labels[key]+': 1–'+max+' arasında tam sayı gerekli.');
 }
 if(value.prayer!==10)errors.push('Cenaze duası 10 oyun dakikası olmalıdır.');
 return errors;
}
const api={defaults,validate};
if(typeof module!=='undefined'&&module.exports){module.exports=api;return;}
root.FuneralRules=api;
const el=id=>document.getElementById(id);
let current={...defaults};
function notice(text){el('notice').textContent=text;}
function render(){
 el('fields').replaceChildren();
 for(const [key,title] of Object.entries(labels)){
  const label=document.createElement('label'),input=document.createElement('input');
  label.textContent=title;input.type='number';input.id=key;input.min='1';input.max=key==='mourning_days'?'30':'1440';input.step='1';input.value=current[key];input.readOnly=key==='prayer';
  input.addEventListener('input',()=>{current[key]=Number(input.value);preview();});
  label.append(input);el('fields').append(label);
 }
 preview();
}
function preview(){
 const errors=validate(current);el('export').disabled=errors.length>0;
 notice(errors.length?errors.join('\n'):'Ayarlar geçerli. Defin tek ölüm kaydı üzerinden ilerler; aile yas günlerinde 16:00–16:20 arasında döner.');
 el('preview').textContent=JSON.stringify(current,null,2);
}
el('import').addEventListener('change',async event=>{
 const file=event.target.files[0];if(!file)return;
 try{if(file.size>32768)throw Error('Dosya en fazla 32 KB olabilir.');const candidate=JSON.parse(await file.text());const errors=validate(candidate);if(errors.length)throw Error(errors.join('\n'));current=Object.fromEntries(Object.keys(defaults).map(key=>[key,candidate[key]]));render();notice('Dosya açıldı; mevcut oyun kayıtlarına dokunulmadı.');}
 catch(error){notice('Dosya reddedildi; son geçerli ayarlar korundu.\n'+error.message);}
});
el('reset').addEventListener('click',()=>{current={...defaults};render();});
el('export').addEventListener('click',()=>{
 const errors=validate(current);if(errors.length){notice(errors.join('\n'));return;}
 const url=URL.createObjectURL(new Blob([JSON.stringify(current,null,2)+'\n'],{type:'application/json'}));
 const link=document.createElement('a');link.href=url;link.download='funerals.json';link.click();setTimeout(()=>URL.revokeObjectURL(url),1000);notice('funerals.json indirildi. content/living/funerals.json yerine koyup oyunu yeniden başlat.');
});
render();
})(globalThis);
