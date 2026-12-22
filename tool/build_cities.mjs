// Builds the bundled offline city dataset from GeoNames exports.
//
// Source files (CC BY 4.0, https://www.geonames.org/):
//   cities15000.txt       - populated places with population > 15,000
//   admin1CodesASCII.txt  - first-order administrative division names
//   countryInfo.txt       - ISO country codes and names
//
// Usage:
//   node tool/build_cities.mjs <path-to-geonames-directory>
//
// Output:
//   assets/data/cities.json.gz  (bundled in the app; no network needed)

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const srcDir = process.argv[2] ?? process.env.GEONAMES_DIR;
if (!srcDir) {
  console.error('Usage: node tool/build_cities.mjs <geonames-dir>');
  process.exit(1);
}

const read = (name) =>
  fs.readFileSync(path.join(srcDir, name), 'utf8').split(/\r?\n/).filter(Boolean);

// --- Countries -------------------------------------------------------------
const countries = {};
for (const line of read('countryInfo.txt')) {
  if (line.startsWith('#')) continue;
  const c = line.split('\t');
  if (c[0] && c[4]) countries[c[0]] = c[4];
}

// --- Admin 1 divisions -----------------------------------------------------
const admin1 = {};
for (const line of read('admin1CodesASCII.txt')) {
  const c = line.split('\t');
  if (c[0]) admin1[c[0]] = c[1];
}

// --- Cities ----------------------------------------------------------------
const SKIP_FEATURE_CODES = new Set([
  'PPLX', // section of populated place
  'PPLH', // historical populated place
  'PPLQ', // abandoned populated place
  'PPLW', // destroyed populated place
  'PPLS', // populated places (plural)
  'PPLF', // farm village
  'PPLR', // religious populated place
  'STLMT', // israeli settlement
]);

const asciiOnly = (s) => /^[\x20-\x7E]+$/.test(s);
const seen = new Set();
const cities = [];

for (const line of read('cities15000.txt')) {
  const c = line.split('\t');
  const id = c[0];
  if (seen.has(id)) continue;
  seen.add(id);

  const name = c[1];
  const asciiName = c[2] || name;
  const countryCode = c[8];
  const admin1Code = c[10];
  const population = Number(c[14]) || 0;
  const lat = Number(c[4]);
  const lon = Number(c[5]);
  const tz = c[17];
  const featureCode = c[7];

  if (!name || !countryCode || !tz) continue;
  if (SKIP_FEATURE_CODES.has(featureCode)) continue;
  if (!Number.isFinite(lat) || !Number.isFinite(lon)) continue;

  let alternates = [];
  if (population >= 50000 || featureCode === 'PPLC' || featureCode === 'PPLA') {
    const lower = new Set([name.toLowerCase(), asciiName.toLowerCase()]);
    alternates = (c[3] || '')
      .split(',')
      .filter((a) => asciiOnly(a) && a.length >= 3 && a.length <= 26)
      .filter((a) => {
        const k = a.toLowerCase();
        if (lower.has(k)) return false;
        lower.add(k);
        return true;
      })
      // Short, plain spellings (e.g. "Mecca" for Makkah, "Medina" for
      // Madinah) are the most useful aliases for search, so prefer them.
      .sort((a, b) => a.length - b.length || a.localeCompare(b))
      .slice(0, 12);
  }

  const region = admin1[`${countryCode}.${admin1Code}`] ?? '';
  cities.push([
    name,
    asciiName,
    countryCode,
    region,
    Math.round(lat * 100000) / 100000,
    Math.round(lon * 100000) / 100000,
    tz,
    population,
    alternates,
  ]);
}

cities.sort((a, b) => b[7] - a[7]);

const payload = {
  version: 1,
  dataset: 'GeoNames cities15000 (2026)',
  attribution:
    'City data from GeoNames (https://www.geonames.org/), licensed under CC BY 4.0.',
  countries,
  cities,
};

const outDir = path.resolve('assets', 'data');
fs.mkdirSync(outDir, { recursive: true });
const json = JSON.stringify(payload);
const gz = zlib.gzipSync(Buffer.from(json, 'utf8'), { level: 9 });
fs.writeFileSync(path.join(outDir, 'cities.json.gz'), gz);

console.log(
  `Wrote ${cities.length} cities, ${Object.keys(countries).length} countries -> ` +
    `assets/data/cities.json.gz (${(gz.length / 1024).toFixed(0)} KB gzipped, ` +
    `${(json.length / 1024).toFixed(0)} KB raw)`,
);
