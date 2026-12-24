const assert = require('assert');
const m = require('./monitor.js');

assert.strictEqual(m.level(NaN), 'unknown');
assert.strictEqual(m.level(69.9), 'ok');
assert.strictEqual(m.level(70), 'warn');
assert.strictEqual(m.level(85), 'crit');

const now = 1000000;
const fresh = { lastOk: now - 5000 };
const old = { lastOk: now - 61000 };
const never = { lastOk: null };
const ok = (s, h, a, k) => m.overallStatus(s, h, a, k, 8, now);

assert.strictEqual(ok({ prom: fresh, am: fresh, kuma: fresh }, 4, 0, 0), 'ok');
assert.strictEqual(ok({ prom: fresh, am: fresh, kuma: fresh }, 0, 0, 0), 'attention'); // no hosts
assert.strictEqual(ok({ prom: old, am: fresh, kuma: fresh }, 4, 0, 0), 'stale');
assert.strictEqual(ok({ prom: fresh, am: never, kuma: fresh }, 4, 0, 0), 'stale');
assert.strictEqual(ok({ prom: fresh, am: fresh, kuma: never }, 4, 0, 0), 'attention'); // kuma unreachable
assert.strictEqual(ok({ prom: fresh, am: fresh, kuma: fresh }, 4, 1, 0), 'attention');
assert.strictEqual(ok({ prom: fresh, am: fresh, kuma: fresh }, 4, 0, 2), 'attention');

const kuma = [
  '# HELP monitor_status Monitor Status',
  'monitor_status{monitor_name="pi5",monitor_type="ping"} 1',
  'monitor_status{monitor_name="nas box",monitor_type="http"} 0',
  'monitor_response_time{monitor_name="nas box"} -1',
].join('\n');
assert.deepStrictEqual(m.parseKumaMonitors(kuma), [{ name: 'pi5', status: 1 }, { name: 'nas box', status: 0 }]);
assert.deepStrictEqual(m.parseKumaMonitors(''), []);
// kumaCount is the 5th argument: Kuma answering with no monitors must not be green
assert.strictEqual(m.overallStatus({ prom: fresh, am: fresh, kuma: fresh }, 6, 0, 0, 0, now), 'attention');

const p = m.sparklinePath([1, NaN, 3], 100, 20);
assert.ok(p.length > 0 && !/NaN/.test(p));
assert.strictEqual(m.sparklinePath([1], 100, 20), '');
assert.strictEqual(m.sparklinePath([5, 5, 5], 100, 20).includes('NaN'), false); // flat line

console.log('monitor.test.js: all passed');
