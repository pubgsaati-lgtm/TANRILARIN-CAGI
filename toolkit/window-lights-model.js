(function(root){
 const defaults=id=>({id,x:440,y:160,width:65,length:200,angle:15,strength:0.12,color:'#ffe4a0',night_color:'#a7c8f3',enabled:true,day:true,night:true});
 const num=(v,a,b)=>Number.isFinite(v)&&v>=a&&v<=b;
 function validate(rooms){if(rooms===undefined)return [];if(!rooms||typeof rooms!=='object'||Array.isArray(rooms)||Object.keys(rooms).length>100)return ['Pencere ışıkları geçersiz.'];const errors=[];
 for(const [room,items] of Object.entries(rooms)){if(!/^[a-zA-Z0-9_.-]{1,120}$/.test(room)||['__proto__','constructor','prototype'].includes(room)||!Array.isArray(items)||items.length>8){errors.push('Oda başına en fazla 8 ışık.');continue;}const ids=new Set();
 for(const v of items){if(!v||typeof v!=='object'||typeof v.id!=='string'||!/^[a-zA-Z0-9_-]{1,80}$/.test(v.id)||ids.has(v.id)){errors.push('Işık kimliği geçersiz.');continue;}ids.add(v.id);
 for(const [k,a,b] of [['x',120,1160],['y',55,620],['width',8,300],['length',10,600],['angle',-180,180],['strength',0,1]])if(!num(v[k],a,b))errors.push('Işık '+k+' geçersiz.');
 for(const k of ['enabled','day','night'])if(typeof v[k]!=='boolean')errors.push('Işık anahtarı geçersiz.');for(const k of ['color','night_color'])if(!/^#[0-9a-f]{6}$/i.test(v[k]||''))errors.push('Işık rengi geçersiz.');}}
 return errors;}
 function rays(v,night){if(!v.enabled||!(night?v.night:v.day))return [];const a=v.angle*Math.PI/180,c=Math.cos(a),s=Math.sin(a),point=(x,y)=>[v.x+x*c-y*s,v.y+x*s+y*c];return Array.from({length:4},(_,i)=>{const left=(i/4-.5)*v.width;return [point(left,0),point(left+v.width*.17,0),point((left+v.width*.17)*1.5,v.length),point(left*1.5,v.length)];});}
 const api={defaults,validate,rays};if(typeof module!=='undefined')module.exports=api;else root.WindowLightModel=api;
})(globalThis);
