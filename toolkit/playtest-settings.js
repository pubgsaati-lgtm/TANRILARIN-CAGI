(async function(){
 const panel=document.createElement('details');
 panel.style.cssText='padding:12px;margin:12px 0;border:1px solid #9e8151;background:#202b30;color:#f2dfb2';
 panel.innerHTML='<summary>Dergâh deneme ayarları · normal kayıt etkilenmez</summary><p>Oyunda dene ile açılır. Saat/altın/hava/hedefler kaydedince açık denemeye uygulanır. Ziyaretçi sayısı için denemeyi yeniden aç.</p><label>Saat <input name="hour" type="number" min="0" max="23"></label> <label>Altın <input name="gold" type="number" min="0" max="100000"></label> <label>Dost ziyaretçi <input name="visitors" type="number" min="0" max="10"></label> <label>Hava <select name="weather"><option value="auto">Doğal</option><option value="clear">Açık</option><option value="rain">Yağmurlu</option></select></label> <label><input name="show_targets" type="checkbox"> NPC hedef çizgileri</label> <button disabled>Deneme ayarlarını kaydet</button><p role="status"></p>';
 const heading=document.querySelector('h1');if(heading)heading.after(panel);else document.body.prepend(panel);
 const status=panel.querySelector('[role=status]'),button=panel.querySelector('button');let sha,token,command="none",commandId=0;
 const field=name=>panel.querySelector('[name="'+name+'"]');
 button.onclick=async()=>{
  button.disabled=true;
  try{
   const document={schema_version:1,hour:Number(field('hour').value),gold:Number(field('gold').value),visitors:Number(field('visitors').value),weather:field('weather').value,show_targets:field('show_targets').checked,command,command_id:commandId};
   const response=await fetch('/studio-save',{method:'POST',headers:{'Content-Type':'application/json','X-Studio-Token':token},body:JSON.stringify({kind:'playtest',baseline:sha,document})});
   const result=await response.json();if(!response.ok||!result.ok)throw Error(result.error||'Kaydedilemedi');sha=result.sha;status.textContent='Kaydedildi. Ziyaretçi sayısı yeni denemede, diğer ayarlar açık denemede uygulanır.';return true;
  }catch(error){status.textContent=error.message;return false;}finally{button.disabled=false;}
 };
 const shortcuts=document.createElement('div');panel.insertBefore(shortcuts,status);
 for(const [label,action] of [
 ['10 misafirle aç',async()=>{field('visitors').value=10;if(!await button.onclick())return;const room=document.getElementById('room')?.value||'karakuyu.toolkit_ready_dergah_1';const response=await fetch('/studio-play',{method:'POST',headers:{'Content-Type':'application/json','X-Studio-Token':token},body:JSON.stringify({room})});const result=await response.json();status.textContent=result.ok?'Deneme açıldı.':result.error;}],
 ['Yağmur',async()=>{field('weather').value='rain';await button.onclick();}],
 ['Gece',async()=>{field('hour').value=22;await button.onclick();}],
 ['Gündüz',async()=>{field('hour').value=10;await button.onclick();}],
 ['Çay servisini dene',async()=>{command='tea';commandId=Math.max(Date.now(),commandId+1);if(!await button.onclick())return;status.textContent='Açık denemede servis başlatılacak; sonuç oyun içinde gösterilir.';}]
 ]){const shortcut=document.createElement('button');shortcut.textContent=label;shortcut.onclick=async()=>{if(!token){status.textContent='Önce Toolkit bağlantısı kurulmalı.';return;}shortcut.disabled=true;try{await action();}catch(error){status.textContent=error.message;}finally{shortcut.disabled=false;}};shortcuts.append(shortcut);}
 try{
  const response=await fetch('/studio-state?kind=playtest',{cache:'no-store'}),result=await response.json();if(!response.ok||!result.ok)throw Error('Toolkit sunucusunu yeniden başlat.');
  sha=result.sha;token=result.token;command=result.document.command||"none";commandId=result.document.command_id||0;for(const key of ['hour','gold','visitors','weather'])field(key).value=result.document[key];field('show_targets').checked=result.document.show_targets;button.disabled=false;
 }catch(error){status.textContent=error.message;}
})();
