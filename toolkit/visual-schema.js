(function(root){
  "use strict";
  function validate(data) {
    const errors=[];
    if (!data || data.schema_version!==1 || !data.entries || Array.isArray(data.entries) || typeof data.entries!=="object" || Object.keys(data.entries).length>1000) return ["Görsel kataloğu geçersiz."];
    for (const [id,entry] of Object.entries(data.entries)) {
      if (!/^[a-zA-Z0-9_.-]{1,100}$/.test(id) || !entry || typeof entry!=="object" || Array.isArray(entry)) { errors.push("Kimlik / kayıt geçersiz."); continue; }
      for (const field of ["width","height"]) if (field in entry && (!Number.isFinite(entry[field]) || entry[field]<16 || entry[field]>400)) errors.push(`${id}: boyut 16–400 olmalı.`);
      for (const slot of ["icon","world"]) {
        if (!(slot in entry)) continue;
        const ref=entry[slot];
        if (!ref || typeof ref!=="object") { errors.push(`${id}: görsel tanımı gerekli.`); continue; }
        if ("png" in ref) {
          if (typeof ref.png!=="string" || ref.png.length>1400000 || !/^iVBORw0KGgo[A-Za-z0-9+/]*={0,2}$/.test(ref.png)) errors.push(`${id}: en fazla 1 MB PNG yükle.`);
        } else if (typeof ref.path!=="string" || !/^res:\/\/assets\/[a-zA-Z0-9_./-]+\.png$/.test(ref.path) || ref.path.includes("..")) errors.push(`${id}: güvenli assets PNG yolu gerekli.`);
        if ("cell" in ref && (!Array.isArray(ref.cell) || ref.cell.length!==4 || ref.cell.some(value=>!Number.isInteger(value)||value<0||value>16) || ref.cell[2]<1 || ref.cell[3]<1 || ref.cell[0]>=ref.cell[2] || ref.cell[1]>=ref.cell[3])) errors.push(`${id}: atlas hücresi geçersiz.`);
      }
    }
    return errors;
  }
  const api={validate};
  if (typeof module!=="undefined") module.exports=api;
  else root.VisualSchema=api;
})(globalThis);
