'use strict';
const http=require('node:http');
function identify(port){return new Promise(resolve=>{
 const request=http.get({hostname:'127.0.0.1',port,path:'/studio-health',timeout:1500},response=>{
  let body='';response.on('data',chunk=>{body+=chunk;if(body.length>4096)request.destroy();});
  response.on('end',()=>{try{resolve(JSON.parse(body));}catch{resolve(null);}});
 });request.on('timeout',()=>request.destroy());request.on('error',()=>resolve(null));
});}
function start(handler,identity,port=8765){return new Promise((resolve,reject)=>{
 const server=http.createServer(handler);
 server.once('error',async error=>{
  if(error.code!=='EADDRINUSE'){reject(error);return;}
  const existing=await identify(port);
  if(existing?.app==='tanrilarin-cagi-toolkit'&&existing.project===identity){resolve({server:null,reused:true,port});return;}
  reject(new Error(`${port} portu başka bir uygulama veya eski Toolkit tarafından kullanılıyor. Eski Toolkit penceresini kapatıp yeniden aç; başka uygulamayı otomatik kapatmadım.`));
 });
 server.listen(port,'127.0.0.1',()=>resolve({server,reused:false,port:server.address().port}));
});}
module.exports={start};
