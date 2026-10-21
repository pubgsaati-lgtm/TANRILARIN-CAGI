const fs=require("node:fs");
const path=require("node:path");
const http=require("node:http");
const root=path.resolve(__dirname,"..");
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
function handler(request,response) {
  try {
    if(request.method!=="GET") {response.writeHead(405);response.end();return;}
    const route=decodeURIComponent(new URL(request.url,"http://localhost").pathname);
    response.setHeader("Cache-Control","no-store");
    if(route==="/asset-index") {response.setHeader("Content-Type","application/json");response.end(JSON.stringify(files(path.join(root,"assets"))));return;}
    const relative=route==="/"?"toolkit/index.html":route.slice(1);
    if(!/^(toolkit|assets|content\/living)\//.test(relative)||relative.split("/").includes("..")) throw Error("Yol reddedildi");
    const target=fs.realpathSync(path.resolve(root,relative));
    if(!target.startsWith(root+path.sep)||!/\.(png|html|js|json|css|ttf)$/i.test(target)) throw Error("Yol reddedildi");
    response.setHeader("Content-Type",({".png":"image/png",".html":"text/html; charset=utf-8",".js":"text/javascript; charset=utf-8",".json":"application/json",".css":"text/css",".ttf":"font/ttf"})[path.extname(target).toLowerCase()]);
    response.end(fs.readFileSync(target));
  } catch {response.writeHead(404);response.end("Bulunamadi");}
}
if(require.main===module) {
  const server=http.createServer(handler);
  server.listen(8765,"127.0.0.1",()=>console.log("Asset Studio: http://127.0.0.1:8765 - salt okunur; Ctrl+C ile kapat."));
}
module.exports={files,handler};
