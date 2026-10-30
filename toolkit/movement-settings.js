(async function(){
 const panel=document.createElement('section');
 panel.style.cssText='padding:12px;margin:12px 0;border:1px solid #9e8151;background:#202b30;color:#f2dfb2';
 panel.innerHTML='<strong>Karakter yürüme hızı</strong> <label>Yavaş <input id="walk-speed-slider" aria-label="Karakter yürüme hızı" type="range" min="0.5" max="3" step="0.05" value="1" style="width:240px;vertical-align:middle"> Hızlı <output id="walk-speed-value">1,00×</output></label> <button id="walk-speed-save" disabled>Hızı kaydet</button> <button id="walk-speed-reset" disabled>1× Sıfırla</button><div id="walk-speed-status" role="status">Ayar yükleniyor…</div><small>Oyuncu ve köylüler · iç ve dış mekân. Kaydedince açık oyuna da uygulanır.</small>';
 const heading=document.querySelector('h1');if(heading)heading.parentNode.insertBefore(panel,heading.nextSibling);else document.body.prepend(panel);
 const slider=panel.querySelector('input'),output=panel.querySelector('output'),save=panel.querySelector('#walk-speed-save'),reset=panel.querySelector('#walk-speed-reset'),status=panel.querySelector('#walk-speed-status');
 let sha,token;
 function display(){output.textContent=Number(slider.value).toLocaleString('tr-TR',{minimumFractionDigits:2})+'×';}
 slider.addEventListener('input',()=>{display();status.textContent='Henüz kaydedilmedi.';});
 async function persist(){
  save.disabled=reset.disabled=true;
  try {
   const response=await fetch('/studio-save',{method:'POST',headers:{'Content-Type':'application/json','X-Studio-Token':token},body:JSON.stringify({kind:'movement',baseline:sha,document:{schema_version:1,walk_multiplier:Number(slider.value)}})});
   const result=await response.json();if(!response.ok||!result.ok)throw Error(result.error||'Kayıt başarısız.');
   sha=result.sha;status.textContent='Kaydedildi · açık oyun en geç yarım saniyede yeni hızı kullanır.';
  }catch(error){status.textContent=error.message;}
  finally{save.disabled=reset.disabled=false;}
 }
 save.onclick=persist;reset.onclick=()=>{slider.value=1;display();persist();};
 try{
  const response=await fetch('/studio-state?kind=movement',{cache:'no-store'}),result=await response.json();
  if(!response.ok||!result.ok)throw Error('Toolkit sunucusunu yeniden başlatıp sayfayı yenile.');
  sha=result.sha;token=result.token;slider.value=result.document.walk_multiplier;display();save.disabled=reset.disabled=false;status.textContent='Kayıtlı hız yüklendi.';
 }catch(error){status.textContent=error.message;slider.disabled=true;}
})();
