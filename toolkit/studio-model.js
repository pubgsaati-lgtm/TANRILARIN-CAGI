(function(root){
  "use strict";
  const paint=typeof module!=="undefined"?require("./collision-paint.js"):root.CollisionPaint;
  const copy=value=>JSON.parse(JSON.stringify(value));
  const clamp=(value,min,max)=>Math.max(min,Math.min(max,value));
  class History {
    constructor(data){this.data=copy(data);this.past=[];this.future=[];}
    checkpoint(){this.past.push(copy(this.data));if(this.past.length>80)this.past.shift();this.future=[];}
    change(action){this.checkpoint();action(this.data);return this.data;}
    undo(){if(this.past.length){this.future.push(copy(this.data));this.data=this.past.pop();}return this.data;}
    redo(){if(this.future.length){this.past.push(copy(this.data));this.data=this.future.pop();}return this.data;}
  }
  const snap=(value,grid)=>grid>0?Math.round(value/grid)*grid:value;
  function furnitureDefaults(item){
    const result=copy(item);
    if(['res://assets/packs/dergah-kit/divan.png','res://assets/packs/room-kit/divan.png'].includes(item.asset)&&item.behavior==='decor'&&item.seatable===undefined){
      result.behavior='seat';result.seatable=true;result.layer='object';
      if(!result.seat_boxes)result.seat_boxes=[{x:0,y:0,width:Math.max(8,item.width/2),height:Math.max(8,item.height/4)}];
    }
    return result;
  }
  function resize(item,handle,point,proportional=false){
    const result=copy(item),angle=item.angle*Math.PI/180,cos=Math.cos(angle),sin=Math.sin(angle);
    const dx=point.x-item.x,dy=point.y-item.y,local=[dx*cos+dy*sin,-dx*sin+dy*cos];
    let width=handle[0]?clamp(handle[0]*local[0]+item.width/2,16,400):item.width;
    let height=handle[1]?clamp(handle[1]*local[1]+item.height/2,16,400):item.height;
    if(proportional&&handle[0]&&handle[1]){
      const scale=clamp(Math.max(width/item.width,height/item.height),Math.max(16/item.width,16/item.height),Math.min(400/item.width,400/item.height));
      width=item.width*scale;height=item.height*scale;
    }
    const offsetX=handle[0]*(width-item.width)/2,offsetY=handle[1]*(height-item.height)/2;
    result.x=clamp(item.x+offsetX*cos-offsetY*sin,120,1160);
    result.y=clamp(item.y+offsetX*sin+offsetY*cos,55,620);
    result.width=width;result.height=height;
    if(Array.isArray(item.warp))result.warp=item.warp.map(([x,y])=>[x*width/item.width,y*height/item.height]);
    if(Array.isArray(item.seat_boxes))result.seat_boxes=item.seat_boxes.map(box=>{
      const bw=clamp(box.width*width/item.width,8,width),bh=clamp(box.height*height/item.height,8,height);
      return {x:clamp(box.x*width/item.width,(-width+bw)/2,(width-bw)/2),y:clamp(box.y*height/item.height,(-height+bh)/2,(height-bh)/2),width:bw,height:bh};
    });
    return result;
  }
  function duplicate(items,selected,makeId){
    return items.filter(item=>selected.includes(item.id)).map(item=>{
      const cloned=copy(item);cloned.id=makeId();cloned.x=clamp(item.x+24,120,1160);cloned.y=clamp(item.y+24,55,620);
      for(const key of ["studio_id","shelf_id","books","copies","occupant","reservation"])delete cloned[key];
      return cloned;
    });
  }
  function align(items,selected,mode){
    const result=copy(items),group=result.filter(item=>selected.includes(item.id));
    if(group.length<2)return result;
    const axis=["left","center","right"].includes(mode)?"x":"y";
    const values=group.map(item=>item[axis]);
    const target=["left","top"].includes(mode)?Math.min(...values):["right","bottom"].includes(mode)?Math.max(...values):values.reduce((sum,value)=>sum+value,0)/values.length;
    group.forEach(item=>item[axis]=target);return result;
  }
  function walls(kind){
    const result=[];
    if(["village_house","dergah","tekke"].includes(kind))result.push([430,190,14,170],[430,460,14,65]);
    if(["dergah","tekke"].includes(kind))result.push([850,190,14,170],[850,460,14,65]);
    if(["mescit","tekke"].includes(kind))for(const column of [340,940])for(const row of [265,465])result.push([column,row,18,18]);
    return result;
  }
  function routes(items,kind="house",collision_paths=[]){
    const rectangles=items.filter(item=>item.solid).map(item=>{
      const angle=item.angle*Math.PI/180,width=Math.abs(Math.cos(angle))*item.collision.width+Math.abs(Math.sin(angle))*item.collision.height,height=Math.abs(Math.sin(angle))*item.collision.width+Math.abs(Math.cos(angle))*item.collision.height;
      return [item.x-width/2,item.y-height/2,width,height];
    }).concat(walls(kind));
    const walkable=(x,y)=>x>=180&&x<1100&&y>=181&&y<603&&!rectangles.some(([left,top,width,height])=>x>=left-10&&x<left+width+10&&y>=top-10&&y<top+height+10)&&!collision_paths.some(stroke=>paint.hit(stroke,[x,y],10));
    const start=[23,19],queue=[],visited=new Set(),points=[];
    const entryBlocked=!walkable(640,565)||!walkable(640,570);
    if(!entryBlocked){queue.push(start);visited.add(start.join(","));}
    for(let cursor=0;cursor<queue.length;cursor++){
      const [column,row]=queue[cursor];points.push([180+20*column,190+20*row]);
      for(const [dx,dy]of [[1,0],[-1,0],[0,1],[0,-1]]){
        const next=[column+dx,row+dy],key=next.join(",");
        if(next[0]<0||next[0]>46||next[1]<0||next[1]>20||visited.has(key)||!walkable(180+20*next[0],190+20*next[1]))continue;
        visited.add(key);queue.push(next);
      }
    }
    const blocked=items.filter(item=>item.behavior!=="decor"&&!points.some(([x,y])=>Math.hypot(x-item.x,y-item.y)<=90)).map(item=>item.id);
    return {entryBlocked,blocked,points,walls:walls(kind)};
  }
  const asset=name=>"res://assets/packs/room-kit/"+name+".png";
  function prop(name,behavior,x,y,width=110,height=90){
    return {id:"template",asset:asset(name==="candle"?"candle_unlit":name),behavior,x,y,width,height,angle:0,z:name==="rug"?-1:0,flip_x:false,flip_y:false,solid:behavior!=="decor",collision:{width:Math.min(width,100),height:35}};
  }
  const templates=[
    {id:"poor",name:"Fakir evi",items:[prop("bed","bed",280,300,150,110),prop("table","decor",640,340),prop("cushion","seat",570,420,65,45),prop("candle","decor",710,340,35,65),prop("cauldron","decor",960,390,90,80)]},
    {id:"rich",name:"Zengin evi",items:[prop("divan","seat",640,270,180,100),prop("rug","decor",640,390,300,180),prop("bookshelf","bookshelf",290,300,130,120),prop("cabinet","decor",970,280,130,150),prop("table","decor",640,390),prop("fireplace_unlit","fireplace",970,435,140,160)]},
    {id:"lodge",name:"Dergâh",items:[prop("rug","decor",640,390,300,190),prop("divan","seat",640,260,180,95),prop("bookshelf","bookshelf",280,300,110,120),...[[550,360],[730,360],[550,450],[730,450]].map(([x,y])=>prop("cushion","seat",x,y,60,45))]},
    {id:"herbalist",name:"Aktar",items:[prop("cabinet","decor",300,280,130,140),prop("bookshelf","bookshelf",970,280,125,120),prop("table","altar",640,300,140,100),prop("herbs","decor",300,410,90,100),prop("mortar","decor",640,295,45,40)]},
    {id:"ritual",name:"Gizli ayin odası",items:[prop("altar","altar",640,300,160,100),prop("bookshelf","bookshelf",300,300,130,125),prop("rug","decor",640,430,260,150),prop("candle","decor",510,320,35,70),prop("candle","decor",770,320,35,70)]}
  ];
  function instantiate(id,makeId){
    const template=templates.find(entry=>entry.id===id);if(!template)return [];
    return template.items.map(item=>{
      const result=copy(item);result.id="object_"+makeId();
      if(item.asset.endsWith("/candle_unlit.png"))result.effect={kind:"candle",x:0,y:-17,scale:0.7,enabled:true};
      if(item.behavior==="fireplace")result.effect={kind:"fire",x:0,y:40,scale:0.65,enabled:true};
      if(item.asset.endsWith("/cauldron.png"))result.effect={kind:"steam",x:0,y:-12,scale:0.7,enabled:true};
      return result;
    });
  }
  const api={History,snap,resize,furnitureDefaults,duplicate,align,routes,templates,instantiate};
  if(typeof module!=="undefined")module.exports=api;else root.StudioModel=api;
})(globalThis);
