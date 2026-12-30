import assert from 'node:assert/strict';

const endpoint = new URL('http://127.0.0.1:9000');
const namespace = 'demo-flexe-telemetry-default-rtdb';
async function request(path, options) {
  return fetch(new URL(`${path}.json?ns=${namespace}`, endpoint), {
    signal: AbortSignal.timeout(5000),
    ...options,
  });
}

for (const [id, expectedWh] of [['flexe-01', 872], ['flexe-02', 954]]) {
  const path = `/devices/${id}`;
  const response = await request(`${path}/latest`);
  assert.equal(response.status, 200);
  const sample = await response.json();
  assert.equal(sample.device_id, id);
  assert.equal(sample.battery.wh, expectedWh);
  assert.ok(sample.received_at >= sample.ts * 1000);
  const history = await request(`${path}/readings/${sample.ts}`);
  assert.equal(history.status, 200);
  assert.deepEqual(await history.json(), sample);
}

assert.equal((await request('/devices')).status, 401);
assert.equal((await request('/units')).status, 401);
assert.equal((await request('/devices/flexe-01/latest', {
  method: 'PUT',
  headers: { 'Content-Type': 'application/json' },
  body: '{}',
})).status, 401);
console.log('Dua replay sesuai kontrak. Baca massal dan tulis biasa ditolak.');
