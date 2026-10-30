const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {readZip}=require('../toolkit/material-zip.js'),{classify}=require('../toolkit/material-schema.js');
async function scan(root){
 const assets=fs.realpathSync(path.join(root,'assets')),archives=[],entries=[],errors=[];
 function walk(dir){for(const item of fs.readdirSync(dir,{withFileTypes:true})){if(item.isSymbolicLink())continue;const file=path.join(dir,item.name);if(item.isDirectory())walk(file);else if(item.isFile()&&/\.zip$/i.test(item.name))archives.push(file);}}
 walk(assets);
 for(const file of archives){try{
  if(entries.length>=32)throw Error('En fazla 32 malzeme paketi gösterilir.');
  if(fs.statSync(file).size>48000000)throw Error('ZIP en fazla 48 MB olabilir.');
  const bytes=fs.readFileSync(file),id='zip_'+crypto.createHash('sha256').update(bytes).digest('hex').slice(0,24);
  const files=await readZip(bytes),maps=classify(Object.keys(files));
  if(!maps.color)throw Error('Color / Albedo PNG bulunamadı. PNG paketini kullan (en fazla 4K).');
  const cache=path.join(assets,'toolkit-materials');
  if(fs.existsSync(cache)&&fs.lstatSync(cache).isSymbolicLink())throw Error('Sembolik paket klasörü reddedildi.');
  const destination=path.join(cache,id);
  if(fs.existsSync(destination)&&fs.lstatSync(destination).isSymbolicLink())throw Error('Sembolik paket klasörü reddedildi.');
  fs.mkdirSync(destination,{recursive:true});
  if(!fs.realpathSync(destination).startsWith(assets+path.sep))throw Error('Paket hedefi assets dışında.');
  const references={};
  for(const [key,name] of Object.entries(maps)){
   const target=path.join(destination,key+'.png');
   if(fs.existsSync(target)&&fs.lstatSync(target).isSymbolicLink())throw Error('Sembolik dosya reddedildi.');
   if(!fs.existsSync(target))fs.writeFileSync(target,files[name],{flag:'wx'});
   references[key]={path:'res://assets/toolkit-materials/'+id+'/'+key+'.png'};
  }
  entries.push({id,name:path.basename(file,'.zip'),source:path.relative(assets,file),maps:references});
 }catch(error){errors.push({source:path.relative(assets,file),error:error.message});}}
 return {entries,errors};
}
module.exports={scan};
