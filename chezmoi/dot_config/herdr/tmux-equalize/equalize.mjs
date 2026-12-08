import net from 'node:net';
import { pathToFileURL } from 'node:url';

// Herdr's binary same-axis chains represent tmux's multi-child split cells.
// Treat a perpendicular subtree as one cell, preserving its internal layout.
function slots(node, direction) {
  return node.type === 'split' && node.direction === direction
    ? slots(node.first, direction) + slots(node.second, direction)
    : 1;
}

function locate(node, paneId, path = []) {
  if (node.type === 'pane') return node.pane_id === paneId ? path : null;
  return locate(node.first, paneId, [...path, false])
    ?? locate(node.second, paneId, [...path, true]);
}

function at(root, path) {
  return path.reduce((node, second) => second ? node.second : node.first, root);
}

function targets(node, path, direction, out) {
  if (node.type !== 'split' || node.direction !== direction) return;
  const first = slots(node.first, direction);
  const second = slots(node.second, direction);
  out.push({ path, ratio: first / (first + second), previous: node.ratio });
  targets(node.first, [...path, false], direction, out);
  targets(node.second, [...path, true], direction, out);
}

// Start with the focused pane's parent. Like tmux select-layout -E, climb only
// when that group is already balanced, and stop at the first changed group.
export function spread(root, paneId) {
  const panePath = locate(root, paneId);
  if (!panePath) throw new Error(`pane ${paneId} is absent from the layout`);
  for (let depth = panePath.length - 1; depth >= 0; depth--) {
    let group = panePath.slice(0, depth);
    const direction = at(root, group).direction;
    while (group.length && at(root, group.slice(0, -1)).direction === direction) {
      group = group.slice(0, -1);
    }
    const updates = [];
    targets(at(root, group), group, direction, updates);
    const changed = updates.filter(({ ratio, previous }) => Math.abs(ratio - previous) > 0.0001);
    if (changed.length) return changed.map(({ path, ratio }) => ({ path, ratio }));
    depth = group.length;
  }
  return [];
}

function call(socket, method, params) {
  return new Promise((resolve, reject) => {
    const connection = net.connect(socket);
    let data = '';
    const timer = setTimeout(() => connection.destroy(new Error(`${method} timed out`)), 5000);
    connection.on('connect', () => connection.write(JSON.stringify({ id: 'equalize', method, params }) + '\n'));
    connection.on('data', chunk => {
      data += chunk;
      const end = data.indexOf('\n');
      if (end < 0) return;
      clearTimeout(timer);
      connection.end();
      try {
        const response = JSON.parse(data.slice(0, end));
        if (response.error) reject(new Error(response.error.message ?? JSON.stringify(response.error)));
        else resolve(response.result);
      } catch (error) { reject(error); }
    });
    connection.on('error', error => { clearTimeout(timer); reject(error); });
  });
}

async function main() {
  const socket = process.env.HERDR_SOCKET_PATH;
  const paneId = process.env.HERDR_PANE_ID;
  if (!socket || !paneId) throw new Error('run from a focused Herdr pane');
  const scope = { pane_id: paneId };
  const exported = await call(socket, 'layout.export', scope);
  const root = exported?.layout?.root;
  if (!root) throw new Error('layout.export returned no root');
  const updates = spread(root, paneId);
  for (const { path, ratio } of updates) {
    await call(socket, 'layout.set_split_ratio', { ...scope, path, ratio });
  }
  console.log(`equalize: adjusted ${updates.length} split(s)`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch(error => { console.error(`equalize: ${error.message}`); process.exitCode = 1; });
}
