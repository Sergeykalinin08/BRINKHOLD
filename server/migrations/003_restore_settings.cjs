'use strict';
// Восстанавливает блок settings, если он был потерян записью состояния
// (дефект полной замены data, исправлен в store.cjs). Аддитивно, данные не теряются.
module.exports = {
  id: '003_restore_settings',
  schemaVersion: 3,
  up(state) {
    state.data = {
      ...(state.data || {}),
      settings: {difficulty: 1, autosave: true, ...(state.data && state.data.settings || {})},
    };
    return state;
  },
};
