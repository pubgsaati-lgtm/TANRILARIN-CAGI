(function(root) {
  "use strict";
  const lights=typeof module!=="undefined"?require("./window-lights-model.js"):root.WindowLightModel;
  const behaviors=["decor","bookshelf","seat","fireplace","door","altar","bed","standing","stair","light_switch"];
  const layers=["floor","wall","object","ceiling"];
  const paint=typeof module!=="undefined"?require("./collision-paint.js"):root.CollisionPaint;
  const mesh=typeof module!=="undefined"?require("./interior-warp.js"):root.InteriorWarp;
  const object=value=>value&&typeof value==="object"&&!Array.isArray(value);
  const number=(value,min,max)=>Number.isFinite(value)&&value>=min&&value<=max;
  function validate(data) {
    if(!object(data)||data.schema_version!==1||!object(data.rooms)||Object.keys(data.rooms).length>100) return ["İç mekân şeması geçersiz."];
    const errors=[...lights.validate(data.window_lights),...paint.validate(data.collision_paths,1280,720,name=>/^[a-zA-Z0-9_.-]{1,120}$/.test(name)&&!["__proto__","constructor","prototype"].includes(name))];
    if(data.room_plans!==undefined){
      if(!object(data.room_plans))errors.push('Kat planları geçersiz.');
      else for(const [key,v] of Object.entries(data.room_plans))if(!/^[a-zA-Z0-9_.-]{1,120}$/.test(key)||['__proto__','constructor','prototype'].includes(key)||!object(v)||!/^anatolian_[1-5]$/.test(v.plan)||![0,1].includes(v.floor))errors.push('Kat planı seçimi geçersiz.');
    }
    for(const [room,items] of Object.entries(data.rooms)) {
      if(["__proto__","constructor","prototype"].includes(room)||!/^[a-zA-Z0-9_.-]{1,120}$/.test(room)||!Array.isArray(items)||items.length>100) {errors.push("Oda kimliği veya nesne sayısı geçersiz.");continue;}
      const seen=new Set();
      for(const item of items) {
        if(!object(item)||typeof item.id!=="string"||!/^[a-zA-Z0-9_.-]{1,80}$/.test(item.id)||seen.has(item.id)) {errors.push("Nesne kimliği benzersiz olmalı.");continue;}
        seen.add(item.id);
        if(item.switchable!==undefined&&typeof item.switchable!=="boolean")errors.push("Anahtar bağlantısı geçersiz.");
        if(item.behavior==="light_switch"){const r=item.switch_area;if(!object(r)||!number(r.x,0,1280)||!number(r.y,0,720)||!number(r.width,1,1280)||!number(r.height,1,720)||r.x+r.width>1280||r.y+r.height>720)errors.push("Anahtar kontrol alanı geçersiz.");}
        if(typeof item.asset!=="string"||!/^res:\/\/assets\/[^\\:\u0000-\u001f]+\.png$/i.test(item.asset)||item.asset.includes("..")) errors.push("Asset proje assets klasöründe PNG olmalı.");
        for(const [key,min,max] of [["x",120,1160],["y",55,620],["width",16,400],["height",16,400],["angle",-180,180],["z",-20,20]]) if(!number(item[key],min,max)) errors.push(`${item.id}: ${key} geçersiz.`);
        if(item.layer!==undefined&&!layers.includes(item.layer))errors.push("Katman zemin / duvar / eşya / tavan olmalı.");
        if(item.seatable!==undefined&&typeof item.seatable!=="boolean")errors.push(item.id+": oturulabilir seçimi geçersiz.");
        if(item.seat_count!==undefined&&(!Number.isInteger(item.seat_count)||item.seat_count<1||item.seat_count>6))errors.push(item.id+": minder / halı oturma yeri 1–6 olmalı.");
        if(item.seat_facing!==undefined&&(!Number.isInteger(item.seat_facing)||item.seat_facing<0||item.seat_facing>7))errors.push(item.id+": oturma yönü 8 yönden biri olmalı.");
        if(item.seat_boxes!==undefined){
          if(!Array.isArray(item.seat_boxes)||item.seat_boxes.length>6)errors.push(item.id+": en fazla 6 oturma kutusu.");
          else for(const box of item.seat_boxes){
            if(!object(box)||!number(box.x,-item.width/2,item.width/2)||!number(box.y,-item.height/2,item.height/2)
              ||!number(box.width,8,Math.min(400,item.width))||!number(box.height,8,Math.min(400,item.height))
              ||Math.abs(box.x)+box.width/2>item.width/2+0.01||Math.abs(box.y)+box.height/2>item.height/2+0.01){
              errors.push(item.id+": oturma kutusu PNG sınırı dışında veya bozuk.");
            }
          }
        }
        if(item.warp!==undefined&&!mesh.valid(item.warp))errors.push(item.id+": dokuz noktalı şekil bozulmuş veya ters dönmüş.");
        if(!behaviors.includes(item.behavior)||typeof item.flip_x!=="boolean"||typeof item.flip_y!=="boolean"||typeof item.solid!=="boolean") errors.push("Davranış veya aynalama geçersiz.");
        if(!object(item.collision)||!number(item.collision.width,1,400)||!number(item.collision.height,1,400)) errors.push("Çarpışma boyutu geçersiz.");
        if(item.behavior==="stair"&&![0,1].includes(item.target_floor))errors.push("Merdiven hedef katı 0 veya 1 olmalı.");
        if(item.effect!==undefined){
          const effect=item.effect;
          if(effect.intensity!==undefined&&!number(effect.intensity,0,5))errors.push("Işık şiddeti 0–5 olmalı.");
          if(!object(effect)||!["none","candle","fire","steam","light"].includes(effect.kind)||!number(effect.x,-200,200)||!number(effect.y,-200,200)||!number(effect.scale,0.1,4)||typeof effect.enabled!=="boolean")errors.push("Efekt ayarı geçersiz.");
        }
      }
    }
    return errors;
  }
  const api={validate,behaviors};
  if(typeof module!=="undefined") module.exports=api; else root.InteriorSchema=api;
})(globalThis);
