(function (root) {
  "use strict";
  const defaults = {
    tuning: {schema_version:1,storage:{gift_trust:75,gift_keep:1},burials:{delay:180,ceremony_window:60},escort:{maximum:10,loyalty:30,hunger_limit:80,radius:65},family:{birth_days:270,old_age:85},ranks:{student:5,teacher:15,senior:30,leader:50},official:{knowledge:20,lessons:3,respect:20,misses:5}},
    powers: {schema_version: 1, rules: {
      grave_prayer: {cinni: -1, ilahi: 1, cooldown: 1440},
      prayer: {cinni: -2, ilahi: 2, cooldown: 240},
      heal: {cinni: 0, ilahi: 2, cooldown: 1440},
      aid: {cinni: 0, ilahi: 1, cooldown: 1440},
      nightmare: {cinni: 2, ilahi: -1, cooldown: 1440},
      fire: {cinni: 4, ilahi: -2, cooldown: 1440},
      assault: {cinni: 3, ilahi: -2, cooldown: 1440}
    }},
    worship: {schema_version: 1, times: [360,750,930,1110,1260], names: ["Sabah","Öğle","İkindi","Akşam","Yatsı"], season_offsets: [0,-30,0,30], duration: 30, wage: 2},
    lessons: {schema_version: 1, lessons: {
      faith: {name: "İnanç ve ibadet", minutes: 60, required: 5, gain: 5},
      healing: {name: "Şifa ve bitkiler", minutes: 90, required: 10, gain: 5},
      ethics: {name: "Ahlak", minutes: 60, required: 5, gain: 5},
      history: {name: "Tarih", minutes: 60, required: 5, gain: 5},
      magic: {name: "Büyü kuramı", minutes: 120, required: 20, gain: 5},
      literacy: {name: "Okuma yazma", minutes: 60, required: 5, gain: 5},
      nature: {name: "Doğa bilgisi", minutes: 60, required: 5, gain: 5},
      craft: {name: "Zanaat", minutes: 90, required: 10, gain: 5}
    }}
  };
  const object = value => value !== null && typeof value === "object" && !Array.isArray(value);
  const integer = (value, low, high) => Number.isInteger(value) && value >= low && value <= high;
  const text = value => typeof value === "string" && value.trim().length > 0;
  function validate(kind, data) {
    const errors = [];
    if (!object(data) || data.schema_version !== 1) return ["Şema sürümü 1 olan JSON nesnesi gerekiyor."];
    if (kind === "powers") {
      if (!object(data.rules)) return ["rules nesnesi gerekiyor."];
      const supported = Object.keys(defaults.powers.rules);
      if (Object.keys(data.rules).length !== supported.length || supported.some(key => !Object.hasOwn(data.rules,key))) errors.push("Desteklenen yedi olay korunmalı.");
      for (const [key, rule] of Object.entries(data.rules)) {
        if (!supported.includes(key) || !object(rule) || !integer(rule.cinni,-100,100) || !integer(rule.ilahi,-100,100) || !integer(rule.cooldown,15,10080)) errors.push(`${key}: güç -100..100, bekleme 15..10080 dakika olmalı.`);
      }
    } else if (kind === "worship") {
      if (!Array.isArray(data.times) || data.times.length !== 5 || data.times.some((time,index) => !integer(time,60,1379) || (index && time-data.times[index-1]<60))) errors.push("Beş vakit, 60..1379 dakika ve en az 60 dakika aralık gerekir.");
      if (!Array.isArray(data.names) || data.names.length !== 5 || !data.names.every(text)) errors.push("Beş vakit adı gerekiyor.");
      if (!Array.isArray(data.season_offsets) || data.season_offsets.length !== 4 || !data.season_offsets.every(offset => integer(offset,-60,60))) errors.push("Dört mevsim ofseti -60..60 dakika olmalı.");
      if (!integer(data.duration,15,45) || !integer(data.wage,1,10)) errors.push("Süre 15..45 dakika, ücret 1..10 olmalı.");
    } else if (kind === "lessons") {
      if (!object(data.lessons) || !Object.keys(data.lessons).length) return ["En az bir ders gerekiyor."];
      for (const [key, lesson] of Object.entries(data.lessons)) {
        if (!text(key) || ["__proto__","constructor","prototype"].includes(key) || !object(lesson) || !text(lesson.name) || !integer(lesson.minutes,30,180) || !integer(lesson.required,5,100) || !integer(lesson.gain,1,10)) errors.push(`${key}: ad, 30..180 dakika, 5..100 önkoşul, 1..10 kazanım gerekir.`);
      }
    } else if (kind === "tuning") {
      const limits = {
        storage:{gift_trust:[0,100],gift_keep:[1,20]},
        burials:{delay:[60,1440],ceremony_window:[15,60]},
        escort:{maximum:[1,10],loyalty:[0,100],hunger_limit:[20,90],radius:[40,100]},
        family:{birth_days:[90,360],old_age:[65,100]},
        ranks:{student:[1,100],teacher:[1,100],senior:[1,100],leader:[1,100]},
        official:{knowledge:[1,100],lessons:[1,100],respect:[0,100],misses:[1,5]}
      };
      if (Object.keys(data).length !== 7) errors.push("Altı ayar bölümü korunmalı.");
      for (const [section, fields] of Object.entries(limits)) {
        if (!object(data[section]) || Object.keys(data[section]).length !== Object.keys(fields).length) {errors.push(`${section}: alanlar eksik.`); continue;}
        for (const [field, bounds] of Object.entries(fields)) if (!integer(data[section][field],...bounds)) errors.push(`${section}.${field}: ${bounds[0]}..${bounds[1]} aralığında tam sayı gerekiyor.`);
      }
      if (object(data.ranks)) {
        const ranks = ["student","teacher","senior","leader"].map(key => data.ranks[key]);
        if (ranks.some((value,index) => index && value <= ranks[index-1])) errors.push("Rütbe bilgi eşikleri artan sırada olmalı.");
      }
    } else errors.push("Desteklenmeyen editör.");
    return errors;
  }
  const api = {defaults, validate};
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.LivingSchema = api;
})(globalThis);
