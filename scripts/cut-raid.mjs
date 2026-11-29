// Schneidet die Teile der Raid-Kachel aus dem freigegebenen Textur-Bogen docs/raid-src/sheet-raid-v2.jpg (2048 x 2048, reines Gruen
// #00FF00 als Hintergrund) und schreibt RGBA-TGA (32 bit, Zweierpotenzen) nach addon/LucidVials/Media/raid/. Zielbild:
// docs/raid-src/entwurf-raid-liegend-v1.jpg (liegend) und entwurf-raid-hochkant-v1.jpg (hochkant). Mitgenommen werden nur die HOHLEN
// Rahmen (die gefuellten Muster oben links/rechts zeigen nur das Zielbild; die Fluessigkeit zeichnet die Engine):
//   tube        liegende Roehre, hohl (3-Slice waagrecht: Kappen = halbe Hoehe)
//   phial       Phiole hochkant, hohl (3-Slice senkrecht: Kappen oben/unten)
//   mana        duenne Mana-Roehre, hohl (3-Slice waagrecht)
//   role-tank, role-heal, role-dps     Rollen-Plaketten (rund, Bronzefassung)
//   gem-white, gem-red, gem-green, gem-blue, gem-purple   Edelsteine (Originale); gem-mono = entsaettigter heller Stein zum Einfaerben
//   aura-round, aura-square            Aura-Fassung rund / eckig (Innenflaeche durchsichtig)
//   glow                               weisser Gluehring (Alpha aus der Weisse, Farbe weiss; im Spiel per Vertexfarbe getoent)
// Freistellen wie scripts/cut-config.mjs (keySheet: Alpha aus G - max(R, B), Gruen-Saum entfernt; Verkleinern im vormultiplizierten
// Alpha). Die Ausschnitte (SRC) hat eine Zusammenhangs-Suche im freigestellten Bogen ermittelt (+ Rand); OPEN = Glasoeffnung der
// hohlen Rahmen in Anteilen der TGA, gleich in modules/UnitFrames/Raid.lua (Raid.MEDIA_GEO), tests/unitframes-raid.test.mjs
// vergleicht beide.
// Aufruf: node scripts/cut-raid.mjs [--measure]   (braucht Chrome/Edge fuer JPG -> PNG, wie media-lib.mjs jpgToPng)
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { decodePng, jpgToPng, tgaRgba } from "./media-lib.mjs";
import { keySheet, resample, toRgba } from "./cut-config.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const SHEET = path.join(ROOT, "docs", "raid-src", "sheet-raid-v2.jpg");
export const OUT_DIR = path.join(ROOT, "addon", "LucidVials", "Media", "raid");

const PAD = 4; // Rand um die gefundene Huelle (weiche Kante, Schatten)
const box = (x, y, w, h, pad = PAD) => ({ x: x - pad, y: y - pad, w: w + 2 * pad, h: h + 2 * pad });

/** Teile: src = Ausschnitt im Bogen, size = TGA-Masse; kind: "frame" (hohl), "plain", "mono" (entsaettigt), "glow" */
export const PARTS = {
  tube: { src: box(50, 467, 1134, 239), size: [512, 128], kind: "frame" },
  phial: { src: box(1760, 124, 226, 624), size: [64, 256], kind: "frame" },
  mana: { src: box(52, 919, 1321, 129), size: [512, 64], kind: "frame" },
  "role-tank": { src: box(54, 1187, 286, 286), size: [64, 64], kind: "plain" },
  "role-heal": { src: box(375, 1187, 286, 286), size: [64, 64], kind: "plain" },
  "role-dps": { src: box(696, 1187, 286, 286), size: [64, 64], kind: "plain" },
  "gem-white": { src: box(1093, 1290, 160, 160), size: [64, 64], kind: "plain" },
  "gem-red": { src: box(1277, 1290, 160, 160), size: [64, 64], kind: "plain" },
  "gem-green": { src: box(1460, 1290, 160, 160), size: [64, 64], kind: "green" },
  "gem-blue": { src: box(1645, 1290, 160, 160), size: [64, 64], kind: "plain" },
  "gem-purple": { src: box(1827, 1290, 160, 160), size: [64, 64], kind: "plain" },
  "gem-mono": { src: box(1093, 1290, 160, 160), size: [64, 64], kind: "mono" },
  "aura-round": { src: box(54, 1579, 420, 420), size: [128, 128], kind: "plain" },
  "aura-square": { src: box(555, 1580, 415, 415), size: [128, 128], kind: "plain" },
  glow: { src: box(1080, 1582, 412, 413, 40), size: [128, 128], kind: "glow" },
};

// Glasoeffnung der hohlen Rahmen (Anteile 0..1 der TGA: l, r, t, b = Abstand der Oeffnung vom jeweiligen Rand) und
// 3-Slice-Kappen (Anteil der Laengsachse); mit --measure aus dem Bogen nachgemessen
export const OPEN = {
  tube: { l: 0.036, r: 0.034, t: 0.121, b: 0.126, cap: 0.11 },
  phial: { l: 0.115, r: 0.115, t: 0.106, b: 0.087, cap: 0.2 },
  mana: { l: 0.028, r: 0.028, t: 0.212, b: 0.212, cap: 0.05 },
};

function blank(w, h) {
  return { w, h, r: new Float32Array(w * h), g: new Float32Array(w * h), b: new Float32Array(w * h), a: new Float32Array(w * h) };
}

function crop(img, { x, y, w, h }) {
  const out = blank(w, h);
  for (let j = 0; j < h; j++) {
    for (let i = 0; i < w; i++) {
      const sx = x + i, sy = y + j, o = j * w + i;
      if (sx < 0 || sy < 0 || sx >= img.w || sy >= img.h) continue;
      const s = sy * img.w + sx;
      out.r[o] = img.r[s]; out.g[o] = img.g[s]; out.b[o] = img.b[s]; out.a[o] = img.a[s];
    }
  }
  return out;
}

/** Gluehring: Alpha aus der Weisse ueber dem Gruen (min(R, B)), Farbe weiss - kein Gruensaum, im Spiel per Vertexfarbe getoent */
function cutGlow(rgba, sheetW, src) {
  const out = blank(src.w, src.h);
  for (let j = 0; j < src.h; j++) {
    for (let i = 0; i < src.w; i++) {
      const s = ((src.y + j) * sheetW + src.x + i) * 4, o = j * src.w + i;
      const a = Math.min(rgba[s], rgba[s + 2]) / 255;
      out.r[o] = out.g[o] = out.b[o] = 1;
      out.a[o] = a < 0.04 ? 0 : a;
    }
  }
  return out;
}

/** heller, entsaettigter Stein (Leuchtdichte, angehoben), damit die Vertexfarbe ihn sauber einfaerbt */
function mono(img) {
  for (let o = 0; o < img.w * img.h; o++) {
    const l = Math.min(1, (0.3 * img.r[o] + 0.59 * img.g[o] + 0.11 * img.b[o]) * 1.15);
    img.r[o] = img.g[o] = img.b[o] = l;
  }
  return img;
}

/**
 * Gruener Stein: der Schluessel wuerde seine Facetten durchsichtig machen. Innerhalb der Bronzefassung (Kreis, Radius GREEN_CORE x
 * halbe Breite) gilt die Originalfarbe voll deckend; aussen das normale Freistellen (die Fassung ist Bronze, kein Gruen).
 */
const GREEN_CORE = 0.8;
function cutGreenGem(rgba, sheetW, keyed, src) {
  const img = noGreen(crop(keyed, src));
  const cx = src.w / 2, cy = src.h / 2, R = (Math.min(src.w, src.h) / 2 - PAD) * GREEN_CORE;
  for (let j = 0; j < src.h; j++) {
    for (let i = 0; i < src.w; i++) {
      if (Math.hypot(i + 0.5 - cx, j + 0.5 - cy) > R) continue;
      const s = ((src.y + j) * sheetW + src.x + i) * 4, o = j * src.w + i;
      img.r[o] = rgba[s] / 255; img.g[o] = rgba[s + 1] / 255; img.b[o] = rgba[s + 2] / 255; img.a[o] = 1;
    }
  }
  return img;
}

/** Restgruen sicher entfernen: G nie ueber max(R, B) (Bronze, Braun, Glas haben nie einen Gruenstich) */
function noGreen(img) {
  for (let o = 0; o < img.w * img.h; o++) img.g[o] = Math.min(img.g[o], Math.max(img.r[o], img.b[o]));
  return img;
}

/** Glasoeffnung eines hohlen Rahmens messen: entlang der Mittellinien vom Rand nach innen bis zum ersten durchsichtigen Punkt */
export function measureOpen(img) {
  const { w, h } = img;
  const cy = h >> 1, cx = w >> 1, A = 0.5;
  const scan = (from, to, step, at) => {
    let seen = false;
    for (let p = from; p !== to; p += step) {
      const a = at(p);
      if (a >= A) seen = true;
      else if (seen) return Math.abs(p - from);
    }
    return 0;
  };
  return {
    l: scan(0, w, 1, (x) => img.a[cy * w + x]) / w,
    r: scan(w - 1, -1, -1, (x) => img.a[cy * w + x]) / w,
    t: scan(0, h, 1, (y) => img.a[y * w + cx]) / h,
    b: scan(h - 1, -1, -1, (y) => img.a[y * w + cx]) / h,
  };
}

/** alle Teile -> Map name -> { w, h, rgba } */
export function cutAll(sheetRgba) {
  const sheet = keySheet(sheetRgba);
  const out = new Map();
  for (const [name, part] of Object.entries(PARTS)) {
    let img;
    if (part.kind === "glow") img = cutGlow(sheetRgba.rgba, sheetRgba.w, part.src);
    else if (part.kind === "green") img = cutGreenGem(sheetRgba.rgba, sheetRgba.w, sheet, part.src);
    else if (part.kind === "mono") img = mono(crop(sheet, part.src));
    else img = noGreen(crop(sheet, part.src));
    out.set(name, toRgba(resample(img, part.size[0], part.size[1])));
  }
  return out;
}

function main() {
  const tmp = mkdtempSync(path.join(os.tmpdir(), "lucid-raid-cut-"));
  try {
    const png = path.join(tmp, "sheet.png");
    jpgToPng(SHEET, png);
    const sheet = decodePng(readFileSync(png));
    if (sheet.w !== 2048 || sheet.h !== 2048) throw new Error(`Bogen hat ${sheet.w} x ${sheet.h}, erwartet 2048 x 2048`);
    if (process.argv.includes("--measure")) {
      const keyed = keySheet(sheet);
      for (const name of ["tube", "phial", "mana"]) {
        const m = measureOpen(crop(keyed, PARTS[name].src));
        console.log(name, Object.fromEntries(Object.entries(m).map(([k, v]) => [k, Math.round(v * 1000) / 1000])));
      }
      return;
    }
    mkdirSync(OUT_DIR, { recursive: true });
    for (const [name, img] of cutAll(sheet)) {
      writeFileSync(path.join(OUT_DIR, name + ".tga"), tgaRgba(img));
      console.log(`${name}.tga  ${img.w} x ${img.h}`);
    }
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) main();
