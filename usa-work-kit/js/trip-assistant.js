/* Offer analysis. OCR output is untrusted and never stored. */
(function (root) {
  'use strict';
  const Earnings = root.Earnings ?? (typeof require === 'function' ? require('./earnings.js') : null);
  const platforms = ['DoorDash', 'Instacart', 'Uber', 'Uber Eats', 'Lyft'];
  const defaults = {
    casual: { minHourly: 18, minMile: 1, maxMiles: 20, maxMinutes: 75 },
    standard: { minHourly: 23, minMile: 1.25, maxMiles: 15, maxMinutes: 60 },
    premium: { minHourly: 30, minMile: 1.75, maxMiles: 12, maxMinutes: 45 },
  };
  const limits = { minHourly: 1000, minMile: 100, maxMiles: 3000, maxMinutes: 1440, costPerMile: 100 };
  const fieldLimits = { total: 10000, miles: 3000, minutes: 1440, pickupMiles: 3000, pickupMinutes: 1440, tripMiles: 3000, tripMinutes: 1440, items: 999, units: 999, stores: 50, deliveries: 50, shoppingMinutes: 1440 };
  const num = '(\\d{1,4}(?:[.,]\\d{1,2})?)';
  const measure = {
    miles: new RegExp(num + '\\s*(mi(?:les?)?\\.?|mi(?:llas|lhas)|km)\\b', 'gi'),
    minutes: new RegExp(num + '\\s*(mins?\\.?|minutes?|minutos?)\\b', 'gi'),
  };
  const decimal = value => Number(value.replace(',', '.'));
  const normalized = value => value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[\u00a0\u202f]/g, ' ');
  const numbers = (line, kind) => [...line.matchAll(measure[kind])].map(m => decimal(m[1]) * (m[2].toLowerCase() === 'km' ? 0.621371192 : 1));
  const bounds = (value, max) => {
    if (typeof value !== 'number' && !(typeof value === 'string' && /^\d+(?:\.\d+)?$/.test(value.trim()))) return null;
    const n = Number(value);
    return Number.isFinite(n) && n >= 0 && n <= max ? n : null;
  };

  function profiles(input = {}, legacyCost = 0) {
    const names = Object.keys(defaults);
    const active = names.includes(input?.active) ? input.active : 'standard';
    const settings = Object.fromEntries(names.map(name => {
      const base = { ...defaults[name], costPerMile: bounds(legacyCost, 100) ?? 0 };
      const prior = input?.settings?.[name];
      for (const [key, max] of Object.entries(limits)) {
        const n = bounds(prior?.[key], max);
        if (n !== null && (key === 'costPerMile' || n > 0)) base[key] = n;
      }
      base.includePickup = prior?.includePickup !== false;
      return [name, base];
    }));
    return { active, settings };
  }

  function detect(text) {
    const hints = [
      ['DoorDash', /\b(?:door\s?dash|dasher)\b/i],
      ['Instacart', /\b(?:insta\s?cart|shopper batch)\b/i],
      ['Uber Eats', /\b(?:uber\s?eats|uber\s+delivery)\b/i],
      ['Lyft', /\b(?:lyft|ride with lyft)\b/i],
      ['Uber', /\b(?:uber\s*(?:x(?:l)?|comfort|black|green|pet|share|priority|exclusive)|uber(?!\s*(?:eats|delivery)\b))\b/i],
    ];
    const found = hints.filter(([name, rule]) => rule.test(text) &&
      !(name === 'Uber' && /\buber\s?(?:eats|delivery)\b/i.test(text) && !/\buber\s*(?:x(?:l)?|comfort|black|green|pet|share)\b/i.test(text)));
    return found.length === 1 ? found[0][0] : '';
  }

  function payment(lines) {
    const amounts = [];
    const includedExtra = /\b(?:includes?|included|inc[lt]uid[oa]|incluye)\b.*\b(?:bonus|(?:un\s*)?bono|tip|gorjeta|propina)\b/i;
    for (const line of lines) {
      if (/^\s*\+|\b(?:tip|bonus|bono|surge|base pay|incentive|gorjeta|propina)\b/i.test(line) &&
          !/\b(?:total|guaranteed|includes?|inc[lt]uid[oa]|incluye|estimado)\b/i.test(line)) continue;
      if (/(?:\/\s*(?:h|hr|hour|mi)|\bper (?:hour|mile)\b)/i.test(line)) continue;
      const hits = [...line.matchAll(/(?:US\s*)?\$\s*(\d{1,4}(?:[.,]\d{2})?)(?![\d.,])/gi)]
        .filter(m => !/\+\s*$/.test(line.slice(0, m.index)));
      const labeled = /\b(?:total|guaranteed|upfront|estimated pay|offer pay|valor da oferta)\b/i.test(line);
      if (/^\s*\+/.test(line)) continue;
      if (hits.length === 1 || hits.length === 2 && includedExtra.test(line.slice(hits[0].index))) {
        amounts.push({ value: decimal(hits[0][1]), labeled });
      } else if (hits.length > 1) return null;
    }
    const preferred = amounts.filter(a => a.labeled);
    const values = new Set((preferred.length ? preferred : amounts).map(a => a.value));
    return values.size === 1 ? [...values][0] : null;
  }

  function route(lines, allowSequential) {
    const values = { miles: null, minutes: null, pickupMiles: null, pickupMinutes: null, tripMiles: null, tripMinutes: null };
    const pickup = /\b(?:pick[ -]?up|to store|to passenger|coleta|ate (?:a loja|o passageiro)|recogida|hasta (?:la tienda|el pasajero))\b/i;
    const trip = /\b(?:trip|ride|drop[ -]?off|delivery leg|viagem|destino|trayecto|viaje)\b/i;
    const total = /\b(?:total|estimated duration|estimated distance|oferta completa)\b/i;
    const unlabeled = { miles: [], minutes: [] };
    const assigned = new Map();
    const pairs = [];
    function add(key, value) {
      if (!assigned.has(key)) assigned.set(key, new Set());
      assigned.get(key).add(value);
    }
    for (const line of lines) {
      if (/(?:\/\s*(?:h|hr|mi)\b|per (?:hour|mile)|\bshopping\s*time\b|\bexpires? in\b)/i.test(line)) continue;
      const prefix = total.test(line) ? '' : pickup.test(line) ? 'pickup' : trip.test(line) ? 'trip' : '';
      const measured = Object.fromEntries(Object.keys(measure).map(kind => [kind, numbers(line, kind)]));
      if (!prefix && !total.test(line) && Object.values(measured).every(v => v.length === 1)) pairs.push(measured);
      for (const kind of Object.keys(measure)) {
        const matches = measured[kind];
        const key = prefix ? prefix + kind[0].toUpperCase() + kind.slice(1) : kind;
        if (prefix || total.test(line)) matches.forEach(n => add(key, n));
        else unlabeled[kind].push(...matches);
      }
    }
    for (const [key, set] of assigned) if (set.size === 1) values[key] = [...set][0];
    for (const kind of Object.keys(unlabeled)) {
      const leg = kind[0].toUpperCase() + kind.slice(1);
      if (allowSequential && pairs.length === 2 && unlabeled[kind].length === 2 &&
          !assigned.has('pickup' + leg) && !assigned.has('trip' + leg)) {
        values['pickup' + leg] = pairs[0][kind][0];
        values['trip' + leg] = pairs[1][kind][0];
      }
      if (!assigned.has(kind) && !assigned.has('pickup' + leg) && !assigned.has('trip' + leg) && unlabeled[kind].length === 1 && !allowSequential) values[kind] = unlabeled[kind][0];
    }
    return values;
  }

  function count(lines, pattern) {
    const values = new Set(lines.flatMap(line => [...line.matchAll(pattern)].map(m => Number(m[1] ?? m[2]))));
    return values.size === 1 ? [...values][0] : null;
  }

  const readers = {
    Uber: lines => route(lines, true),
    Lyft: lines => route(lines, true),
    DoorDash: lines => ({
      ...route(lines, false),
      deliveries: count(lines, /(\d{1,2})\s*(?:deliveries|orders|entregas|pedidos)\b/gi),
    }),
    'Uber Eats': lines => ({
      ...route(lines, false),
      deliveries: count(lines, /(?:\bdelivery\s*\(\s*(\d{1,2})\s*\)|\b(\d{1,2})\s*(?:deliveries|orders|entregas|pedidos)\b)/gi),
    }),
    Instacart: lines => ({
      ...route(lines, false),
      items: count(lines, /(\d{1,3})\s*(?:items?|articulos|itens|produtos)\b/gi),
      units: count(lines, /(\d{1,3})\s*(?:units?|unidades)\b/gi),
      shoppingMinutes: count(lines, /(?:shopping time|tempo de compras|tiempo de compra)\s*[:–-]?\s*(\d{1,4})\s*min/gi),
      stores: count(lines, /(\d{1,2})\s*(?:stores?|tiendas?|lojas?)\b/gi),
      deliveries: count(lines, /(\d{1,2})\s*(?:orders|pedidos|deliveries)\b/gi),
    }),
  };

  function parse(text, selected = '') {
    const amountLine = /^\(?\s*\d{1,4}(?:[.,]\d{1,2})?\s*(?:mi(?:les?)?|km)\s*\)?$/i;
    const rawLines = normalized(String(text ?? '').slice(0, 12000)).split(/[\r\n]+/).map(s => s.trim()).filter(Boolean);
    const lines = [];
    for (const line of rawLines) {
      const prior = lines.at(-1);
      if (prior && amountLine.test(line) && numbers(prior, 'minutes').length === 1 &&
          !numbers(prior, 'miles').length && !/\btotal\b/i.test(prior)) {
        lines[lines.length - 1] += ' ' + line;
      } else lines.push(line);
    }
    const platform = platforms.includes(selected) ? selected : detect(lines.join('\n'));
    const extracted = platform ? readers[platform](lines) : {};
    const data = { platform, total: payment(lines), ...extracted };
    for (const [key, max] of Object.entries(fieldLimits)) data[key] = bounds(data[key], max);
    return data;
  }

  function analyze(input, settings, verified) {
    const value = key => bounds(input[key], fieldLimits[key]);
    const platform = platforms.includes(input.platform) ? input.platform : '';
    const total = value('total');
    function effective(kind) {
      const label = kind[0].toUpperCase() + kind.slice(1);
      const aggregate = value(kind), pickup = value('pickup' + label), trip = value('trip' + label);
      if (settings.includePickup) {
        if (pickup !== null && trip !== null) {
          const sum = pickup + trip;
          if (aggregate !== null && Math.abs(sum - aggregate) > (kind === 'miles' ? .15 : 1)) return null;
          return sum;
        }
        return aggregate;
      }
      if (trip !== null) return trip;
      return aggregate !== null && pickup !== null && aggregate >= pickup ? aggregate - pickup : null;
    }
    const miles = effective('miles'), minutes = effective('minutes');
    const missing = [];
    if (!platform) missing.push('platform');
    if (total === null) missing.push('total');
    if (!(miles > 0) || miles > fieldLimits.miles) missing.push('miles');
    if (!(minutes >= .1) || minutes > fieldLimits.minutes) missing.push('minutes');
    if (missing.length) return { status: 'MAYBE', platform, total, miles, minutes, missing, reason: 'missing' };
    const result = Earnings.calculate({ total, miles, minutes }, { otherPerMile: settings.costPerMile });
    const checks = {
      hourly: result.hourly >= settings.minHourly,
      mile: result.perMile >= settings.minMile,
      distance: miles <= settings.maxMiles,
      duration: minutes <= settings.maxMinutes,
    };
    if (!verified) return { ...result, total, platform, status: 'MAYBE', reason: 'review', checks };
    const hardFail = !checks.distance || !checks.duration;
    const close = result.hourly >= settings.minHourly * .9 && result.perMile >= settings.minMile * .9;
    const status = hardFail ? 'SKIP' : checks.hourly && checks.mile ? 'TAKE' : close ? 'MAYBE' : 'SKIP';
    return { ...result, total, platform, checks, status, reason: status.toLowerCase() };
  }

  const api = { platforms, fieldLimits, limits, profiles, parse, analyze };
  root.TripAssistant = api;
  if (typeof module !== 'undefined') module.exports = api;
})(typeof window !== 'undefined' ? window : globalThis);
