(function () {
  'use strict';
  const schema = globalThis.MysteryCatalog;
  const model = schema.createEditor();
  const el = id => document.getElementById(id);
  let revision = 0;
  let dirty = false;
  let wholeDirty = false;
  let selectedCategory = '';
  let selectedEntry = '0';
  const notice = text => { el('notice').textContent = text; };
  const option = (value, text) => {
    const node = document.createElement('option'); node.value = value; node.textContent = text; return node;
  };
  function exportState() { el('catalog-export').disabled = !model.current || dirty || wholeDirty; }
  function showRecord() {
    selectedCategory = el('category').value;
    selectedEntry = el('entry').value;
    const rows = model.rows(el('category').value);
    const row = rows[Number(el('entry').value)];
    el('record').value = row ? JSON.stringify(row, null, 2) : '';
    el('record').disabled = !row;
    el('catalog-apply').disabled = !row;
    el('catalog-revert').disabled = !row;
    dirty = false; exportState();
  }
  function showEntries() {
    el('entry').replaceChildren();
    model.rows(el('category').value).forEach((row, index) => {
      el('entry').append(option(String(index), String(row.name || row.title || row.id || index)));
    });
    showRecord();
  }
  function render() {
    const previous = el('category').value;
    el('category').replaceChildren();
    for (const [key, label] of Object.entries(schema.sections)) el('category').append(option(key, label));
    if (Object.hasOwn(schema.sections, previous)) el('category').value = previous;
    el('category').disabled = false; el('entry').disabled = false;
    el('whole').disabled = false; el('whole-apply').disabled = false; el('whole-revert').disabled = false;
    el('whole').value = model.export(); wholeDirty = false;
    el('summary').textContent = Object.entries(schema.sections).map(([key, title]) => `${title}: ${model.rows(key).length}`).join(' · ');
    showEntries();
  }
  function replace(text) {
    model.import(text); revision++; render();
    notice(`Katalog geçerli. Hedef: content/living/${schema.filename}.`);
  }
  function pending() {
    if (!dirty && !wholeDirty) return false;
    notice('Uygulanmamış değişiklik var. Önce kaydı veya tüm kataloğu uygula; kaydı geri alarak son geçerli sürüme dönebilirsin.');
    return true;
  }
  el('category').addEventListener('change', () => {
    if (pending()) { el('category').value = selectedCategory; return; }
    showEntries();
  });
  el('entry').addEventListener('change', () => {
    if (pending()) { el('entry').value = selectedEntry; return; }
    showRecord();
  });
  el('record').addEventListener('input', () => { dirty = true; revision++; exportState(); });
  el('whole').addEventListener('input', () => { wholeDirty = true; revision++; exportState(); });
  el('catalog-revert').addEventListener('click', showRecord);
  el('whole-revert').addEventListener('click', () => { el('whole').value = model.export(); wholeDirty = false; revision++; exportState(); });
  el('catalog-apply').addEventListener('click', () => {
    if (wholeDirty) { notice('Tam JSON değişikliklerini önce uygula; iki düzenlemeyi aynı anda birleştiremezsin.'); return; }
    try {
      model.update(el('category').value, Number(el('entry').value), el('record').value);
      revision++; el('whole').value = model.export(); dirty = false; exportState();
      notice('Kayıt ve bütün katalog bağlantıları doğrulandı. JSON dosyasını indirebilirsin.');
    } catch (error) { notice('Değişiklik uygulanmadı; son geçerli katalog korundu.\n' + error.message); }
  });
  el('whole-apply').addEventListener('click', () => {
    if (dirty) { notice('Önce seçili kaydın değişikliklerini uygula veya geri al.'); return; }
    try { replace(el('whole').value); } catch (error) { notice('Katalog uygulanmadı; son geçerli sürüm korundu.\n' + error.message); }
  });
  el('catalog-import').addEventListener('change', async event => {
    const file = event.target.files[0]; if (!file || pending()) return;
    const started = revision;
    try {
      if (file.size > schema.maxBytes) throw Error('Dosya boyutu sınırı aşıldı.');
      const text = await file.text();
      if (revision !== started) { notice('Okuma sırasında düzenleme yapıldı; dosya uygulanmadı.'); return; }
      replace(text);
    } catch (error) { notice('Dosya reddedildi; son geçerli katalog korundu.\n' + error.message); }
  });
  async function load() {
    if (pending()) return;
    const started = revision;
    try {
      const response = await fetch('../content/living/' + schema.filename);
      if (!response.ok) throw Error('Proje dosyası okunamadı.');
      const text = await response.text();
      if (revision !== started) return;
      replace(text);
    } catch (error) { notice('Proje kataloğu otomatik açılamadı. JSON dosyasını “Mevcut katalog aç” ile seç.\n' + error.message); }
  }
  el('catalog-load').addEventListener('click', load);
  el('catalog-export').addEventListener('click', () => {
    if (pending()) return;
    try {
      const text = model.export();
      const url = URL.createObjectURL(new Blob([text], {type:'application/json'}));
      const link = document.createElement('a'); link.href = url; link.download = schema.filename; link.click();
      setTimeout(() => URL.revokeObjectURL(url), 1000);
      notice(`Doğrulandı ve indirildi. content/living/${schema.filename} yerine koyup oyunu yeniden aç.`);
    } catch (error) { notice(error.message); }
  });
  load();
})();
