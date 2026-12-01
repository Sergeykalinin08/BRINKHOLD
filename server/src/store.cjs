'use strict';
// Хранилище состояния в JSON-файле с журналируемыми миграциями схемы.
// Перед каждой миграцией создаётся резервная копия файла данных.
const fs = require('node:fs');
const path = require('node:path');

const MIGRATIONS_DIR = path.resolve(__dirname, '..', 'migrations');

class Store {
  constructor(dataDir) {
    this.dataDir = dataDir;
    this.file = path.join(dataDir, 'store.json');
    this.state = null;
  }

  migrate() {
    fs.mkdirSync(this.dataDir, {recursive: true});
    if (fs.existsSync(this.file)) {
      this.state = JSON.parse(fs.readFileSync(this.file, 'utf8'));
    } else {
      this.state = {schemaVersion: 0, data: {}};
    }
    const applied = new Set(this.state.migrationsApplied || []);
    const files = fs.readdirSync(MIGRATIONS_DIR).filter(f => f.endsWith('.cjs')).sort();
    let changed = false;
    for (const file of files) {
      const migration = require(path.join(MIGRATIONS_DIR, file));
      if (applied.has(migration.id)) continue;
      const backup = `${this.file}.bak-${migration.id}`;
      fs.writeFileSync(backup, JSON.stringify(this.state, null, 2));
      this.state = migration.up(this.state);
      this.state.schemaVersion = migration.schemaVersion;
      applied.add(migration.id);
      changed = true;
      console.log(`[store] применена миграция ${migration.id} (резервная копия: ${path.basename(backup)})`);
    }
    this.state.migrationsApplied = [...applied];
    if (changed || !fs.existsSync(this.file)) this.save();
  }

  save() {
    const tmp = `${this.file}.tmp`;
    fs.writeFileSync(tmp, JSON.stringify(this.state, null, 2));
    fs.renameSync(tmp, this.file);
  }

  getState() {
    return this.state;
  }

  setState(next) {
    if (typeof next !== 'object' || next === null || Array.isArray(next)) {
      throw new Error('state must be an object');
    }
    this.state = {...this.state, data: {...this.state.data, ...(next.data ?? {})}};
    this.save();
  }
}

module.exports = {Store};
