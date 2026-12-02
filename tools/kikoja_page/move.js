/* «لحظه‌ی کشف»: do two pinned statements need a walk nobody can make? Rooms are one door apart per 15 minutes and a locked door
   cannot be passed that quarter (the same rule as server/tools/kikoja/engine.js). It reads only what the player pinned, never an answer. */
function kkImpossibleMove(pinned, doors, locks) {
  const nb = {};
  for (const [a, b] of doors) { (nb[a] = nb[a] || []).push(b); (nb[b] = nb[b] || []).push(a); }
  const shut = new Set();
  for (const [a, b, t] of locks || []) { shut.add(a + '|' + b + '|' + t); shut.add(b + '|' + a + '|' + t); }
  const walk = (r1, t1, r2, t2) => {
    let at = new Set([r1]);
    for (let t = t1; t < t2; t++) { const nx = new Set(at); for (const r of at) for (const n of nb[r] || []) if (!shut.has(r + '|' + n + '|' + t)) nx.add(n); at = nx; }
    return at.has(r2);
  };
  let best = null;
  for (let i = 0; i < pinned.length; i++) for (let j = i + 1; j < pinned.length; j++)
    for (const [q, t, r, neg] of pinned[i].cons) for (const [q2, u, r2, neg2] of pinned[j].cons) {
      if (neg || neg2 || q !== q2 || t === u) continue;
      const fwd = t < u, from = fwd ? [r, t] : [r2, u], to = fwd ? [r2, u] : [r, t];
      if (walk(from[0], from[1], to[0], to[1])) continue;
      const found = {a: pinned[fwd ? i : j].id, b: pinned[fwd ? j : i].id, q, from: from[0], t1: from[1], to: to[0], t2: to[1]};
      if (!best || found.t2 - found.t1 < best.t2 - best.t1) best = found;
    }
  return best;
}
if (typeof module !== 'undefined') module.exports = { kkImpossibleMove };
