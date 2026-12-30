import { setTimeout as delay } from 'node:timers/promises';

// Discharge worksheet, rows 5–10 and 15–20. Each row is [V, A, W, Wh].
const discharge = {
  20: [
    [82.1, 0.53, 43.5, 0],
    [81, 0.08, 6.48, 167],
    [79, 0.08, 6.32, 337],
    [77.2, 0.08, 6.17, 494],
    [75.4, 0.08, 6.03, 663],
    [71.8, 0.68, 48.8, 872],
  ],
  40: [
    [84.1, 0.07, 5.88, 0],
    [80.5, 0.62, 49.9, 221],
    [78.8, 0.08, 6.30, 423],
    [77.7, 0.08, 6.21, 572],
    [75.9, 0.08, 6.07, 760],
    [72.5, 0.68, 49.3, 954],
  ],
};

const project = 'demo-flexe-telemetry';
const namespace = `${project}-default-rtdb`;
const endpoint = new URL(`http://127.0.0.1:9000/.json?ns=${namespace}`);
const [speed = '20', deviceId = 'flexe-01', intervalArgument = '5'] =
  process.argv.slice(2);
const interval = Number(intervalArgument);

if (!Object.hasOwn(discharge, speed) ||
    !/^flexe-0[1-4]$/.test(deviceId) ||
    !Number.isInteger(interval) ||
    interval < 1 || interval > 60 ||
    process.argv.length > 5) {
  console.error('Penggunaan: node tool/simulate_telemetry.mjs <20|40> <flexe-01..04> <interval detik 1..60>');
  process.exitCode = 1;
} else {
  try {
    for (const [index, [v, a, p_out, wh]] of discharge[speed].entries()) {
      if (index > 0) await delay(interval * 1000);
      const ts = Math.floor(Date.now() / 1000);
      const sample = {
        device_id: deviceId,
        ts,
        received_at: { '.sv': 'timestamp' },
        battery: { v, a, p_out, wh },
        // The worksheet has no MPPT measurement. Zero is synthetic for replay.
        mppt: { v: 0, a: 0, p_in: 0, wh: 0 },
      };
      const response = await fetch(endpoint, {
        method: 'PATCH',
        // Firebase Emulator's Admin credential. The endpoint is local-only.
        headers: {
          Authorization: 'Bearer owner',
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          [`devices/${deviceId}/latest`]: sample,
          [`devices/${deviceId}/readings/${ts}`]: sample,
        }),
        signal: AbortSignal.timeout(5000),
      });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      await response.text();
      console.log(`${deviceId} • uji ${speed} km/jam • titik ${index * 5} km • ${wh} Wh`);
    }
  } catch (error) {
    console.error(`Gagal mengirim telemetri ke emulator lokal port 9000: ${error.message}`);
    process.exitCode = 1;
  }
}
