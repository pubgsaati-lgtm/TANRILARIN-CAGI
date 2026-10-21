(function(root){"use strict";
// Nine handles in a 3x3 grid: corners, four edge midpoints and centre.
// Each quad uses two affine-textured triangles, matching Godot draw_polygon.
const TRIANGLES=[];
for(let y=0;y<2;y++)for(let x=0;x<2;x++){
 const tl=y*3+x,tr=tl+1,bl=tl+3,br=bl+1;
 TRIANGLES.push([tl,tr,br],[tl,br,bl]);
}
function fresh(width,height){
 const points=[];
 for(let y=0;y<3;y++)for(let x=0;x<3;x++)
   points.push([(x-1)*width/2,(y-1)*height/2]);
 return points;
}
function valid(points){
 if(!Array.isArray(points)||points.length!==9)return false;
 if(!points.every(p=>Array.isArray(p)&&p.length===2&&p.every(v=>Number.isFinite(v)&&Math.abs(v)<=600)))return false;
 return TRIANGLES.every(t=>{
   const [a,b,c]=t.map(i=>points[i]);
   return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])>5;
 });
}
function input(item){return item.warp&&valid(item.warp)?item.warp:fresh(item.width,item.height);}
function project(item,p){
 const x=(item.flip_x?-p[0]:p[0]),y=(item.flip_y?-p[1]:p[1]),a=item.angle*Math.PI/180;
 return [item.x+x*Math.cos(a)-y*Math.sin(a),item.y+x*Math.sin(a)+y*Math.cos(a)];
}
function unproject(item,point){
 const dx=point.x-item.x,dy=point.y-item.y,a=item.angle*Math.PI/180;
 return [(item.flip_x?-1:1)*(dx*Math.cos(a)+dy*Math.sin(a)),(item.flip_y?-1:1)*(-dx*Math.sin(a)+dy*Math.cos(a))];
}
// Use the rendered triangles for selection, including rotated, flipped and warped pixels.
function hit(item,point){
 if(!Number.isFinite(point?.x)||!Number.isFinite(point?.y))return false;
 const local=unproject(item,point),points=input(item);
 const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
 return TRIANGLES.some(indices=>{
   const [a,b,c]=indices.map(i=>points[i]);
   return cross(a,b,local)>=-0.01&&cross(b,c,local)>=-0.01&&cross(c,a,local)>=-0.01;
 });
}
function scaled(points,sx,sy){return points.map(([x,y])=>[x*sx,y*sy]);}
function preset(item,type){
 const p=fresh(item.width,item.height),w=item.width,h=item.height;
 if(type==="trapezoid"){
   for(let x=0;x<3;x++)p[x][0]*=.72;
   p[3][0]*=.87;p[5][0]*=.87;
 }else if(type==="arch"){
   p[0][1]+=h*.08;p[1][1]-=h*.16;p[2][1]+=h*.08;
   p[4][1]-=h*.09;
 }
 return p;
}
function draw(ctx,image,item){
 const points=input(item),sw=image.naturalWidth,sh=image.naturalHeight;
 const source=points.map((_,i)=>[(i%3)*sw/2,Math.floor(i/3)*sh/2]);
 for(const indices of TRIANGLES){
   const [s0,s1,s2]=indices.map(i=>source[i]);
   const [d0,d1,d2]=indices.map(i=>points[i]);
   const ax=s1[0]-s0[0],ay=s1[1]-s0[1],bx=s2[0]-s0[0],by=s2[1]-s0[1],det=ax*by-ay*bx;
   if(Math.abs(det)<.001)continue;
   const a=((d1[0]-d0[0])*by-(d2[0]-d0[0])*ay)/det;
   const b=((d1[1]-d0[1])*by-(d2[1]-d0[1])*ay)/det;
   const c=(ax*(d2[0]-d0[0])-bx*(d1[0]-d0[0]))/det;
   const d=(ax*(d2[1]-d0[1])-bx*(d1[1]-d0[1]))/det;
   const e=d0[0]-a*s0[0]-c*s0[1],f=d0[1]-b*s0[0]-d*s0[1];
   ctx.save();
   ctx.beginPath();ctx.moveTo(...d0);ctx.lineTo(...d1);ctx.lineTo(...d2);ctx.closePath();ctx.clip();
   ctx.transform(a,b,c,d,e,f);ctx.drawImage(image,0,0);
   ctx.restore();
 }
}
const api={TRIANGLES,fresh,valid,input,project,unproject,hit,scaled,preset,draw};
if(typeof module!=="undefined")module.exports=api;else root.InteriorWarp=api;
})(globalThis);
