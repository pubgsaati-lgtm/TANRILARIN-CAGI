(function (root) {
  'use strict';
  const filename = 'mystery_chapter.json';
  const maxBytes = 1048576;
  const sections = Object.freeze({dreams:'Rüyalar', regions:'Keşif bölgeleri / odalar', encounters:'Karşılaşmalar', rituals:'Ayinler'});
  const ids = Object.freeze({
    dreams:['rings','flood','ash','mirror','procession','stars'],
    regions:['sanctum','barrow','spring','observatory'],
    encounters:['whisper','scribe','mourner','keeper','reed','double','bell','watcher'],
    rituals:['ring_vigil','ash_sun','water_memory','leaf_farewell','rain_wave','quiet_seed','star_watch','dawn_lens']
  });
  const links = {sanctum:['cave','cave_map'],barrow:['dig','treasure_map'],spring:['fairy',''],observatory:['angel','angel_mark']};
  const fields = {
    dreams:['id','name','text','listen','follow','question','calm','shadow','reason','branch','reward'],
    regions:['id','name','site','clue','color','rooms'],
    rooms:['name','text','symbol','obstacles'],
    encounters:['id','region','room','name','text','item','kind','gentle','investigate','force'],
    rituals:['id','region','name','symbol','item','amount','start','end','minutes','weather','max_fear','branch','knowledge','success']
  };
  const symbols = ['ring','sun','wave','leaf','star'];
  const items = ['food.bread','food.water','core.herb','core.wax','core.chalk'];
  const object = value => value !== null && typeof value === 'object' && !Array.isArray(value);
  const integer = (value,min,max) => Number.isInteger(value) && value >= min && value <= max;
  const clone = value => JSON.parse(JSON.stringify(value));
  function validate(value) {
    const errors = [];
    const fail = (path, message) => errors.push(path + ': ' + message);
    function shape(row, keys, path) {
      if (!object(row)) { fail(path,'Nesne gerekli.'); return false; }
      if (Object.keys(row).length !== keys.length || keys.some(key => !Object.hasOwn(row,key))) {
        fail(path,'Eksik veya desteklenmeyen alan var.'); return false;
      }
      return true;
    }
    function text(row,key,path,max=2000) {
      if (typeof row[key] !== 'string' || row[key].trim().length < 1 || [...row[key]].length > max) fail(path+'.'+key,`1–${max} karakter gerekli.`);
    }
    function choice(row,key,values,path) { if (!values.includes(row[key])) fail(path+'.'+key,'Desteklenmeyen değer.'); }
    function number(row,key,min,max,path) { if (!integer(row[key],min,max)) fail(path+'.'+key,`${min}–${max} arasında tam sayı gerekli.`); }
    if (!shape(value,Object.keys(sections),'katalog')) return errors;
    for (const section of Object.keys(sections)) {
      const rows = value[section];
      if (!Array.isArray(rows) || rows.length !== ids[section].length) { fail(section,`${ids[section].length} kayıt gerekli.`); continue; }
      const seen = new Set();
      rows.forEach((row,index) => {
        const path = `${section}[${index}]`;
        if (!shape(row,fields[section],path)) return;
        if (!ids[section].includes(row.id) || seen.has(row.id)) fail(path+'.id','Kimlik değiştirilemez veya yinelenemez.');
        seen.add(row.id);
        text(row,'name',path,100);
        if (section === 'dreams') {
          for (const key of ['text','listen','follow','question','calm','shadow','reason']) text(row,key,path,['listen','follow','question'].includes(key)?100:2000);
          choice(row,'branch',['ilahi','kara'],path); number(row,'reward',1,10,path);
        } else if (section === 'regions') {
          if (!links[row.id] || row.site !== links[row.id][0] || row.clue !== links[row.id][1]) fail(path,'Keşif noktası / ipucu bağlantısı değiştirilemez.');
          if (typeof row.color !== 'string' || !/^[a-fA-F0-9]{6}$/.test(row.color)) fail(path+'.color','Altı basamaklı renk gerekli.');
          if (!Array.isArray(row.rooms) || row.rooms.length !== 3) { fail(path+'.rooms','Üç oda gerekli.'); return; }
          row.rooms.forEach((room,roomIndex) => {
            const at = `${path}.rooms[${roomIndex}]`;
            if (!shape(room,fields.rooms,at)) return;
            text(room,'name',at,100); text(room,'text',at); choice(room,'symbol',symbols,at);
            if (!Array.isArray(room.obstacles) || room.obstacles.length > 8) { fail(at+'.obstacles','En fazla 8 engel olabilir.'); return; }
            room.obstacles.forEach((rect,rectIndex) => {
              const p = `${at}.obstacles[${rectIndex}]`;
              if (!Array.isArray(rect) || rect.length !== 4 || !rect.every(n=>integer(n,0,800))) { fail(p,'[x,y,genişlik,yükseklik] tam sayıları gerekli.'); return; }
              const [x,y,w,h] = rect;
              if (w<10 || h<10 || x+w>755 || y+h>460) fail(p,'Engel oda sınırlarının dışında veya boyutu 10’dan küçük.');
              for (const [px,py,pw,ph] of [[360,65,80,395],[45,65,710,80],[45,410,710,50]]) {
                if (x-16<px+pw && x+w+16>px && y-16<py+ph && y+h+16>py) fail(p,'Merkez, kuzey ve güney geçişleri oyuncu genişliğiyle açık kalmalı.');
              }
            });
          });
        } else {
          choice(row,'region',ids.regions,path); choice(row,'item',section==='encounters'?['food.bread','food.water','core.herb','core.wax']:['core.wax','core.chalk','core.herb','food.water'],path);
          const indexInIds = ids[section].indexOf(row.id);
          if (indexInIds>=0 && row.region!==ids.regions[Math.floor(indexInIds/2)]) fail(path+'.region','Kalıcı kayıt için bölge bağlantısı değiştirilemez.');
          if (section === 'encounters') {
            for (const key of ['text','gentle','investigate','force']) text(row,key,path);
            choice(row,'kind',['trick','presence','ambiguous'],path); number(row,'room',0,1,path);
            if (indexInIds>=0 && row.room!==indexInIds%2) fail(path+'.room','Kalıcı kayıt için oda bağlantısı değiştirilemez.');
          } else {
            text(row,'success',path); choice(row,'symbol',symbols,path); choice(row,'weather',['any','rain','clear'],path); choice(row,'branch',['ilahi','kara'],path);
            for (const [key,min,max] of [['amount',1,10],['start',0,23],['end',0,23],['minutes',5,120],['max_fear',0,100],['knowledge',1,10]]) number(row,key,min,max,path);
          }
        }
      });
    }
    return errors;
  }
  function parse(text) {
    if (typeof text !== 'string' || new TextEncoder().encode(text).length > maxBytes) throw Error('Katalog en fazla 1 MB olabilir.');
    const value = JSON.parse(text.replace(/^\uFEFF/,''));
    const errors = validate(value); if (errors.length) throw Error(errors.join('\n'));
    return value;
  }
  function createEditor() {
    let current = null;
    return {
      get current() { return current ? clone(current) : null; },
      import(text) { const candidate = parse(text); current = candidate; },
      rows(section) { return current && Object.hasOwn(sections,section) ? clone(current[section]) : []; },
      update(section,index,text) {
        if (!current || !Object.hasOwn(sections,section) || !integer(index,0,current[section].length-1)) throw Error('Önce geçerli bir kayıt seç.');
        if (typeof text !== 'string' || text.length>maxBytes) throw Error('Kayıt boyutu sınırı aşıldı.');
        const candidate = clone(current); candidate[section][index] = JSON.parse(text);
        const errors = validate(candidate); if (errors.length) throw Error(errors.join('\n'));
        current = candidate;
      },
      export() {
        const errors = validate(current); if (errors.length) throw Error(errors.join('\n'));
        return JSON.stringify(current,null,2)+'\n';
      }
    };
  }
  const api = {filename,maxBytes,sections,ids,symbols,items,validate,parse,createEditor};
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.MysteryCatalog = api;
})(globalThis);
