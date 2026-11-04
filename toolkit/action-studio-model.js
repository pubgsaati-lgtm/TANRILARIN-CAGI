(function(root){'use strict';
 const object=x=>x&&typeof x==='object'&&!Array.isArray(x),num=(x,a,b)=>Number.isFinite(x)&&x>=a&&x<=b;
 const id=x=>typeof x==='string'&&/^[a-zA-Z0-9_.-]{1,120}$/.test(x)&&!['__proto__','prototype','constructor'].includes(x);
 const kinds=['interact','pickup','prepare','return','fuel','clean'];
 function validate(d){
  if(!object(d)||d.schema_version!==1||!object(d.actors)||!object(d.rooms))return ['Eylem belgesi geçersiz.'];
  const e=[];if(Object.keys(d.actors).length>50||Object.keys(d.rooms).length>100)e.push('Belge sınırı aşıldı.');
  for(const [actor,a] of Object.entries(d.actors)){
   if(!id(actor)||!object(a)||!object(a.bindings)||!object(a.props)){e.push('Karakter tanımı geçersiz.');continue;}
   if(Object.keys(a.bindings).length>100||Object.keys(a.props).length>100)e.push('Eylem sınırı aşıldı.');
   for(const [key,clip] of Object.entries(a.bindings))if(!id(key)||!id(clip))e.push('Animasyon kimliği geçersiz.');
   if(a.variants!==undefined){
    if(!object(a.variants)||Object.keys(a.variants).length>100)e.push('Varyasyon listesi geçersiz.');
    else for(const [key,list] of Object.entries(a.variants)){
     if(!id(key)||!Array.isArray(list)||list.length>20){e.push('Eylem başına en fazla 20 varyasyon.');continue;}
     for(const v of list)if(!object(v)||!id(v.clip)||!num(v.speed,.1,4)||!num(v.duration,0,3600)||!['loop','hold'].includes(v.mode))e.push('Varyasyon hızı/süresi geçersiz.');
    }
   }
   for(const [key,p] of Object.entries(a.props)){
    if(!id(key)||!object(p)){e.push('Elde eşya geçersiz.');continue;}
    if(typeof p.asset!=='string'||!/^res:\/\/assets\/[^\\:\u0000-\u001f]+\.png$/i.test(p.asset)||p.asset.includes('..'))e.push('PNG assets altında olmalı.');
    if(!num(p.width,1,256)||!num(p.height,1,256)||!num(p.angle,-180,180)||typeof p.front!=='boolean'||!object(p.anchors)){e.push('Eşya boyutu/bağlantısı geçersiz.');continue;}
    for(const [direction,frames] of Object.entries(p.anchors)){
     if(!/^[0-7]$/.test(direction)||!object(frames)||Object.keys(frames).length>512){e.push('Yön veya kare sınırı geçersiz.');continue;}
     for(const [frame,point] of Object.entries(frames))if(!/^(0|[1-9]\d{0,2})$/.test(frame)||+frame>511||!Array.isArray(point)||point.length!==2||!point.every(x=>num(x,-128,256)))e.push('El bağlantı noktası geçersiz.');
    }
   }
  }
  for(const [room,r]of Object.entries(d.rooms)){
   if(!id(room)||!object(r)||!Array.isArray(r.points)||r.points.length>100){e.push('Oda noktaları geçersiz.');continue;}
   const seen=new Set();for(const p of r.points){if(!object(p)||!id(p.id)||seen.has(p.id)||!id(p.object)||!kinds.includes(p.kind)||!num(p.x,-600,600)||!num(p.y,-600,600)||!Number.isInteger(p.facing)||p.facing<0||p.facing>7)e.push('İş noktası geçersiz veya yinelenmiş.');if(p)seen.add(p.id);}
  }return e;
 }
 function anchor(prop,direction,frame){
  const keys=prop?.anchors?.[direction];if(!keys)return null;
  const frames=Object.keys(keys).map(Number).sort((a,b)=>a-b);if(!frames.length)return null;
  const lo=frames.filter(n=>n<=frame).at(-1)??frames[0],hi=frames.find(n=>n>=frame)??frames.at(-1),t=hi===lo?0:(frame-lo)/(hi-lo);
  return keys[lo].map((v,i)=>v+(keys[hi][i]-v)*t);
 }
 function world(item,p){const angle=(item.angle||0)*Math.PI/180,x=p.x*(item.flip_x?-1:1),y=p.y*(item.flip_y?-1:1);return[item.x+x*Math.cos(angle)-y*Math.sin(angle),item.y+x*Math.sin(angle)+y*Math.cos(angle)];}
 function local(item,p){const a=-(item.angle||0)*Math.PI/180,x=p[0]-item.x,y=p[1]-item.y;return[(x*Math.cos(a)-y*Math.sin(a))*(item.flip_x?-1:1),(x*Math.sin(a)+y*Math.cos(a))*(item.flip_y?-1:1)];}
 function warnings(points,items,reachable){const e=[];for(const p of points){const item=items.find(i=>i.id===p.object);if(!item){e.push(p.id+': bağlı nesne yok.');continue;}const at=world(item,p);if(!reachable.some(q=>Math.hypot(q[0]-at[0],q[1]-at[1])<=23))e.push(p.id+': kapıdan ulaşılamıyor.');for(const seat of items.filter(i=>i.seatable||i.behavior==='seat'||i.behavior==='standing')){const boxes=seat.seat_boxes?.length?seat.seat_boxes:[{x:0,y:0}];if(boxes.some(b=>{const s=world(seat,b);return Math.hypot(s[0]-at[0],s[1]-at[1])<32;}))e.push(p.id+': oturma/dinleme noktasıyla çakışıyor ('+seat.id+').');}}return e;}
 function handAnchors(clip,side='right'){
  const result={};if(!['left','right'].includes(side))return result;
  for(const [direction,frames] of (clip?.anchors||[]).entries()){
   if(direction>7||!Array.isArray(frames))continue;
   for(const [frame,points] of frames.entries()){
    const at=points?.[side+'_hand'];if(frame>511||!Array.isArray(at)||at.length!==2||!at.every(v=>num(v,-128,256)))continue;
    (result[direction]??={})[frame]=at.slice();
   }
  }return result;
 }
 const api={handAnchors,validate,anchor,world,local,warnings,kinds};if(typeof module!=='undefined')module.exports=api;else root.ActionStudioModel=api;
})(typeof globalThis!=='undefined'?globalThis:this);
