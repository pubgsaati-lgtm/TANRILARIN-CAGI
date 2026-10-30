const fs=require('node:fs'),path=require('node:path'),os=require('node:os'),{spawn}=require('node:child_process');
function godot(){
 if(process.env.GODOT_EXE&&fs.existsSync(process.env.GODOT_EXE))return process.env.GODOT_EXE;
 const desktop=path.join(os.homedir(),'Desktop');
 const name=fs.readdirSync(desktop).filter(name=>/^Godot.*\.exe$/i.test(name)&&!name.includes('console')).sort().reverse()[0];
 if(!name)throw Error('Godot bulunamadı. Godot EXE dosyasını masaüstüne koy veya GODOT_EXE ayarla.');
 return path.join(desktop,name);
}
function createLauncher(root,dependencies={}){
 let running=null;
 return function launch(room){
  if(typeof room!=='string'||! /^[a-zA-Z0-9_.:-]{1,160}$/.test(room))throw Error('Oda kimliği geçersiz.');
  const document=JSON.parse(fs.readFileSync(path.join(root,'content/living/interiors.json'),'utf8'));
  if(!Object.hasOwn(document.rooms,room))throw Error('Oda önce projeye kaydedilmeli.');
  if(running)throw Error('Deneme oyunu zaten açık. Pencereyi kapatıp tekrar dene.');
  const executable=dependencies.executable||godot();
  const parent=path.join(root,'.test-runs');fs.mkdirSync(parent,{recursive:true});
  const scratch=fs.mkdtempSync(path.join(parent,'toolkit-play-'));
  const user=path.join(scratch,'user'),local=path.join(scratch,'local');
  fs.mkdirSync(user);fs.mkdirSync(local);
  const log=fs.openSync(path.join(scratch,'game.log'),'a');
  let child;
  try{child=(dependencies.spawn||spawn)(executable,['--path',root,'--script','res://tools/ToolkitPlaytest.gd','--','--toolkit-room='+room],{cwd:root,shell:false,windowsHide:false,env:{...process.env,APPDATA:user,LOCALAPPDATA:local,XDG_DATA_HOME:user},stdio:['ignore',log,log]});}
  finally{fs.closeSync(log);}
  running=child;
  child.once('exit',()=>{if(running===child)running=null;});
  return new Promise((resolve,reject)=>{
   child.once('error',error=>{if(running===child)running=null;reject(error);});
   child.once('spawn',()=>resolve({pid:child.pid,room,message:'Deneme oyunu açılıyor. Normal kayıtların korunur.'}));
  });
 };
}
module.exports={createLauncher};
