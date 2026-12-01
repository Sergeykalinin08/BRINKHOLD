'use strict';
// Единая команда запуска всех наборов тестов BRINKHOLD:
//   node tests/run_all.cjs
// Код выхода 0 — все наборы прошли; 1 — есть провалы.
const {spawnSync} = require('node:child_process');
const path = require('node:path');

const suites = [
  ['Unit-тесты', 'tests/world_system.test.cjs'],
  ['E2E-тесты', 'tests/e2e/campaign.e2e.cjs'],
  ['Производительность и безопасность', 'tests/perf/performance_security.test.cjs'],
];
let failed = 0;
for (const [name, file] of suites) {
  console.log(`\n=== ${name} (${file}) ===`);
  const result = spawnSync(process.execPath, [path.resolve(__dirname, '..', file)], {stdio: 'inherit'});
  if (result.status !== 0) failed++;
}
console.log(`\nИтог: наборов ${suites.length}, с провалами ${failed}`);
process.exitCode = failed > 0 ? 1 : 0;
