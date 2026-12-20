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

// Odadan çok uzaktaki tek tük parçaları at (ör. Studio'nun spawn platformu)
const medyan = (a) => { const b = [...a].sort((x, y) => x - y); return b[Math.floor(b.length / 2)]; };
const M = [0, 1, 2].map((k) => medyan(parts.map((p) => p.pos[k])));
const uzak = (p) => Math.hypot(p.pos[0] - M[0], p.pos[1] - M[1], p.pos[2] - M[2]) > 100000;
const atilan = parts.filter(uzak);
atilan.forEach((p) => console.log(`Atildi (odadan uzak): ${p.class} boyut ${p.size} konum ${p.pos}`));
const oda = parts.filter((p) => !uzak(p));

// Dönmüş parçanın dünya eksenlerindeki yarı uzunlukları (YXZ sırası)
const yariKutu = (p) => {
  const [rx, ry, rz] = p.rot.map((d) => (d * Math.PI) / 180);
  const Ry = [[Math.cos(ry), 0, Math.sin(ry)], [0, 1, 0], [-Math.sin(ry), 0, Math.cos(ry)]];
  const Rx = [[1, 0, 0], [0, Math.cos(rx), -Math.sin(rx)], [0, Math.sin(rx), Math.cos(rx)]];
  const Rz = [[Math.cos(rz), -Math.sin(rz), 0], [Math.sin(rz), Math.cos(rz), 0], [0, 0, 1]];
  const mul = (A, B) => A.map((r) => [0, 1, 2].map((j) => r[0] * B[0][j] + r[1] * B[1][j] + r[2] * B[2][j]));
  const R = mul(mul(Ry, Rx), Rz);
  return [0, 1, 2].map((i) => [0, 1, 2].reduce((t, j) => t + Math.abs(R[i][j]) * p.size[j] / 2, 0));
};
const mn = [Infinity, Infinity, Infinity], mx = [-Infinity, -Infinity, -Infinity];
for (const p of oda) {
  const h = yariKutu(p);
  for (let k = 0; k < 3; k++) { mn[k] = Math.min(mn[k], p.pos[k] - h[k]); mx[k] = Math.max(mx[k], p.pos[k] + h[k]); }
}
// Yeni çapa: odanın tabanının ortası (oyuncunun ayağının basacağı nokta)
const capa = [(mn[0] + mx[0]) / 2, mn[1], (mn[2] + mx[2]) / 2];
for (const p of oda) p.pos = p.pos.map((x, k) => x - capa[k]);
console.log(`Oda boyutu: ${(mx[0] - mn[0]).toFixed(1)} x ${(mx[1] - mn[1]).toFixed(1)} x ${(mx[2] - mn[2]).toFixed(1)}`);

const yuvarla = (x, n = 3) => Number(Number(x || 0).toFixed(n));
const asset = (s) => { const m = String(s || "").match(/(\d+)\s*$/); return m ? Number(m[1]) : 0; };
const TIP = { Part: 1, WedgePart: 2, CornerWedgePart: 3, TrussPart: 4, Seat: 5 };
const MESH_TIPI = { FileMesh: 1, Brick: 2, Sphere: 3, Cylinder: 4, Wedge: 5, Head: 6 };
const YUZ = { Front: 1, Back: 2, Left: 3, Right: 4, Top: 5, Bottom: 6 };
const ISIK_TIPI = { PointLight: 1, SpotLight: 2, SurfaceLight: 3 };
const tablo = () => { const l = [], idx = new Map(); return { l, al(v) { const k = JSON.stringify(v); if (!idx.has(k)) { l.push(v); idx.set(k, l.length); } return idx.get(k); } }; };
const MAT = tablo(), RENK = tablo(), MESH = tablo(), ISIK = tablo();
// Gruplar: her yol ve tüm üst yolları (üst grup önce gelsin diye sıralı)
const yollar = new Set();
for (const p of oda) {
  const s = (p.path || "").split("/").filter(Boolean);
  for (let k = 1; k <= s.length; k++) yollar.add(s.slice(0, k).join("/"));
}
const G = [...yollar].sort((a, b) => a.split("/").length - b.split("/").length || a.localeCompare(b));
const gIdx = new Map(G.map((y, i) => [y, i + 1]));
// G satırı: [üst grup no (0 = kök), isim]
const GRUP = G.map((y) => { const s = y.split("/"); return [s.length > 1 ? gIdx.get(s.slice(0, -1).join("/")) : 0, s[s.length - 1]]; });
const V = [];
for (const p of oda) {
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
    RENK.al(p.color), MAT.al(p.material), p.path ? gIdx.get(p.path) : 0, ...ek);
}
const veri = { S: 3, GRUP, N: oda.length, K: pivot.map((x, k) => yuvarla(x + capa[k])),
  B: [0, 1, 2].map((k) => yuvarla(mx[k] - mn[k], 1)), MAT: MAT.l, RENK: RENK.l, MESH: MESH.l, ISIK: ISIK.l, V };
fs.writeFileSync("veri.json", JSON.stringify(veri));
console.log(`Grup: ${GRUP.length}`);
console.log(`veri.json: ${oda.length} parca, ${fs.statSync("veri.json").size} bayt`);
