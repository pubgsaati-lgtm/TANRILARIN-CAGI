(function(root) {
  "use strict";
  const schema = typeof module !== "undefined" ? require("./schema.js") : root.LivingSchema;
  const visuals = typeof module !== "undefined" ? require("./visual-schema.js") : root.VisualSchema;
  const interiors = typeof module !== "undefined" ? require("./interior-schema.js") : root.InteriorSchema;
  const maps = typeof module !== "undefined" ? require("./map-model.js") : root.MapModel;
  const materials = typeof module !== "undefined" ? require("./material-schema.js") : root.MaterialSchema;
  const kinds = ["world","powers","worship","lessons","tuning","zones","events","visuals","interiors","maplayout","materials"];
  const object = value => value !== null && typeof value === "object" && !Array.isArray(value);
  const integer = (value, low, high) => Number.isSafeInteger(value) && value >= low && value <= high;
  function worldErrors(data) {
    if (!object(data) || data.schema_version !== 1 || !object(data.regions) || Object.keys(data.regions).length !== 2) return ["Dünya şeması geçersiz."];
    const errors = [];
    for (const region of ["karakuyu","sile"]) {
      const entry = data.regions[region];
      if (!object(entry)) { errors.push(`${region}: tanım gerekli.`); continue; }
      if (typeof entry.culture !== "string" || entry.culture.length > 150 || !integer(entry.prayer_offset,-30,30)) errors.push(`${region}: kültür / saat geçersiz.`);
      for (const field of ["roof","ground"]) if (typeof entry[field] !== "string" || !/^#(?:[0-9a-f]{6}|[0-9a-f]{8})$/i.test(entry[field])) errors.push(`${region}: renk #RRGGBB olmalı.`);
      for (const field of ["npcs","homes"]) {
        if (!Array.isArray(entry[field]) || entry[field].length>32) { errors.push(`${region}.${field}: en fazla 32 kayıt.`); continue; }
        const seen = new Set();
        for (const record of entry[field]) {
          if (!object(record)) { errors.push("Kayıt nesne olmalı."); continue; }
          if (!integer(record.id,0,31) || seen.has(record.id)) errors.push("Kimlik 0..31 ve benzersiz olmalı.");
          seen.add(record.id);
          if (!integer(record.x,100,2300) || !integer(record.y,200,1460)) errors.push("Koordinat harita sınırını aşıyor.");
          if (field === "npcs") {
            for (const label of ["name","job"]) if (typeof record[label] !== "string" || !record[label].length || record[label].length>80) errors.push("NPC adı / mesleği geçersiz.");
          } else if (!integer(record.style,0,4)) errors.push("Ev stili 0..4 olmalı.");
        }
      }
    }
    return errors;
  }
  function validate(bundle, currentRevision) {
    if (!object(bundle) || bundle.bridge_version!==2 || !integer(bundle.revision,1,1000000) || !integer(bundle.parent_revision,0,999999) || bundle.revision!==bundle.parent_revision+1 || !object(bundle.documents)) return ["Bridge V2 paket şeması geçersiz."];
    const errors = [];
    if (bundle.parent_revision!==currentRevision) errors.push("Eski / yanlış temel sürüm; güncel paketten devam et.");
    if (!Object.keys(bundle.documents).length) errors.push("Paket boş.");
    for (const [kind,data] of Object.entries(bundle.documents)) {
      if (!kinds.includes(kind)) { errors.push(`İzin verilmeyen belge: ${kind}`); continue; }
      errors.push(...(kind==="maplayout" ? (maps ? maps.validate(data) : ["Harita editörünü aç."]) : kind==="materials" ? (materials ? materials.validate(data) : ["Malzeme editörünü aç."]) : kind==="world" ? worldErrors(data) : kind==="visuals" ? visuals.validate(data) : kind==="interiors" ? (interiors ? interiors.validate(data) : ["İç mekân editörünü kullan."]) : schema.validate(kind,data)).map(error => `${kind}: ${error}`));
    }
    return errors;
  }
  const api = {validate,worldErrors,kinds};
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.ToolkitBridge = api;
})(globalThis);
