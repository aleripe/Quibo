// Mappa a regioni per Conquista: i paesi di Natural Earth (world-atlas) raggruppati in 25 regioni.
// Output: assets/geo/map_regions.json = {bbox, regions: {id: [anelli]}, centers: {id: [lon, lat]}}.
// Uso: node regions.js <cartella output>  (da eseguire nella cartella con node_modules)
const fs = require('fs');
const topo = require('topojson-client');
const iso = require('i18n-iso-countries');

const R = {
  na_can: 'CA GL', na_usa: 'US', na_mex: 'MX GT BZ SV HN NI CR PA CU HT DO JM BS PR TT',
  sa_north: 'CO VE GY SR EC PE', sa_bra: 'BR', sa_south: 'AR CL UY PY BO FK',
  eu_brit: 'GB IE IS', eu_iber: 'ES PT', eu_west: 'FR BE NL LU', eu_central: 'DE PL CZ AT CH HU SK',
  eu_nord: 'NO SE FI DK', eu_south: 'IT SI HR BA RS ME XK MK AL GR', eu_east: 'UA BY MD RO BG LT LV EE', ru: 'RU',
  af_north: 'MA DZ TN LY EG EH', af_west: 'MR ML NE SN GM GW GN SL LR CI BF GH TG BJ NG',
  af_central: 'TD CM CF GQ GA CG CD AO', af_east: 'SD SS ER DJ ET SO KE UG RW BI TZ',
  af_south: 'ZM MW MZ ZW BW NA ZA LS SZ MG',
  me: 'TR CY SY LB IL PS JO IQ IR SA YE OM AE QA KW GE AM AZ', as_central: 'KZ UZ TM KG TJ AF',
  as_south: 'PK IN NP BT BD LK', as_china: 'CN MN TW', as_east: 'JP KR KP', as_se: 'MM TH LA KH VN MY BN PH',
  oc_ind: 'ID TL PG SB VU FJ NC', oc_aus: 'AU NZ',
};
const byCode = {};
for (const [id, codes] of Object.entries(R)) for (const c of codes.split(' ')) byCode[c] = id;

const OUT = process.argv[2];
const t = JSON.parse(fs.readFileSync('node_modules/world-atlas/countries-110m.json'));
const feats = topo.feature(t, t.objects.countries).features;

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
function simplify(pts, tol) {
  let m = 0, best = -1;
  for (let i = 1; i < pts.length - 1; i++) {
    const d = Math.hypot(pts[i][0] - pts[0][0], pts[i][1] - pts[0][1]);
    if (d > best) { best = d; m = i; }
  }
  const a = dp(pts.slice(0, m + 1), tol), b = dp(pts.slice(m), tol);
  return a.concat(b.slice(1));
}
function area(r) {
  let s = 0;
  for (let i = 0, j = r.length - 1; i < r.length; j = i++) s += (r[j][0] + r[i][0]) * (r[j][1] - r[i][1]);
  return Math.abs(s / 2);
}

const regions = {}, best = {}, missing = [];
for (const f of feats) {
  const code = f.id === '-99' ? null : iso.numericToAlpha2(f.id);
  const name = f.properties && f.properties.name;
  const id = byCode[code] || (name === 'Kosovo' ? 'eu_south' : name === 'N. Cyprus' ? 'me' : name === 'Somaliland' ? 'af_east' : null);
  if (!id) { missing.push(`${code || '?'} ${name}`); continue; }
  const g = f.geometry;
  const polys = g.type === 'Polygon' ? [g.coordinates] : g.coordinates;
  for (const p of polys) {
    const outer = p[0];
    // Isolette lontane (es. Hawaii, Aleutine oltre l'antimeridiano) restano: sono dello stesso paese.
    // Anelli a cavallo dell'antimeridiano (Russia, Figi): la parte oltre 180° si appiattisce sul bordo,
    // altrimenti l'anello attraversa tutta la mappa.
    const lons = outer.map((q) => q[0]);
    const ring = Math.max(...lons) - Math.min(...lons) > 180 ? outer.map(([x, y]) => [Math.min(x < 0 ? x + 360 : x, 180), y]) : outer;
    const simp = simplify(ring, 0.15);
    if (simp.length < 4) continue;
    (regions[id] = regions[id] || []).push(simp.flatMap(([x, y]) => [Math.round(x * 100), Math.round(y * 100)]));
    const a = area(outer);
    if (!best[id] || a > best[id].a) best[id] = { a, ring: outer };
  }
}
// Punto per l'etichetta: media dei vertici dell'anello più grande (basta per poligoni compatti).
const centers = {};
for (const [id, { ring }] of Object.entries(best)) {
  let x = 0, y = 0;
  for (const [a, b] of ring) { x += a; y += b; }
  centers[id] = [Math.round(x / ring.length * 10) / 10, Math.round(y / ring.length * 10) / 10];
}
// Correzioni a mano dove la media cade male (forme a C o allungate).
Object.assign(centers, { na_usa: [-98, 39], na_can: [-100, 58], ru: [95, 62], eu_nord: [17, 63], na_mex: [-100, 22],
  oc_ind: [118, -2], as_se: [102, 15], eu_south: [17, 42.5], me: [45, 28], af_south: [25, -22], sa_south: [-64, -30] });
fs.writeFileSync(`${OUT}/map_regions.json`, JSON.stringify({ bbox: [-170, -56, 180, 84], regions, centers }));
console.log(Object.keys(regions).length, 'regioni', (fs.statSync(`${OUT}/map_regions.json`).size / 1024).toFixed(0) + ' KB');
console.log('senza regione:', missing.join(', '));
