'use strict';
module.exports = {
  id: '001_init',
  schemaVersion: 1,
  up(state) {
    state.data = {
      campaign: {day: 1, phase: 'day'},
      resources: {wood: 0, mushrooms: 0, berries: 0},
      ...(state.data || {}),
    };
    return state;
  },
};
