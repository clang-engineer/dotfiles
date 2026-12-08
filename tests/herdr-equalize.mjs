import test from 'node:test';
import assert from 'node:assert/strict';
import { spread } from '../chezmoi/dot_config/herdr/tmux-equalize/equalize.mjs';

const pane = pane_id => ({ type: 'pane', pane_id });
const split = (direction, ratio, first, second) => ({ type: 'split', direction, ratio, first, second });

test('equalizes three adjacent columns without recreating panes', () => {
  const layout = split('right', 0.5, pane('a'), split('right', 0.5, pane('b'), pane('c')));
  assert.deepEqual(spread(layout, 'b'), [{ path: [], ratio: 1 / 3 }]);
});

test('stops at the nearest unequal group and leaves perpendicular splits alone', () => {
  const layout = split('right', 0.8, split('down', 0.7, pane('a'), pane('b')), pane('c'));
  assert.deepEqual(spread(layout, 'a'), [{ path: [false], ratio: 0.5 }]);
  assert.deepEqual(spread(layout, 'c'), [{ path: [], ratio: 0.5 }]);
});

test('climbs when the nearest group is balanced', () => {
  const layout = split('right', 0.8, split('down', 0.5, pane('a'), pane('b')), pane('c'));
  assert.deepEqual(spread(layout, 'a'), [{ path: [], ratio: 0.5 }]);
});

test('preserves a balanced layout and rejects an unknown pane', () => {
  const layout = split('down', 0.5, pane('a'), pane('b'));
  assert.deepEqual(spread(layout, 'a'), []);
  assert.throws(() => spread(layout, 'missing'), /absent/);
});
