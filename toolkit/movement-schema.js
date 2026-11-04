(function(root){
 const api={validate(doc){
 if(!doc||doc.schema_version!==1||Object.keys(doc).some(k=>!['schema_version','walk_multiplier','animation_multiplier'].includes(k)))return ['Geçersiz hareket ayarı.'];
 if(typeof doc.walk_multiplier!=='number'||!Number.isFinite(doc.walk_multiplier)||doc.walk_multiplier<0.5||doc.walk_multiplier>3)return ['Yürüme hızı 0,5 ile 3 arasında olmalı.'];
 if(doc.animation_multiplier!==undefined&&(typeof doc.animation_multiplier!=='number'||!Number.isFinite(doc.animation_multiplier)||doc.animation_multiplier<0.25||doc.animation_multiplier>2))return ['Animasyon temposu 0,25 ile 2 arasında olmalı.'];
 return [];
 }};
 if(typeof module!=='undefined')module.exports=api;else root.MovementSchema=api;
})(globalThis);
