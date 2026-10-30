const assert=require('node:assert/strict'),http=require('node:http');
const {handler}=require('../tools/asset-studio.cjs');
(async()=>{
 const server=http.createServer(handler);
 await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
 const base='http://127.0.0.1:'+server.address().port;
 try{
  const state=await (await fetch(base+'/studio-state?kind=interiors')).json();
  const post=(headers,body)=>fetch(base+'/studio-play',{method:'POST',headers,body:JSON.stringify(body)});
  assert.equal((await post({}, {room:'missing'})).status,403);
  assert.equal((await post({Origin:'https://example.com','X-Studio-Token':state.token},{room:'missing'})).status,403);
  const headers={Origin:base,'X-Studio-Token':state.token};
  assert.equal((await post(headers,{room:'../bad'})).status,400);
  assert.equal((await post(headers,{room:'missing'})).status,400);
  console.log('ToolkitPlayHttpTest PASS: token, origin and room validation');
 }finally{await new Promise(resolve=>server.close(resolve));}
})().catch(error=>{console.error(error);process.exitCode=1;});
