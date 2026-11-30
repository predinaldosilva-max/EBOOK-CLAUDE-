(function (root) {
  'use strict';
  const engine = root.TripAssistant;
  const capture = root.TripCapture;
  const copy = {
    title: ['Analisar oferta', 'Analizar oferta', 'Analyze offer'],
    hint: ['Com o veículo parado, escolha uma captura ou digite os dados da oferta.', 'Con el vehículo detenido, elige una captura o ingresa los datos de la oferta.', 'While parked, choose a screenshot or enter the offer details.'],
    capture: ['Escolher captura', 'Elegir captura', 'Choose screenshot'],
    shortcut: ['Colar texto reconhecido', 'Pegar texto reconocido', 'Paste recognized text'],
    parse: ['Identificar oferta', 'Identificar oferta', 'Identify offer'],
    verify: ['Conferi os dados com a oferta original', 'Verifiqué los datos con la oferta original', 'I checked the fields against the original offer'],
    details: ['Trechos e detalhes da oferta', 'Tramos y detalles de la oferta', 'Offer legs and details'],
    minimums: ['Meus mínimos', 'Mis mínimos', 'My minimums'],
    clear: ['Limpar oferta', 'Limpiar oferta', 'Clear offer'],
    save: ['Salvar perfil', 'Guardar perfil', 'Save profile'],
    select: ['Selecionar plataforma', 'Seleccionar plataforma', 'Select platform'],
    privacy: ['A imagem é processada neste aparelho. A oferta não entra no histórico.', 'La imagen se procesa en este dispositivo. La oferta no se agrega al historial.', 'The image is processed on this device. The offer is not added to your history.'],
    total: ['Valor total (USD)', 'Valor total (USD)', 'Total pay (USD)'],
    miles: ['Distância total (mi)', 'Distancia total (mi)', 'Total distance (mi)'],
    minutes: ['Duração total (min)', 'Duración total (min)', 'Total duration (min)'],
    pickupMiles: ['Até a coleta (mi)', 'Hasta la recogida (mi)', 'To pickup (mi)'],
    pickupMinutes: ['Até a coleta (min)', 'Hasta la recogida (min)', 'To pickup (min)'],
    tripMiles: ['Da coleta ao destino (mi)', 'De la recogida al destino (mi)', 'Pickup to drop-off (mi)'],
    tripMinutes: ['Da coleta ao destino (min)', 'De la recogida al destino (min)', 'Pickup to drop-off (min)'],
    items: ['Produtos', 'Productos', 'Items'],
    units: ['Unidades', 'Unidades', 'Units'],
    profile: ['Perfil', 'Perfil', 'Profile'],
    shoppingMinutes: ['Tempo de compras (min)', 'Tiempo de compra (min)', 'Shopping time (min)'],
    stores: ['Lojas', 'Tiendas', 'Stores'],
    deliveries: ['Pedidos/entregas', 'Pedidos/entregas', 'Orders/deliveries'],
    minHourly: ['Mínimo líquido/hora', 'Mínimo neto/hora', 'Minimum net per hour'],
    minMile: ['Mínimo líquido/milha', 'Mínimo neto/milla', 'Minimum net per mile'],
    maxMiles: ['Distância máxima (mi)', 'Distancia máxima (mi)', 'Maximum distance (mi)'],
    maxMinutes: ['Duração máxima (min)', 'Duración máxima (min)', 'Maximum duration (min)'],
    costPerMile: ['Custo por milha (USD)', 'Costo por milla (USD)', 'Cost per mile (USD)'],
    includePickup: ['Incluir deslocamento até a coleta', 'Incluir el trayecto hasta la recogida', 'Include travel to pickup'],
    noPickup: ['Para excluir a coleta, informe o trecho da coleta ao destino ou preencha o total e o deslocamento até a coleta.', 'Para excluir la recogida, ingresa el tramo hasta el destino o completa el total y el trayecto hasta la recogida.', 'To exclude pickup, enter the pickup-to-drop-off leg or enter both the total and the travel to pickup.'],
    net: ['Após custos', 'Tras costos', 'After costs'],
    grossHourly: ['Bruto/h', 'Bruto/h', 'Gross/h'],
    grossMile: ['Bruto/mi', 'Bruto/mi', 'Gross/mi'],
    hourly: ['Líquido/h', 'Neto/h', 'Net/h'],
    mile: ['Líquido/mi', 'Neto/mi', 'Net/mi'],
    missing: ['Complete os dados da oferta. Confira também se os totais batem com os trechos.', 'Completa los datos de la oferta y comprueba que los totales coincidan con los tramos.', 'Complete the offer details. Check that totals agree with the legs.'],
    review: ['Compare os campos com a oferta antes de confirmar.', 'Compara los campos con la oferta antes de confirmar.', 'Compare the fields with the offer before confirming.'],
    take: ['Atende aos limites do perfil.', 'Cumple los límites del perfil.', 'Meets your profile limits.'],
    maybe: ['Está até 10% abaixo de pelo menos um dos mínimos.', 'Está hasta un 10% por debajo de al menos uno de tus mínimos.', 'Within 10% below at least one of your minimums.'],
    skip: ['Ficou fora dos limites do perfil.', 'Quedó fuera de los límites del perfil.', 'Falls outside your profile limits.'],
    reading: ['Lendo a captura…', 'Leyendo la captura…', 'Reading screenshot…'],
    unreadable: ['Confira os campos disponíveis e complete os que faltam.', 'Verifica los campos disponibles y completa los que faltan.', 'Check the available fields and fill in anything missing.'],
    failed: ['Não foi possível ler a captura. Tente uma imagem mais nítida ou digite os dados.', 'No se pudo leer la captura. Usa una imagen más nítida o ingresa los datos.', 'Could not read the screenshot. Try a clearer image or enter the details.'],
    imageInvalid: ['Escolha um PNG, JPG ou WebP de até 10 MB.', 'Elige un PNG, JPG o WebP de hasta 10 MB.', 'Choose a PNG, JPG or WebP up to 10 MB.'],
    shareExpired: ['A captura compartilhada expirou. Compartilhe novamente.', 'La captura compartida venció. Compártela de nuevo.', 'The shared screenshot expired. Share it again.'],
    saved: ['Perfil salvo neste aparelho.', 'Perfil guardado en este dispositivo.', 'Profile saved on this device.'],
    failedSave: ['O aparelho não pôde salvar o perfil.', 'El dispositivo no pudo guardar el perfil.', 'The device could not save the profile.'],
    android: ['Android: compartilhe uma captura com o USA WORK KIT instalado pelo Chrome, ou escolha a imagem aqui.', 'Android: comparte una captura con USA WORK KIT instalado desde Chrome o elige la imagen aquí.', 'Android: share a screenshot with USA WORK KIT installed through Chrome, or choose the image here.'],
    ios: ['iPhone: tire a captura e selecione-a aqui, ou cole o texto extraído pelo app Atalhos.', 'iPhone: toma una captura y selecciónala aquí, o pega el texto extraído con Atajos.', 'iPhone: take a screenshot and select it here, or paste text extracted with Shortcuts.'],
  };
  const title = language => copy.title[{pt: 0, es: 1, en: 2}[language] ?? 0];
  let release;

  function leave() {
    release?.();
    release = null;
  }

  function mount(target, { owner, language, legacyCost }) {
    leave();
    let active = true, request = 0, sourceText = '';
    release = () => { active = false; capture.cancel(); };
    const languageIndex = {pt: 0, es: 1, en: 2}[language] ?? 0;
    const t = key => copy[key][languageIndex];
    const escape = root.Reports.escape;
    const locale = ['pt-BR', 'es-US', 'en-US'][languageIndex];
    const currency = new Intl.NumberFormat(locale, { style: 'currency', currency: 'USD' });
    const numeric = new Intl.NumberFormat(locale, { maximumFractionDigits: 2 });
    const money = value => value == null ? '—' : currency.format(value);
    const key = 'usa-work-kit-trip-profiles-v1:' + encodeURIComponent(owner);
    let saved;
    try { saved = JSON.parse(localStorage.getItem(key) || 'null'); } catch {}
    let family = engine.profiles(saved, legacyCost);
    const numberField = (id, field, max) => `<label>${escape(t(field))}<input id="${id}" name="${field}" type="number" min="${/^(min|max)/.test(field) ? 0.01 : 0}" max="${max}" step="any" inputmode="decimal"></label>`;
    const offerField = field => numberField('trip-' + field, field, engine.fieldLimits[field]);
    const ios = /iPhone|iPad|iPod/.test(navigator.userAgent) || navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1;
    target.innerHTML = `<section class="trip-workspace">
      <h1>${t('title')}</h1><p>${t('hint')}</p>
      <section class="card">
        <input type="file" id="trip-image" accept="image/png,image/jpeg,image/webp" hidden>
        <div class="actions"><button class="btn primary" type="button" id="trip-pick">${t('capture')}</button><button class="btn" type="button" id="trip-clear">${t('clear')}</button></div>
        <p class="trip-note">${t(ios ? 'ios' : 'android')}</p>
        <p class="trip-note">${t('privacy')}</p>
        <p id="trip-progress" role="status"></p>
        <details><summary>${t('shortcut')}</summary><label>${t('shortcut')}<textarea id="trip-text" maxlength="12000" rows="3" autocomplete="off" spellcheck="false"></textarea></label><button class="btn" type="button" id="trip-parse">${t('parse')}</button></details>
      </section>
      <section class="trip-receipt" id="trip-result" aria-live="polite"></section>
      <form class="card" id="trip-form">
        <div class="trip-fields">
          <label class="trip-source">${t('select')}<select name="platform"><option value="">${t('select')}</option>${engine.platforms.map(p => `<option>${escape(p)}</option>`).join('')}</select></label>
          ${['total','miles','minutes'].map(offerField).join('')}
        </div>
        <details id="trip-legs"><summary>${t('details')}</summary><div class="trip-fields">${['pickupMiles','pickupMinutes','tripMiles','tripMinutes','items','units','stores','deliveries','shoppingMinutes'].map(offerField).join('')}</div></details>
        <label class="trip-checkbox"><input name="verified" type="checkbox"> ${t('verify')}</label>
      </form>
      <details class="card" id="trip-settings"><summary>${t('minimums')}</summary>
        <form id="trip-config"><label>${t('profile')}<select name="profile"><option value="casual">Casual</option><option value="standard">Standard</option><option value="premium">Premium</option></select></label>
        <div class="trip-fields">${Object.entries(engine.limits).map(([field, max]) => numberField('profile-' + field, field, max)).join('')}</div>
        <label class="trip-checkbox"><input name="includePickup" type="checkbox"> ${t('includePickup')}</label>
        <button class="btn primary" type="submit">${t('save')}</button><p id="trip-profile-status" role="status"></p></form>
      </details>
    </section>`;

    const get = id => target.querySelector('#trip-' + id);
    const form = get('form'), config = get('config'), fields = form.elements, cfg = config.elements;
    function fillProfile(name) {
      cfg.profile.value = name;
      for (const field of Object.keys(engine.limits)) cfg[field].value = family.settings[name][field];
      cfg.includePickup.checked = family.settings[name].includePickup;
    }
    function result() {
      const profile = family.settings[family.active];
      const data = Object.fromEntries(new FormData(form));
      const analysis = engine.analyze(data, profile, fields.verified.checked);
      const isShopping = data.platform === 'Instacart';
      for (const field of ['items','units','stores','shoppingMinutes']) fields[field].closest('label').hidden = !isShopping;
      fields.deliveries.closest('label').hidden = !['DoorDash','Uber Eats','Instacart'].includes(data.platform);
      const gross = analysis.net !== undefined
        ? t('grossHourly') + ' ' + money(analysis.total * 60 / analysis.minutes) + ' · ' + t('grossMile') + ' ' + money(analysis.total / analysis.miles)
        : '';
      const metrics = { total: money(analysis.total), net: money(analysis.net), hourly: money(analysis.hourly), mile: money(analysis.perMile), miles: analysis.miles == null ? '—' : numeric.format(analysis.miles) + ' mi', minutes: analysis.minutes == null ? '—' : numeric.format(analysis.minutes) + ' min' };
      get('result').innerHTML = `<div class="trip-receipt-head"><strong>${escape(analysis.platform || t('title'))}</strong><span class="trip-verdict" data-status="${analysis.status}">${analysis.status}</span></div>
        <dl class="trip-metrics">${Object.entries(metrics).map(([label, value]) => `<div><dt>${t(label)}</dt><dd>${escape(value)}</dd></div>`).join('')}</dl>
        ${gross ? `<p class="trip-note">${escape(gross)}</p>` : ''}
        <p class="trip-note">${t(analysis.reason)}${!profile.includePickup && analysis.reason === 'missing' ? ' ' + t('noPickup') : ''}</p>`;
    }
    function fillOffer(data) {
      fields.platform.value = data.platform;
      for (const field of Object.keys(engine.fieldLimits)) fields[field].value = data[field] == null ? '' : Number(data[field].toFixed(3));
      fields.verified.checked = false;
      result();
    }
    function clear() {
      request++;
      capture.cancel();
      sourceText = '';
      get('text').value = '';
      get('progress').textContent = '';
      form.reset();
      result();
    }
    function useText(text) {
      sourceText = text;
      fillOffer(engine.parse(text));
      get('progress').textContent = t('unreadable');
    }
    async function read(file) {
      clear();
      const id = request;
      get('progress').textContent = t('reading');
      try {
        const text = await capture.read(file, fraction => {
          if (active && id === request) get('progress').textContent = t('reading') + ' ' + Math.round(fraction * 100) + '%';
        });
        if (!active || id !== request) return;
        if (!text) throw Error('empty');
        useText(text);
      } catch (error) {
        if (active && id === request) get('progress').textContent = t(copy[error.message] ? error.message : 'failed');
      }
    }
    form.onsubmit = event => event.preventDefault();
    form.oninput = event => {
      if (event.target !== fields.verified) fields.verified.checked = false;
      result();
    };
    fields.platform.onchange = () => {
      if (sourceText) fillOffer(engine.parse(sourceText, fields.platform.value));
      else result();
    };
    get('clear').onclick = clear;
    get('pick').onclick = () => get('image').click();
    get('image').onchange = event => {
      const file = event.target.files[0];
      event.target.value = '';
      if (file) void read(file);
    };
    get('parse').onclick = () => {
      const text = get('text').value.trim();
      if (!text) return;
      clear();
      useText(text);
    };
    cfg.profile.onchange = () => fillProfile(cfg.profile.value);
    config.onsubmit = event => {
      event.preventDefault();
      const name = cfg.profile.value;
      const entered = Object.fromEntries(Object.keys(engine.limits).map(field => [field, cfg[field].value]));
      if (Object.values(entered).some(value => value === '')) {
        get('profile-status').textContent = t('failedSave');
        return;
      }
      const updated = engine.profiles({ active: name, settings: { ...family.settings, [name]: { ...entered, includePickup: cfg.includePickup.checked } } });
      try {
        localStorage.setItem(key, JSON.stringify(updated));
        family = updated;
        get('profile-status').textContent = t('saved');
        result();
      } catch { get('profile-status').textContent = t('failedSave'); }
    };

    fillProfile(family.active);
    result();
    void capture.shared().then(file => { if (active && file) void read(file); }).catch(error => {
      if (active) get('progress').textContent = t(copy[error.message] ? error.message : 'failed');
    });
  }

  root.TripUI = { mount, leave, title };
})(window);
