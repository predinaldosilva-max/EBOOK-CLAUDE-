import test from 'node:test';
import assert from 'node:assert/strict';
import assistant from '../usa-work-kit/js/trip-assistant.js';

const profile = assistant.profiles(undefined, 0.5).settings.standard;

const fixtures = [
  ['DoorDash', 'DoorDash\n$24.00 guaranteed\nTotal 8 mi\nTotal 35 min\n2 deliveries', { total: 24, miles: 8, minutes: 35, deliveries: 2 }],
  ['Instacart', 'Instacart\n$42.00\n8 mi\n35 min\n18 items (26 units)\n2 stores\n2 orders\nTip $7.00', { total: 42, miles: 8, minutes: 35, items: 18, units: 26, stores: 2, deliveries: 2 }],
  ['Uber', 'UberX Exclusive\n$29.21\n+$1.25 included\n12 min (4.9 mi)\n12 mins (5.1 mi)', { total: 29.21, pickupMiles: 4.9, tripMiles: 5.1, pickupMinutes: 12, tripMinutes: 12 }],
  ['Uber Eats', 'Uber Eats\n$17.00\nTotal 5.5 mi\nTotal 22 min\nDelivery (2)', { total: 17, miles: 5.5, minutes: 22, deliveries: 2 }],
  ['Lyft', 'Lyft\n$24.03 incluido un bono de $4\nTarifa estimada $65.53/h\n6 min · 2 mi\n16 min · 7.3 mi', { total: 24.03, pickupMiles: 2, tripMiles: 7.3, pickupMinutes: 6, tripMinutes: 16 }],
];

for (const [platform, text, expected] of fixtures) {
  test('offer parser and calculation: ' + platform, () => {
    const data = assistant.parse(text);
    assert.equal(data.platform, platform);
    for (const [field, value] of Object.entries(expected)) assert.equal(data[field], value, field);
    assert.equal(assistant.analyze(data, profile, false).status, 'MAYBE');
    assert.equal(assistant.analyze(data, profile, true).status, 'TAKE');
  });
}

test('protects incomplete, conflicting and unclear totals', () => {
  const offer = assistant.parse('Instacart\n$30.00\n$20.00\n7 mi\n20 items');
  assert.equal(offer.total, null);
  assert.equal(offer.minutes, null);
  assert.equal(assistant.analyze(offer, profile, true).status, 'MAYBE');
  assert.equal(assistant.parse('Uber Eats\nLyft\n$20.00').platform, '');
  const booked = { platform: 'Uber', total: 29.21, miles: 10, minutes: 24, pickupMiles: 4.9, tripMiles: 5.1, pickupMinutes: 12, tripMinutes: 12 };
  assert.equal(assistant.analyze({ ...booked, miles: 12 }, profile, true).reason, 'missing');
  assert.equal(assistant.analyze(booked, { ...profile, includePickup: false }, true).miles, 5.1);
  assert.equal(assistant.analyze({ platform: 'Uber', total: 30, miles: 10, minutes: 20 }, { ...profile, includePickup: false }, true).status, 'MAYBE');
  assert.equal(assistant.analyze(booked, { ...profile, maxMiles: 5 }, true).status, 'SKIP');
  const same = assistant.analyze({ platform: 'DoorDash', total: 12, miles: 5, minutes: 30 }, { ...profile, costPerMile: 0, minHourly: 25 }, true);
  assert.equal(same.status, 'MAYBE');
});

test('normalizes decimal commas, kilometers and invalid profile values', () => {
  const parsed = assistant.parse('Instacart\n$20,00\nTotal 10 km\nTotal 18 minutos\n12 produtos');
  assert.equal(parsed.total, 20);
  assert.ok(Math.abs(parsed.miles - 6.21371192) < 1e-8);
  const invalid = assistant.profiles({ active: 'unknown', settings: { standard: { minHourly: 0, maxMiles: 1e99, includePickup: false } } }, .5);
  assert.equal(invalid.active, 'standard');
  assert.equal(invalid.settings.standard.maxMiles, 15);
  assert.equal(invalid.settings.standard.costPerMile, .5);
  assert.equal(invalid.settings.standard.includePickup, false);
});
