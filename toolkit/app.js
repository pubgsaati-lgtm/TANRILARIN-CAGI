(function () {
  "use strict";
  const schema = globalThis.LivingSchema;
  const drafts = JSON.parse(JSON.stringify(schema.defaults));
  let kind = "powers";
  let section = "";
  const get = id => document.getElementById(id);
  const labels = {cinni:"Cinni değişimi",ilahi:"İlahi değişimi",cooldown:"Bekleme (dakika)",name:"Görünen ad",minutes:"Süre (dakika)",required:"Gereken bilgi",gain:"Öğrenme",duration:"Tören süresi",wage:"Görev ücreti"};
  Object.assign(labels,{gift_trust:"Hediye için güven",gift_keep:"NPC'nin kendine ayırdığı adet",delay:"Defin gecikmesi (dakika)",ceremony_window:"Tören öncesi/sonrası süre",maximum:"En fazla gönüllü",loyalty:"Gereken sadakat",hunger_limit:"Açlıkta ayrılma eşiği",radius:"Takip mesafesi",birth_days:"Yeni ailede doğuma kadar gün",old_age:"Yaşlılık ölümü taban yaşı",student:"Hafız adayı bilgisi",teacher:"Hoca bilgisi",senior:"Hoca efendi bilgisi",leader:"Şeyh bilgisi",knowledge:"Görev için bilgi",lessons:"Tamamlanmış ders",respect:"Saygınlık",misses:"Görevden alınma ihmal sayısı"});
  function refresh() {
    const errors = schema.validate(kind,drafts[kind]);
    get("notice").textContent = errors.length ? errors.join("\n") : `Geçerli · content/living/${kind}.json · Değişiklikler indirilene kadar yalnız bu sekmede.`;
    get("export").disabled = errors.length > 0;
    get("preview").textContent = JSON.stringify(drafts[kind],null,2);
    document.querySelectorAll("canvas[data-region]").forEach(map=>{
      const context=map.getContext("2d");
      context.clearRect(0,0,map.width,map.height);
      context.strokeStyle="#c8ad75"; context.fillStyle="#e4d4ad"; context.font="11px sans-serif";
      for (const [key,entry] of Object.entries(drafts.zones.regions[map.dataset.region])) {
        context.strokeRect(entry.x/4,entry.y/4,entry.width/4,entry.height/4);
        context.fillText(key,entry.x/4,entry.y/4+12);
      }
    });
  }
  function field(parent, title, value, change) {
    const label = document.createElement("label");
    label.className = "field";
    label.textContent = title;
    const input = document.createElement("input");
    input.type = typeof value === "boolean" ? "checkbox" : typeof value === "number" ? "number" : "text";
    input.value = value;
    input.checked = value === true;
    input.addEventListener("input",() => { change(input.type === "checkbox" ? input.checked : input.type === "number" ? (input.value === "" ? null : Number(input.value)) : input.value); refresh(); });
    label.append(input);
    parent.append(label);
  }
  function group(title) {
    const box = document.createElement("fieldset");
    const legend = document.createElement("legend");
    legend.textContent = title;
    box.append(legend);
    get("fields").append(box);
    return box;
  }
  function render() {
    get("fields").replaceChildren();
    get("title").textContent = kind === "tuning" ? {storage:"Ev stok / hediye",burials:"Defin ve cenaze",ranks:"Rütbe bilgisi",official:"İş teklifi",family:"Aile yaşam döngüsü",escort:"Gönüllü takip grubu"}[section] : {powers:"Güç ve sebep–sonuç kuralları",worship:"Beş vakit oyun takvimi",lessons:"Dersler ve bilgi gereksinimleri"}[kind];
    document.querySelectorAll("[data-kind]").forEach(button => button.setAttribute("aria-pressed",String(button.dataset.kind === kind && (button.dataset.section || "") === section)));
    get("new-lesson").hidden = kind !== "lessons";
    get("new-event").hidden = kind !== "events";
    get("new-zone").hidden = kind !== "zones";
    if (kind==="events") get("title").textContent = "Sebep → koşul → sonuç · Tek seferlik ve bekleme süreli";
    if (kind==="zones") get("title").textContent = "Özel bölgeler · Harita koordinatları ve günlük yenilenme";
    const data = drafts[kind];
    if (kind === "zones") {
      for (const [region,entries] of Object.entries(data.regions)) {
        const map = document.createElement("canvas");
        map.dataset.region=region;
        map.width=600; map.height=390; map.style.maxWidth="100%"; map.style.background="#18221c";
        get("fields").append(map);
        const context = map.getContext("2d");
        context.strokeStyle="#c8ad75"; context.fillStyle="#e4d4ad"; context.font="11px sans-serif";
        for (const [key,entry] of Object.entries(entries)) {
          context.strokeRect(entry.x/4,entry.y/4,entry.width/4,entry.height/4);
          context.fillText(key,entry.x/4,entry.y/4+12);
          const box=group(`${region} · ${key}`);
          for (const [property,value] of Object.entries(entry)) field(box,property==="access" ? "Erişim: public / followers / closed" : property,value,next=>{entry[property]=next;});
          if (["fish","field"].includes(key)) {
            const remove=document.createElement("button"); remove.textContent="Bölgeyi kaldır"; remove.onclick=()=>{delete entries[key]; render();}; box.append(remove);
          }
        }
      }
    } else if (kind==="events") {
      for (const [key,entry] of Object.entries(data.rules)) {
        const box=group(key);
        const info=document.createElement("p"); info.textContent=`Sebep: ${schema.eventTypes.join(", ")} → koşullar → sonuçlar`; box.append(info);
        for (const [property,value] of Object.entries(entry)) {
          if (property==="effects") for (const [effect,magnitude] of Object.entries(value)) field(box,`Sonuç: ${effect}`,magnitude,next=>{value[effect]=next;});
          else field(box,property,value,next=>{entry[property]=next;});
        }
        const remove=document.createElement("button"); remove.textContent="Kuralı kaldır"; remove.onclick=()=>{delete data.rules[key]; render();}; box.append(remove);
      }
    } else if (kind === "tuning") {
      const box = group("Oyun kuralları · tuning.json");
      for (const [key,value] of Object.entries(data[section])) field(box,labels[key] || key,value,next => {data[section][key] = next;});
    } else if (kind === "powers" || kind === "lessons") {
      const entries = kind === "powers" ? data.rules : data.lessons;
      for (const [key, entry] of Object.entries(entries)) {
        const box = group(key);
        for (const property of Object.keys(entry)) field(box,labels[property] || property,entry[property],value => {entry[property] = value;});
      }
    } else {
      data.times.forEach((time,index) => {
        const box = group(`Vakit ${index+1}`);
        field(box,"Ad",data.names[index],value => {data.names[index] = value;});
        field(box,"Gece yarısından itibaren dakika",time,value => {data.times[index] = value;});
      });
      const season = group("Mevsimler");
      ["İlkbahar","Yaz","Sonbahar","Kış"].forEach((title,index) => field(season,`${title} · dakika ofseti`,data.season_offsets[index],value => {data.season_offsets[index] = value;}));
      const other = group("Görev");
      for (const key of ["duration","wage"]) field(other,labels[key],data[key],value => {data[key] = value;});
      const worshipFields = {ceremony_minutes:"Yerel tören süresi (dakika)",travel_lead_minutes:"Yola çıkış öncesi süre (dakika)",early_entry_minutes:"Erken giriş aralığı (dakika)",entry_interval_minutes:"Kapı giriş aralığı (dakika)",door_timeout_minutes:"Kapıda bekleme sınırı (dakika)"};
      // Legacy imports retain their exact fields; runtime supplies omitted options.
      for (const [key,title] of Object.entries(worshipFields)) if (Object.hasOwn(data,key)) field(other,title,data[key],value => {data[key] = value;});
    }
    refresh();
  }
  get("add-event").addEventListener("click",()=>{
    const key=get("event-id").value.trim();
    if (!/^[a-z][a-z0-9_]{0,79}$/.test(key) || Object.hasOwn(drafts.events.rules,key) || ["constructor","prototype"].includes(key)) {get("notice").textContent="Benzersiz küçük harfli kimlik gerekiyor."; return;}
    drafts.events.rules[key]={event:"aid",minimum_trust:0,minimum_age:18,follower_only:false,cooldown:1440,effects:{trust:1,fear:0,hostility:0,ilahi:0,cinni:0},message:"Yardımını unutmadım."};
    render();
  });
  get("add-zone").addEventListener("click",()=>{
    const entries=drafts.zones.regions[get("zone-region").value], key=get("zone-type").value;
    if (!Object.hasOwn(entries,key)) entries[key]=structuredClone(schema.defaults.zones.regions.sile[key]);
    render();
  });
  document.querySelectorAll("[data-kind]").forEach(button => button.addEventListener("click",() => {kind = button.dataset.kind; section = button.dataset.section || ""; render();}));
  get("import").addEventListener("change",async event => {
    const file = event.target.files[0];
    if (!file) return;
    const selected = kind;
    try {
      if (file.size > 2000000) throw new Error("En fazla 2 MB JSON açılabilir.");
      const data = JSON.parse(await file.text());
      const errors = schema.validate(selected,data);
      if (errors.length) throw new Error(errors.join("\n"));
      drafts[selected] = data;
      if (kind === selected) render();
    } catch (error) {get("notice").textContent = `İçe aktarma reddedildi; taslak korundu.\n${error.message}`;}
    event.target.value = "";
  });
  get("export").addEventListener("click",() => {
    if (schema.validate(kind,drafts[kind]).length) return refresh();
    const url = URL.createObjectURL(new Blob([JSON.stringify(drafts[kind],null,2)+"\n"],{type:"application/json"}));
    const link = document.createElement("a");
    link.href = url; link.download = `${kind}.json`; link.click();
    setTimeout(() => URL.revokeObjectURL(url),1000);
  });
  get("reset").addEventListener("click",() => {
    if (!confirm("Bu editörün indirilmemiş değişiklikleri silinsin mi?")) return;
    if (kind === "tuning") drafts.tuning[section] = JSON.parse(JSON.stringify(schema.defaults.tuning[section]));
    else drafts[kind] = JSON.parse(JSON.stringify(schema.defaults[kind]));
    render();
  });
  get("add").addEventListener("click",() => {
    const identifier = get("lesson-id").value.trim();
    if (!/^[a-z][a-z0-9_]*$/.test(identifier) || ["constructor","prototype","__proto__"].includes(identifier) || Object.hasOwn(drafts.lessons.lessons,identifier)) {
      get("notice").textContent = "Benzersiz, küçük harf/rakam/alt çizgili bir kimlik gir."; return;
    }
    drafts.lessons.lessons[identifier] = {name:"Yeni ders",minutes:60,required:5,gain:1};
    get("lesson-id").value = ""; render();
  });
  window.addEventListener("beforeunload",event => {
    if (JSON.stringify(drafts) === JSON.stringify(schema.defaults)) return;
    event.preventDefault(); event.returnValue = "";
  });
  render();
})();
