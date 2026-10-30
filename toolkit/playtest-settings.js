(async function(){
 const panel=document.createElement('details');
 panel.style.cssText='padding:12px;margin:12px 0;border:1px solid #9e8151;background:#202b30;color:#f2dfb2';
 panel.innerHTML='<summary>Dergâh deneme ayarları · normal kayıt etkilenmez</summary><p>Oyunda dene ile açılır. Saat/altın/hava/hedefler kaydedince açık denemeye uygulanır. Ziyaretçi sayısı için denemeyi yeniden aç.</p><label>Saat <input name="hour" type="number" min="0" max="23"></label> <label>Altın <input name="gold" type="number" min="0" max="100000"></label> <label>Dost ziyaretçi <input name="visitors" type="number" min="0" max="10"></label> <label>Hava <select name="weather"><option value="auto">Doğal</option><option value="clear">Açık</option><option value="rain">Yağmurlu</option></select></label> <label><input name="show_targets" type="checkbox"> NPC hedef çizgileri</label> <button disabled>Deneme ayarlarını kaydet</button><p role="status"></p>';
 const heading=document.querySelector('h1');if(heading)heading.after(panel);else document.body.prepend(panel);
 const status=panel.querySelector('[role=status]'),button=panel.querySelector('button');let sha,token;
 const field=name=>panel.querySelector('[name="'+name+'"]');
 button.onclick=async()=>{
  button.disabled=true;
  try{
   const document={schema_version:1,hour:Number(field('hour').value),gold:Number(field('gold').value),visitors:Number(field('visitors').value),weather:field('weather').value,show_targets:field('show_targets').checked};
   const response=await fetch('/studio-save',{method:'POST',headers:{'Content-Type':'application/json','X-Studio-Token':token},body:JSON.stringify({kind:'playtest',baseline:sha,document})});
   const result=await response.json();if(!response.ok||!result.ok)throw Error(result.error||'Kaydedilemedi');sha=result.sha;status.textContent='Kaydedildi. Ziyaretçi sayısı yeni denemede, diğer ayarlar açık denemede uygulanır.';
  }catch(error){status.textContent=error.message;}finally{button.disabled=false;}
 };
 try{
  const response=await fetch('/studio-state?kind=playtest',{cache:'no-store'}),result=await response.json();if(!response.ok||!result.ok)throw Error('Toolkit sunucusunu yeniden başlat.');
  sha=result.sha;token=result.token;for(const key of ['hour','gold','visitors','weather'])field(key).value=result.document[key];field('show_targets').checked=result.document.show_targets;button.disabled=false;
 }catch(error){status.textContent=error.message;}
})();
