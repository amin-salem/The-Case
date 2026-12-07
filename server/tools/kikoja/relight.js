// Lighter nights (Amin, 7 Dec 2026): redraws what is SAID in the nights that nobody has opened yet, and nothing else.
//   node relight.js --table            the difficulty of the pool, per level
//   node relight.js --from 10          redraws nights 10+ of every level in puzzles.json (night 10 opened on 8 Dec 2026)
// The place, the room, the evening, the object, the cast, the roles, the faces, the thief and `pv` of a night stay as they were;
// the statements, the paths, the hour, the locks and the answer are new. Never run it for a night that has opened.
const fs = require('fs');
const path = require('path');
const E = require('./engine.js');
const OUT = path.join(__dirname, '../../app/content/kikoja/puzzles.json');
const argv = process.argv.slice(2), FROM = argv.includes('--from') ? +argv[argv.indexOf('--from') + 1] : 0;
const LIES = ['self', 'saw', 'stayed', 'heard'];
const num = p => parseInt(p.id.slice(1), 10);

// what a night may ask of the player; i = 0 for the first redrawn night
function want(level, i) {
  const lie = LIES[(i + { easy: 0, medium: 1, hard: 2 }[level]) % 4];
  if (level === 'easy') {
    if (i < 14) return { lie, steps: [1, 1], witness: 0, idle: 0, said: 5 + (i % 3 === 2 ? 1 : 0), walk: false, atK: true, facts: 1, locks: 0 };
    const wit = i % 2;
    return { lie: LIES[(i >> 1) % 4], steps: [1 + wit, 1 + wit], witness: wit, idle: 1, said: 6, walk: !wit && i % 4 === 0 && LIES[(i >> 1) % 4] !== 'heard', atK: false, facts: 1, locks: 0 };
  }
  if (level === 'medium') return { lie, steps: [2, 2], witness: 1, idle: 3, said: 6 + (i % 2), walk: i % 3 === 2 && lie !== 'heard', atK: false, facts: 1, locks: i % 4 === 3 ? 1 : 0 };
  // hard stays harder than medium by its six suspects, the locked door, the impossible walks and the vaguer statements
  return { lie, steps: [2, 2], witness: 2, idle: 4, said: 7 + (i % 2), walk: i % 2 === 1 && lie !== 'heard', atK: false, facts: 1, locks: 1 };
}

function table(list, title) {
  const avg = (a, f) => (a.reduce((x, y) => x + f(y), 0) / a.length).toFixed(2);
  for (const lv of ['easy', 'medium', 'hard']) {
    const a = list.filter(p => p.level === lv && num(p) >= (FROM || 10)), ms = a.map(E.measure);
    console.log(`${title} ${lv}: nights ${a.length} | steps avg ${avg(ms, m => m.steps)} max ${Math.max(...ms.map(m => m.steps))} | statements combined avg ${avg(ms, m => m.used)} max ${Math.max(...ms.map(m => m.used))} | statements on the board avg ${avg(ms, m => m.said)} max ${Math.max(...ms.map(m => m.said))} | idle avg ${avg(ms, m => m.idle)} max ${Math.max(...ms.map(m => m.idle))} | deep pairs ${ms.filter(m => m.pair === 'deep').length}`);
  }
}

const old = JSON.parse(fs.readFileSync(OUT, 'utf8'));
table(old, 'before');
if (FROM) {
  const seen = new Set(old.map(p => JSON.stringify(p.S)));
  const out = old.map(p => {
    const i = num(p) - FROM;
    if (i < 0) return p;
    const w = want(p.level, i), cfg = { house: p.house, target: p.target, n: p.n, T: p.T, thief: p.answer.thief };
    for (let s = 1; s < 12; s++) {
      if (s > 1) w.lie = LIES[(LIES.indexOf(w.lie) + 1) % 4];       // this place has no such night: another kind of lie
      if (w.lie === 'heard') w.walk = false;
      const g = E.light(cfg, w, num(p) * 1009 + p.diff * 7919 + s * 31);
      if (!g) { process.stderr.write(`${p.id}: no ${w.lie} night\n`); continue; }
      if (seen.has(JSON.stringify(g.S))) continue;
      seen.add(JSON.stringify(g.S));
      return { ...p, k: g.k, locks: g.locks, S: g.S, answer: g.answer };
    }
    throw new Error(`${p.id}: no light night found for ${JSON.stringify(w)}`);
  });
  fs.writeFileSync(OUT, JSON.stringify(out));
  table(out, 'after');
}
