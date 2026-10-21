(function(root){"use strict";
// Collision strokes use document-space points; no asset IDs or old saved objects change.
// Points can form open barriers and winding outlines. A line has a small real thickness.
const LIMIT=128,MAX_POINTS=512;
function number(v,a,b){return Number.isFinite(v)&&v>=a&&v<=b;}
function validStroke(s,limitX,limitY){
 return !!s&&typeof s==="object"&&!Array.isArray(s)
  &&typeof s.id==="string"&&/^[a-zA-Z0-9_.-]{1,80}$/.test(s.id)
  &&number(s.width,2,16)&&Array.isArray(s.points)&&s.points.length>=2&&s.points.length<=MAX_POINTS
  &&s.points.every(p=>Array.isArray(p)&&p.length===2&&number(p[0],0,limitX)&&number(p[1],0,limitY))
  &&s.points.some((p,i)=>i>0&&Math.hypot(p[0]-s.points[i-1][0],p[1]-s.points[i-1][1])>=1);
}
function validate(paths,limitX,limitY,scope){
 if(paths===undefined)return [];
 if(!paths||typeof paths!=="object"||Array.isArray(paths))return ["Çarpışma çizgileri nesne olmalı."];
 const errors=[];
 for(const [name,strokes] of Object.entries(paths)){
  if(!scope(name)||!Array.isArray(strokes)||strokes.length>LIMIT){errors.push("Çarpışma alanı veya çizgi sayısı geçersiz: "+name);continue;}
  const ids=new Set();
  for(const s of strokes){if(!validStroke(s,limitX,limitY)||ids.has(s?.id))errors.push("Çarpışma çizgisi geçersiz: "+name);else ids.add(s.id);}
 }
 return errors;
}
function distance(p,a,b){
 const dx=b[0]-a[0],dy=b[1]-a[1],l=dx*dx+dy*dy;
 const t=l?Math.max(0,Math.min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/l)):0;
 return Math.hypot(p[0]-(a[0]+dx*t),p[1]-(a[1]+dy*t));
}
function hit(stroke,p,radius=0){
 if(!stroke||!Array.isArray(stroke.points))return false;
 return stroke.points.some((v,i)=>i>0&&distance(p,stroke.points[i-1],v)<=stroke.width/2+radius);
}
function draw(ctx,strokes,selected="",draft=null){
 ctx.save();ctx.lineCap="round";ctx.lineJoin="round";
 for(const stroke of [...(strokes||[]),...(draft?[draft]:[])]){
  if(!stroke.points?.length)continue;
  ctx.beginPath();stroke.points.forEach((p,i)=>i?ctx.lineTo(p[0],p[1]):ctx.moveTo(p[0],p[1]));
  ctx.strokeStyle=stroke===draft?"#6bffba":stroke.id===selected?"#ffe379":"#ff5267";
  ctx.lineWidth=Math.max(2,stroke.width);ctx.stroke();
 }
 ctx.restore();
}
const api={LIMIT,MAX_POINTS,validStroke,validate,distance,hit,draw};
if(typeof module!=="undefined")module.exports=api;else root.CollisionPaint=api;
})(globalThis);
