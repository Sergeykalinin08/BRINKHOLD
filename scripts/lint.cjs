'use strict';
// Линтер этапа сборки: синтаксическая проверка всех JS/CJS-файлов сервиса и тестов
// средствами `node --check`. Код выхода 1 — найдены файлы с ошибками.
const {execFileSync} = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const roots = ['server/src', 'server/migrations', 'tests', 'scripts'];
const files = [];
function walk(dir) {
  for (const entry of fs.readdirSync(dir, {withFileTypes: true})) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full);
    else if (/\.(cjs|js)$/.test(entry.name)) files.push(full);
  }
}
const root = path.resolve(__dirname, '..');
for (const r of roots) walk(path.join(root, r));

let failed = 0;
for (const file of files) {
  try {
    execFileSync(process.execPath, ['--check', file], {stdio: 'pipe'});
  } catch (e) {
    failed++;
    console.error(`lint: ошибка синтаксиса в ${path.relative(root, file)}\n${e.stderr}`);
  }
}
console.log(`lint: проверено файлов ${files.length}, ошибок ${failed}`);
process.exitCode = failed ? 1 : 0;
