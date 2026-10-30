(function(root){
 const api={validate(doc){return doc&&doc.schema_version===1&&Object.keys(doc).length===2&&typeof doc.walk_multiplier==='number'&&Number.isFinite(doc.walk_multiplier)&&doc.walk_multiplier>=0.5&&doc.walk_multiplier<=3?[]:['Yürüme hızı 0,5 ile 3 arasında olmalı.'];}};
 if(typeof module!=='undefined')module.exports=api;else root.MovementSchema=api;
})(globalThis);
