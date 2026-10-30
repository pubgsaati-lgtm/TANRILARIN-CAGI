(function(root){
'use strict';
const object=v=>v&&typeof v==='object'&&!Array.isArray(v),num=(v,a,b)=>Number.isFinite(v)&&v>=a&&v<=b;
const safeId=v=>/^[a-zA-Z0-9_.-]{1,120}$/.test(v)&&!['__proto__','constructor','prototype'].includes(v);
function classify(names){const maps={};for(const name of names){if(name.includes('..')||name.includes('\\')||name.startsWith('/')||name.includes(':'))throw Error('Yol reddedildi');if(!/\.png$/i.test(name))continue;for(const [key,pattern]of Object.entries({color:/(?:Color|Albedo|BaseColor)\.png$/i,normal:/NormalGL\.png$/i,roughness:/Roughness\.png$/i,displacement:/(?:Displacement|Height)\.png$/i,ao:/(?:AmbientOcclusion|AO)\.png$/i})){if(pattern.test(name)){if(maps[key])throw Error('Birden fazla '+key+' haritası; tek malzemeli ZIP seç.');maps[key]=name;}}}return maps;}
function reference(v){if(!object(v))return false;if(v.png)return typeof v.png==='string'&&v.png.length<=16000000&&/^iVBORw0KGgo[A-Za-z0-9+/=\r\n]*$/.test(v.png);return typeof v.path==='string'&&/^res:\/\/assets\/[^\\:\u0000-\u001f]+\.png$/i.test(v.path)&&!v.path.includes('..');}
function validate(data){if(!object(data)||data.schema_version!==1||!object(data.library)||!object(data.rooms)||Object.keys(data.library).length>32||Object.keys(data.rooms).length>100)return ['Malzeme şeması geçersiz.'];const errors=[];
for(const [id,entry]of Object.entries(data.library)){if(!safeId(id)||!object(entry)||!object(entry.maps)||!reference(entry.maps.color)){errors.push('Malzeme renk PNG haritası gerekli.');continue;}for(const [key,value]of Object.entries(entry.maps))if(!['color','normal','roughness','ao','displacement'].includes(key)||!reference(value))errors.push('Desteklenmeyen malzeme haritası.');}
for(const [room,slots]of Object.entries(data.rooms)){if(!safeId(room)||!object(slots)){errors.push('Oda geçersiz.');continue;}for(const [slot,value]of Object.entries(slots)){if(!['floor','wall'].includes(slot)||!object(value)||!Object.hasOwn(data.library,value.material)||!num(value.tile,16,1024)||!num(value.angle,-180,180)||!num(value.wetness,0,1)||!num(value.parallax,0,0.04)||(value.tint!==undefined&&!/^#[0-9a-fA-F]{6}$/.test(value.tint)))errors.push(room+': yüzey ayarı geçersiz.');}}
return errors;}
const api={classify,validate,reference};if(typeof module!=='undefined')module.exports=api;else root.MaterialSchema=api;
})(globalThis);
