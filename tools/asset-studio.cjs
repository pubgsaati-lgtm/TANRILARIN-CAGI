const fs=require("node:fs");
const path=require("node:path");
const http=require("node:http");
const crypto=require("node:crypto");
const persist=require("./studio-persist.cjs");
const studioToken=crypto.randomBytes(32).toString("hex");
const root=path.resolve(__dirname,"..");
const projectIdentity=crypto.createHash("sha256").update(root.toLowerCase()).digest("hex");
const launchPlaytest=require("./studio-play.cjs").createLauncher(root);
let materialScan=null;
const animationStudio=require("./studio-animations.cjs").create(root);
function files(directory,prefix="assets") {
  const found=[];
  for(const item of fs.readdirSync(directory,{withFileTypes:true})) {
    if(item.isSymbolicLink()) continue;
    const relative=prefix+"/"+item.name, absolute=path.join(directory,item.name);
    if(item.isDirectory()) found.push(...files(absolute,relative));
    else if(item.isFile()&&/\.png$/i.test(item.name)) found.push({path:"res://"+relative,url:"/"+relative.split("/").map(encodeURIComponent).join("/"),name:relative});
  }
  return found;
}
function answer(response,status,payload){
 response.writeHead(status,{"Content-Type":"application/json; charset=utf-8","Cache-Control":"no-store","X-Content-Type-Options":"nosniff"});
 response.end(JSON.stringify(payload));
}
function handler(request,response) {
  try {
    const host=String(request.headers.host||"");
    if(!/^(127\.0\.0\.1|localhost):\d{1,5}$/.test(host)){answer(response,403,{ok:false,error:"Yerel sunucu gerekli."});return;}
    const origin=String(request.headers.origin||"");
    if(origin&&origin!=="http://"+host){answer(response,403,{ok:false,error:"Başka sitelerden kayıt yasak."});return;}
    const url=new URL(request.url,"http://"+host);
    const route=decodeURIComponent(url.pathname);
    if(route==="/studio-health"&&request.method==="GET"){answer(response,200,{app:"tanrilarin-cagi-toolkit",project:projectIdentity});return;}
    if(route==="/studio-animations"&&request.method==="GET"){answer(response,200,{ok:true,...animationStudio.list()});return;}
    if(route==="/studio-animation-job"&&request.method==="GET"){answer(response,200,{ok:true,...animationStudio.job(url.searchParams.get("id"))});return;}
    if(["/studio-animation-upload","/studio-animation-render","/studio-character-add"].includes(route)&&request.method==="POST"){
      if(origin!=="http://"+host||request.headers["x-studio-token"]!==studioToken){answer(response,403,{ok:false,error:"Yetkisiz animasyon isteği."});return;}
      const chunks=[];let size=0,rejected=false;
      request.on("data",chunk=>{if(rejected)return;size+=chunk.length;if(size>141000000){rejected=true;answer(response,413,{ok:false,error:"100 MB dosya sınırı."});return;}chunks.push(chunk);});
      request.on("end",()=>{if(rejected)return;try{
        const data=JSON.parse(Buffer.concat(chunks).toString("utf8"));
        const result=route.endsWith("upload")?animationStudio.upload(data):route.endsWith("render")?animationStudio.compile(data):animationStudio.addActor(data);
        answer(response,202,{ok:true,...result});
      }catch(e){answer(response,400,{ok:false,error:e.message});}});return;
    }
    if(route==="/studio-materials"&&request.method==="POST"){
      if(origin!=="http://"+host||request.headers["x-studio-token"]!==studioToken){answer(response,403,{ok:false,error:"Yetkisiz tarama."});return;}
      materialScan??=require('./studio-materials.cjs').scan(root).finally(()=>{materialScan=null;});
      materialScan.then(result=>answer(response,200,{ok:true,...result})).catch(error=>answer(response,400,{ok:false,error:error.message}));return;
    }
    if(route==="/studio-state"&&request.method==="GET"){
      const state=persist.get(root,url.searchParams.get("kind"));
      answer(response,200,{ok:true,...state,token:studioToken});return;
    }
    if(route==="/studio-play"&&request.method==="POST"){
      if(origin!=="http://"+host||request.headers["x-studio-token"]!==studioToken){answer(response,403,{ok:false,error:"Yetkisiz deneme isteği."});return;}
      const chunks=[];let size=0,rejected=false;
      request.on("data",chunk=>{if(rejected)return;size+=chunk.length;if(size>2048){rejected=true;answer(response,413,{ok:false,error:"İstek çok büyük."});return;}chunks.push(chunk);});
      request.on("end",async()=>{
        if(rejected)return;
        try{const data=JSON.parse(Buffer.concat(chunks).toString("utf8"));answer(response,200,{ok:true,...await launchPlaytest(data.room)});}
        catch(error){answer(response,400,{ok:false,error:error.message});}
      });return;
    }
    if(route==="/studio-save"&&request.method==="POST"){
      if(origin!=="http://"+host||request.headers["x-studio-token"]!==studioToken){answer(response,403,{ok:false,error:"Yetkisiz kayıt."});return;}
      let chunks=[],size=0,rejected=false;
      request.on("data",chunk=>{
        if(rejected)return;
        size+=chunk.length;
        if(size>3000000){rejected=true;answer(response,413,{ok:false,error:"3MB sınırı aşıldı."});return;}
        chunks.push(chunk);
      });
      request.on("end",()=>{
        if(rejected)return;
        try{
          const data=JSON.parse(Buffer.concat(chunks).toString("utf8"));
          answer(response,200,{ok:true,...persist.save(root,data.kind,data.document,data.baseline,data.room)});
        }catch(error){answer(response,error.status||400,{ok:false,error:error.message});}
      });
      return;
    }
    if(request.method!=="GET") {response.writeHead(405);response.end();return;}
    response.setHeader("Cache-Control","no-store");
    if(route==="/asset-index") {response.setHeader("Content-Type","application/json");response.end(JSON.stringify(files(path.join(root,"assets"))));return;}
    const relative=route==="/"?"toolkit/index.html":route.slice(1);
    if(!/^(toolkit|assets|content\/living)\//.test(relative)||(relative.split("/").includes("..")||relative.includes("studio-backups"))) throw Error("Yol reddedildi");
    const target=fs.realpathSync(path.resolve(root,relative));
    if(!target.startsWith(root+path.sep)||!/\.(png|html|js|json|css|ttf)$/i.test(target)) throw Error("Yol reddedildi");
    response.setHeader("Content-Type",({".png":"image/png",".html":"text/html; charset=utf-8",".js":"text/javascript; charset=utf-8",".json":"application/json",".css":"text/css",".ttf":"font/ttf"})[path.extname(target).toLowerCase()]);
    response.end(fs.readFileSync(target));
  } catch(error) {
    if(String(request.url).startsWith("/studio-"))answer(response,error.status||400,{ok:false,error:error.message});
    else{response.writeHead(404);response.end("Bulunamadi");}
  }
}
if(require.main===module) {
  require("./studio-server.cjs").start(handler,projectIdentity).then(({reused})=>{
    console.log(reused?"Toolkit zaten açık. Mevcut sunucu kullanılabilir; ikinci sunucu başlatılmadı.":"Asset Studio: http://127.0.0.1:8765 - PNG tarama ve yedekli KAYDET; Ctrl+C ile kapat.");
    console.log("Animasyon önizleme: http://127.0.0.1:8765/toolkit/action-studio.html");
  }).catch(error=>{console.error(error.message);process.exitCode=1;});
}
module.exports={files,handler};
