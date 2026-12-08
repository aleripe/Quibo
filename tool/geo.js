// Prepara gli asset geografici di Quibo da Natural Earth (world-atlas, pubblico dominio).
// Output: mappe (mondo/europa/italia) e sagome normalizzate dei paesi.
const fs = require('fs');
const topo = require('topojson-client');
const iso = require('i18n-iso-countries');

const OUT = process.argv[2];
fs.mkdirSync(OUT, { recursive: true });

function load(res) {
  const t = JSON.parse(fs.readFileSync(`node_modules/world-atlas/countries-${res}.json`));
  return topo.feature(t, t.objects.countries).features;
}

function polygonsOf(f) {
  const g = f.geometry;
  if (!g) return [];
  return g.type === 'Polygon' ? [g.coordinates] : g.type === 'MultiPolygon' ? g.coordinates : [];
}

// Douglas-Peucker. Per un anello chiuso si spezza nel punto più lontano dal primo,
// altrimenti primo e ultimo coincidono e la linea di riferimento degenera.
function simplify(pts, tol) {
  if (pts.length < 4) return pts;
  let m = 0, best = -1;
  for (let i = 1; i < pts.length - 1; i++) {
    const d = Math.hypot(pts[i][0] - pts[0][0], pts[i][1] - pts[0][1]);
    if (d > best) { best = d; m = i; }
  }
  const a = dp(pts.slice(0, m + 1), tol), b = dp(pts.slice(m), tol);
  return a.concat(b.slice(1));
}

function dp(pts, tol) {
  if (pts.length < 4) return pts;
  const keep = new Uint8Array(pts.length);
  keep[0] = keep[pts.length - 1] = 1;
  const stack = [[0, pts.length - 1]];
  while (stack.length) {
    const [a, b] = stack.pop();
    let maxD = 0, idx = -1;
    const [ax, ay] = pts[a], [bx, by] = pts[b];
    const dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy) || 1e-9;
    for (let i = a + 1; i < b; i++) {
      const d = Math.abs(dy * pts[i][0] - dx * pts[i][1] + bx * ay - by * ax) / len;
      if (d > maxD) { maxD = d; idx = i; }
    }
    if (maxD > tol && idx > 0) { keep[idx] = 1; stack.push([a, idx], [idx, b]); }
  }
  return pts.filter((_, i) => keep[i]);
}

function ringArea(r) {
  let s = 0;
  for (let i = 0, j = r.length - 1; i < r.length; j = i++) s += (r[j][0] + r[i][0]) * (r[j][1] - r[i][1]);
  return Math.abs(s / 2);
}

// Mappa: anelli esterni in lon/lat * 100 (interi), solo quelli che toccano il riquadro.
function mapAsset(res, bbox, tol, name) {
  const [w, s, e, n] = bbox;
  const rings = [];
  for (const f of load(res)) {
    for (const poly of polygonsOf(f)) {
      const outer = poly[0];
      const inside = outer.some(([x, y]) => x >= w - 5 && x <= e + 5 && y >= s - 5 && y <= n + 5);
      if (!inside) continue;
      const simp = simplify(outer, tol);
      if (simp.length < 4) continue;
      rings.push(simp.flatMap(([x, y]) => [Math.round(x * 100), Math.round(y * 100)]));
    }
  }
  fs.writeFileSync(`${OUT}/${name}.json`, JSON.stringify({ bbox, rings }));
  console.log(name, rings.length, 'anelli', (fs.statSync(`${OUT}/${name}.json`).size / 1024).toFixed(0) + ' KB');
}

mapAsset('110m', [-180, -60, 180, 84], 0.15, 'map_world');
mapAsset('50m', [-25, 34, 45, 71.5], 0.05, 'map_europe');
mapAsset('10m', [6.0, 36.3, 19.0, 47.2], 0.01, 'map_italy');

// Sagome: per paese, poligoni principali proiettati e normalizzati in 0..1000.
const shapes = {};
for (const f of load('50m')) {
  const a2 = iso.numericToAlpha2(f.id);
  if (!a2) continue;
  let polys = polygonsOf(f).map((p) => p[0]);
  if (!polys.length) continue;
  // Si scartano isole e territori lontani piccoli rispetto alla parte principale.
  const areas = polys.map(ringArea);
  const maxA = Math.max(...areas);
  const main = polys[areas.indexOf(maxA)];
  const [cx0, cy0] = main.reduce(([sx, sy], [x, y]) => [sx + x / main.length, sy + y / main.length], [0, 0]);
  polys = polys.filter((p, i) => {
    if (areas[i] < maxA * 0.03) return false;
    const [px, py] = p[0];
    return Math.hypot(px - cx0, py - cy0) < 25; // niente territori d'oltremare
  });
  const lat0 = (cy0 * Math.PI) / 180;
  const proj = polys.map((p) => p.map(([x, y]) => [x * Math.cos(lat0), -y]));
  const all = proj.flat();
  const minX = Math.min(...all.map((p) => p[0])), maxX = Math.max(...all.map((p) => p[0]));
  const minY = Math.min(...all.map((p) => p[1])), maxY = Math.max(...all.map((p) => p[1]));
  const scale = 1000 / Math.max(maxX - minX, maxY - minY);
  const out = proj
    .map((p) => simplify(p.map(([x, y]) => [(x - minX) * scale, (y - minY) * scale]), 1.5))
    .filter((p) => p.length >= 4)
    .map((p) => p.flatMap(([x, y]) => [Math.round(x), Math.round(y)]));
  if (out.length) shapes[a2] = { w: Math.round((maxX - minX) * scale), h: Math.round((maxY - minY) * scale), r: out };
}
fs.writeFileSync(`${OUT}/shapes.json`, JSON.stringify(shapes));
console.log('sagome', Object.keys(shapes).length, (fs.statSync(`${OUT}/shapes.json`).size / 1024).toFixed(0) + ' KB');
