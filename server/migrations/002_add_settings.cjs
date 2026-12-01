'use strict';
module.exports = {
  id: '002_add_settings',
  schemaVersion: 2,
  up(state) {
    // Добавляет блок настроек, не затрагивая существующие данные кампании.
    state.data = {
      ...(state.data || {}),
      settings: {difficulty: 1, autosave: true, ...(state.data && state.data.settings || {})},
    };
    return state;
  },
};
