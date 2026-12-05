// Sichtvorschau der Spieler-Zier und des Klassen-Wappens (1.2.4 W1/W2, modules/UnitFrames/Deco.lua) aus den erzeugten Texturen,
// vor dem Spieltest:
//   node scripts/preview-spieler.mjs [--out docs/unitframe-src/vorschau-spieler.png] [--zoom 3]
// Fuenf Spielerrahmen (keine Zier, Elite, Rar, Rar-Elite, Boss), jeweils mit Klassen-Wappen, PvP-Abzeichen und Stufen-Plakette,
// dazu ein Ziel (Spieler) mit Wappen und PvP: zeigt, dass Wappen und Zier Plakette, PvP und Rohraufnahmen nicht verdecken.
// Lagen und Masse aus dem Lua-Code (Test-VM): Zier gespiegelt (Ringmitte der Hinterlage bei 1 - cx), Wappen bei Deco.BADGE.
// Portraet: Ausschnitt aus dem Entwurf entwurf-rahmen-v1.jpg; Klassensymbol und Fraktions-Wappen: farbige Platzhalter (die
// Atlanten liegen nur im Client).
import { readFileSync } from "node:fs";
import path from "node:path";
import { createVm, ROOT } from "../tests/helpers/wow-vm.mjs";
import { tube, setZoom, htmlOf, SKIN as SK, TINTS as TN, LIQ as L, abs, px, rgb, texUrl, renderHtml } from "./preview-unitframe.mjs";

const args = process.argv.slice(2);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const out = path.resolve(ROOT, opt("--out", "docs/unitframe-src/vorschau-spieler.png"));
const Z = Number(opt("--zoom", 3));
setZoom(Z);

const vm = createVm();
const D = vm.lua("return NS.UnitFrameDeco");
const G = D.GEO, R = D.RING, B = D.BADGE, PV = D.PVP, LT = D.LAYOUT;
const draft = "data:image/jpeg;base64," + readFileSync(path.join(ROOT, "docs", "unitframe-src", "entwurf-rahmen-v1.jpg")).toString("base64");
const dwarf = [350, 443, 201], boar = [1760, 1479, 178];
const img = (name, x, y, w, h, flip = false) =>
  `<div style="${abs(x, y, w, h, `background:url(${texUrl(name)});background-size:100% 100%${flip ? ";transform:scaleX(-1)" : ""}`)}"></div>`;
const disc = (x, y, d, c) => `<div style="${abs(x - d / 2, y - d / 2, d, d,
  `border-radius:50%;background:radial-gradient(circle at 38% 32%,${rgb(c.map((v) => Math.min(1, v + 0.4)))},${rgb(c)} 55%,${rgb(c.map((v) => v * 0.3))})`)}"></div>`;

/** Roehren in den Rohraufnahmen (wie Deco.lua socketEnd); player = Ring links der Roehren */
function sockets(pcx, pcy, rs, bars, player) {
  const SO = SK.SOCKET, half = rs / 2;
  return bars.map(([kind, y, h]) => {
    const F = L.UF_FRAMES[kind], U = L.UF_FRAME, total = h + Math.max(U.extraMin, h * U.extraRel);
    const W = G.socket[kind], yc = y + h / 2 - (F.dy || 0) * total - pcy, want = -((W.top + W.bot) / 2) * half;
    if (Math.abs(want - yc) > SO.maxDy * half) return null;
    return { dy: yc - want, end: player ? pcx - W.endX * half : pcx + W.endX * half };
  });
}

/** ein Rahmen: player = Portraet links (Spieler), sonst rechts (Ziel); kind = Zier (nur Spieler), badge/pvp an/aus */
function frame({ ox, oy, player, kind, badge = true, pvp = true, level, name, portrait, cls }) {
  const S = SK.SPEC[player ? "player" : "target"], pw = S.portraitSize, rs = Math.floor(pw * SK.RING_SCALE + 0.5);
  const pcx = player ? ox + 50 : ox + 170, pcy = oy + 60, hh = 20, ph = 10, by = pcy - 9;
  const far = player ? ox + 210 : ox + 10; // aeusseres Roehrenende
  const sgn = player ? -1 : 1; // Winkel: Spieler ungespiegelt, Ziel 180 - Winkel
  const at = (deg, r) => { const a = ((player ? deg : 180 - deg) * Math.PI) / 180; return [pcx + Math.cos(a) * r, pcy - Math.sin(a) * r]; };
  let html = "";
  const [sx, sy, sr] = portrait, kk = pw / (2 * sr);
  html += `<div style="${abs(pcx - pw / 2, pcy - pw / 2, pw, pw, `border-radius:50%;background:url(${draft});background-size:${px(2048 * kk)} ${px(2048 * kk)};background-position:${px(-(sx - sr) * kk)} ${px(-(sy - sr) * kk)}`)}"></div>`;
  // Roehren im Sockel
  const so = sockets(pcx, pcy, rs, [["power", by + hh, ph], ["health", by, hh]], player);
  const tint = player ? TN.player : TN.friendly;
  [["power", by + hh, ph, { tex: "mono", color: [0.1, 0.15, 1] }, 0.55, null], ["health", by, hh, tint, 0.72, null]].forEach(([kd, y, h, t, fill, trail], i) => {
    const s = so[i];
    const x0 = player ? s.end : far, x1 = player ? far : s.end;
    html += tube({ kind: kd, x: x0, y: y - s.dy, w: x1 - x0, h, mirror: !player, tint: t, fill, trail, open: player ? "left" : "right" }).html;
  });
  // Zier: Hinterlage unter dem Ring, gespiegelt am Spieler
  const k = (rs / 2) * R.inner / G.rin;
  if (kind) {
    const g = G[kind], cx = player ? 1 - g.cx : g.cx;
    html += img(`uf-ziel-${kind}`, pcx - cx * G.backW * k, pcy - g.cy * G.backH * k, G.backW * k, G.backH * k, player);
  }
  const [rx, ry, rsz] = vm.lua(`return { NS.UnitFrameDeco.SocketPlace(${rs}, ${player}) }`);
  html += img("uf-ring-aufnahme", pcx + rx - rsz / 2, pcy - ry - rsz / 2, rsz, rsz, player);
  if (kind) {
    const g = G[kind], cx = player ? 1 - g.cx : g.cx;
    if (g.tall) html += img(`uf-ziel-${kind}-front`, pcx - cx * G.backW * k, pcy - g.cy * G.backH * k, G.backW * k, G.backH * k, player);
    else html += img(`uf-ziel-${kind}-front`, pcx - (G.front * k) / 2, pcy - (G.front * k) / 2, G.front * k, G.front * k, player);
  }
  // Stufen-Plakette aussen unten (Spieler eckig unten links, Ziel rund mit Stein unten rechts)
  const P = SK.PLATE, plate = player ? "square" : "badge", ps = Math.floor(pw * P[plate] + 0.5), ins = Math.floor(pw * P.inset + 0.5);
  const plx = pcx + sgn * (pw / 2 - ins), ply = pcy + pw / 2 - ins;
  html += `<div style="${abs(plx - ps / 2, ply - ps / 2, ps, ps, `background:url(${texUrl(player ? "uf-level-square" : "uf-ziel-level")});background-size:100% 100%;display:flex;align-items:center;justify-content:center;font:${px(Math.max(7, Math.round(ps * (player ? P.font : LT.levelFont))))} Marcellus;color:${rgb(SK.NAME.color)}`)}">${level}</div>`;
  const rm = (rs / 2) * (R.inner + R.outer) / 2;
  if (pvp) { // PvP-Abzeichen (Platzhalter Horde-Rot)
    const [x, y] = at(PV.angle, rm), s = rs * PV.sock;
    html += img("uf-ziel-marker-small", x - s / 2, y - s / 2, s, s) + disc(x, y, s * PV.icon * 0.8, [0.7, 0.12, 0.08]);
  }
  if (badge) { // Klassen-Wappen (Platzhalter in Klassenfarbe)
    const [x, y] = at(B.angle, rm), s = rs * B.sock;
    html += img("uf-ziel-marker-small", x - s / 2, y - s / 2, s, s) + disc(x, y, s * B.icon, cls);
  }
  const N = SK.NAME, ns = S.nameSize;
  const st = `font:${px(ns)} Marcellus;color:${rgb(N.color)};text-shadow:${px(1)} ${px(1)} 0 ${rgb(N.shadow, N.shadow[3])};white-space:nowrap;position:absolute;top:${px(by - 20)};`;
  html += player ? `<div style="${st}left:${px(pcx + rs / 2 + 4)}">${name}</div>` : `<div style="${st}right:calc(100% - ${px(pcx - rs / 2 - 4)})">${name}</div>`;
  return html;
}

const MAGE = [0.25, 0.78, 0.92], WARRIOR = [0.78, 0.61, 0.43];
const W = 460, H = 450;
const body = [
  frame({ ox: 0, oy: 20, player: true, kind: null, level: 60, name: "Keine Zier", portrait: dwarf, cls: MAGE }),
  frame({ ox: 230, oy: 20, player: true, kind: "elite", level: 60, name: "Elite", portrait: dwarf, cls: MAGE }),
  frame({ ox: 0, oy: 160, player: true, kind: "rare", level: 60, name: "Rar", portrait: dwarf, cls: MAGE }),
  frame({ ox: 230, oy: 160, player: true, kind: "rareelite", level: 60, name: "Rar-Elite", portrait: dwarf, cls: MAGE }),
  frame({ ox: 0, oy: 300, player: true, kind: "boss", level: 60, name: "Boss", portrait: dwarf, cls: MAGE }),
  frame({ ox: 230, oy: 300, player: false, kind: null, level: 58, name: "Ziel (Spieler)", portrait: boar, cls: WARRIOR }),
].join("\n");
renderHtml(htmlOf({ W, H, body }), out, W * Z, H * Z);
console.log("Vorschau: " + out);
