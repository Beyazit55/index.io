// node veri_uret.js  -> klasördeki parca_*.json dosyalarından tek bir veri.json üretir
const fs = require("fs");
const jsonlar = fs.readdirSync(".").filter((a) => /^parca_\d+\.json$/.test(a))
  .sort((a, b) => Number(a.match(/\d+/)[0]) - Number(b.match(/\d+/)[0]));
let pivot = null, toplam = null, kapsanan = 0;
const parts = [];
for (const y of jsonlar) {
  const j = JSON.parse(fs.readFileSync(y, "utf8"));
  pivot = pivot || j.pivot;
  toplam = j.toplam;
  kapsanan += j.son - j.bas + 1;
  parts.push(...j.parts);
}
if (kapsanan !== toplam) throw new Error(`eksik grup: ${kapsanan}/${toplam}`);

const yuvarla = (x, n = 3) => Number(Number(x || 0).toFixed(n));
const asset = (s) => { const m = String(s || "").match(/(\d+)\s*$/); return m ? Number(m[1]) : 0; };
const TIP = { Part: 1, WedgePart: 2, CornerWedgePart: 3, TrussPart: 4, Seat: 5 };
const MESH_TIPI = { FileMesh: 1, Brick: 2, Sphere: 3, Cylinder: 4, Wedge: 5, Head: 6 };
const YUZ = { Front: 1, Back: 2, Left: 3, Right: 4, Top: 5, Bottom: 6 };
const ISIK_TIPI = { PointLight: 1, SpotLight: 2, SurfaceLight: 3 };
const tablo = () => { const l = [], idx = new Map(); return { l, al(v) { const k = JSON.stringify(v); if (!idx.has(k)) { l.push(v); idx.set(k, l.length); } return idx.get(k); } }; };
const MAT = tablo(), RENK = tablo(), MESH = tablo(), ISIK = tablo();
const V = [];
for (const p of parts) {
  let b = 0; const ek = [];
  if (p.rot.some((x) => Math.abs(x) > 0.005)) { b |= 1; ek.push(...p.rot.map((x) => yuvarla(x, 2))); }
  if (p.transparency > 0) { b |= 2; ek.push(yuvarla(p.transparency, 2)); }
  if (!p.canCollide) b |= 4;
  if (p.shape === "Ball" || p.shape === "Cylinder") { b |= 8; ek.push(p.shape === "Ball" ? 1 : 2); }
  if (p.mesh) {
    const m = p.mesh;
    b |= 16; ek.push(MESH.al([MESH_TIPI[m.type] || 1, asset(m.meshId), asset(m.textureId),
      ...m.scale.map((x) => yuvarla(x)), ...(m.offset || [0, 0, 0]).map((x) => yuvarla(x))]));
  }
  const dek = (p.decals || []).filter((d) => asset(d.texture) > 0);
  if (dek.length) {
    b |= 32; ek.push(dek.length);
    for (const d of dek) {
      const tur = d.class === "Texture" ? 1 : 0;
      ek.push(tur, asset(d.texture), YUZ[d.face] || 1, yuvarla(d.transparency, 2));
      if (tur === 1) ek.push(yuvarla(d.u || 2), yuvarla(d.v || 2));
    }
  }
  if (p.light) {
    const l = p.light;
    b |= 64; ek.push(ISIK.al([ISIK_TIPI[l.class] || 1, yuvarla(l.brightness, 2), ...l.color,
      yuvarla(l.range, 2), yuvarla(l.angle || 90, 1), YUZ[l.face] || 1, l.shadows ? 1 : 0]));
  }
  if (p.reflectance > 0) { b |= 128; ek.push(yuvarla(p.reflectance, 2)); }
  V.push(b, TIP[p.class] || 1, ...p.size.map((x) => yuvarla(x)), ...p.pos.map((x) => yuvarla(x)),
    RENK.al(p.color), MAT.al(p.material), ...ek);
}
const veri = { S: 1, N: parts.length, K: pivot.map((x) => yuvarla(x)), MAT: MAT.l, RENK: RENK.l, MESH: MESH.l, ISIK: ISIK.l, V };
fs.writeFileSync("veri.json", JSON.stringify(veri));
console.log(`veri.json: ${parts.length} parca, ${fs.statSync("veri.json").size} bayt`);
