const assert=require('node:assert/strict'),http=require('node:http');
const {start}=require('../tools/studio-server.cjs');
(async()=>{
 const handler=(req,res)=>{res.setHeader('Content-Type','application/json');res.end(JSON.stringify({app:'tanrilarin-cagi-toolkit',project:'test'}));};
 const first=await start(handler,'test',0);
 try{
  const second=await start(handler,'test',first.port);
  assert.equal(second.reused,true);assert.equal(second.server,null);
  await assert.rejects(()=>start(handler,'different-project',first.port),/portu/);
 }finally{await new Promise(resolve=>first.server.close(resolve));}
 const foreign=http.createServer((req,res)=>res.end('another application'));
 await new Promise(resolve=>foreign.listen(0,'127.0.0.1',resolve));
 try{await assert.rejects(()=>start(handler,'test',foreign.address().port),/portu/);}finally{await new Promise(resolve=>foreign.close(resolve));}
 console.log('StudioServerTest PASS: duplicate reuse, foreign project and foreign service preserved');
})().catch(error=>{console.error(error);process.exitCode=1;});
