// Generates estimated market listings (marketListings) for every model generation in
// app/assets/vehicle_catalog.json and writes them to seed/market_listings.json.
//
// These are NOT real ads. Prices come from a simple depreciation model:
//   new price of the model family (EUR, year 2000 level, +2.5 % per year for later years)
//   x generation factor (default 1)
//   x (0.015 + 0.985 * e^(-age / tau))        value curve by age; tau depends on the class:
//                                             normal 9, premium 10, budget (Dacia) 10,
//                                             Japanese 8, SUV 12 years
//   x (kW / median kW of the generation)^0.45 engine: stronger engines cost more
//   x (1 + min(1.5, age / 18)) for sporty engines (kW >= 1.3 x median): they keep their value
//   x e^(0.15 * e^(-age / 50)) for diesels    about +15 % when young, +9 % at 25 years
//   x e^(-(km - typicalKm) / 350000)          more / fewer km than typical lowers / raises it,
//                                             typicalKm = 260000 * (1 - e^(-age / 7)), as in real ads
//                                             (about 160k km at 6 years, 240k km at 15+ years)
//   x (1 + noise), noise ~ N(0, 0.10)          spread between individual cars
// Engines are drawn with weight 1, sporty ones with weight 0.25 (they are rarer in real ads).
// Calibration (December 2026): the curve parameters and the new prices of 20 families were
// fitted (mean absolute log error 0.21) on about 2460 hand-collected Slovenian used-car
// prices, 47 generations from 1997 to 2023. The raw sample is not part of the repository.
// Generations that differed by more than 10 % get their own factor (GENERATION_FACTOR).
// Families outside the sample use their list price scaled by the average of their class.
// The result is rounded to 50 EUR, at least 400 EUR. The app fits A5 on these points.
//
// The output depends only on the month (deterministic random seed), so re-running in the same
// month gives the same file. The GitHub workflow .github/workflows/refresh-prices.yml re-runs it
// every 3 months: cars get older, so the estimates move with time.
//
// Run:  node generate_listings.mjs [YYYY-MM]

import { readFile, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const LISTINGS_PER_MODEL = 40;

/// New price of the model family in EUR at the year-2000 price level.
const NEW_PRICE = {
  'Audi A3': 16300, 'Audi A4': 21600, 'Audi A6': 28400,
  'BMW Serija 1': 16800, 'BMW Serija 3': 20700, 'BMW Serija 5': 30100, 'BMW X3': 29200,
  'Citroën C3': 8200, 'Citroën C4': 11200, 'Citroën Berlingo': 10800,
  'Dacia Logan': 7700, 'Dacia Sandero': 8200, 'Dacia Duster': 10700,
  'Fiat Punto': 6900, 'Fiat Grande Punto': 7500, 'Fiat Panda': 6000, 'Fiat 500': 8200,
  'Ford Fiesta': 7800, 'Ford Focus': 9600, 'Ford Mondeo': 15000,
  'Honda Civic': 19600, 'Honda Jazz': 13900,
  'Hyundai i20': 9400, 'Hyundai i30': 12300, 'Hyundai Tucson': 14800,
  'Kia Ceed': 12200, 'Kia Rio': 8900, 'Kia Sportage': 14900,
  'Mazda 3': 19100, 'Mazda 6': 24800,
  'Mercedes-Benz Razred A': 15000, 'Mercedes-Benz Razred C': 22600, 'Mercedes-Benz Razred E': 30100,
  'Nissan Micra': 12400, 'Nissan Qashqai': 14200,
  'Opel Astra': 9600, 'Opel Corsa': 7500, 'Opel Vectra': 13800, 'Opel Insignia': 16300, 'Opel Zafira': 13200,
  'Peugeot 206': 6800, 'Peugeot 207': 8200, 'Peugeot 208': 8800, 'Peugeot 307': 10300, 'Peugeot 308': 11600,
  'Porsche Cayenne': 47000,
  'Renault Clio': 10000, 'Renault Mégane': 10300, 'Renault Scénic': 12000, 'Renault Kangoo': 9500,
  'Seat Ibiza': 10400, 'Seat Leon': 14600,
  'Škoda Fabia': 9700, 'Škoda Octavia': 15900, 'Škoda Superb': 21700,
  'Suzuki Swift': 11900, 'Suzuki Vitara': 14700,
  'Toyota Yaris': 16200, 'Toyota Corolla': 21700, 'Toyota Auris': 21700, 'Toyota RAV4': 20900,
  'Volvo V70': 20700, 'Volvo V40': 16300, 'Volvo XC60': 27100,
  'VW Golf': 17500, 'VW Passat': 19400, 'VW Polo': 10800, 'VW Touran': 19200, 'VW Tiguan': 18900, 'VW Caddy': 14200,
};

/// Generations whose real median differed from the family curve by more than 10 % in the
/// calibration sample (at least 8 prices; factor capped at 0.6 to 1.6). Popular old cars such as
/// the Golf IV and the E46 hold their value, some others are cheaper than their family.
const GENERATION_FACTOR = {
  'VW Golf IV': 1.27, 'VW Passat B6': 0.88, 'BMW Serija 3 (E46)': 1.59, 'Audi A4 (B6)': 0.65,
  'Škoda Octavia I': 0.83, 'Škoda Octavia II': 0.85, 'Škoda Fabia I': 0.69,
  'Renault Clio II': 0.6, 'Renault Mégane II': 0.62, 'Opel Astra H': 0.74, 'Hyundai i30 (I)': 0.81,
};

/// Years after which a car of the class has lost about 63 % of its value (curve time constant).
const TAU = { normal: 9, premium: 10, budget: 10, japanese: 8, suv: 12 };
const SUVS = new Set(['BMW X3', 'Dacia Duster', 'Hyundai Tucson', 'Kia Sportage', 'Nissan Qashqai',
  'Porsche Cayenne', 'Suzuki Vitara', 'Toyota RAV4', 'Volvo XC60', 'VW Tiguan']);

/// Weighted pick: sporty engines (kW >= 1.3 x median) are a quarter as likely as the others.
function pickEngine(engines, medianKw, u) {
  const w = engines.map((e) => (e[2] >= 1.3 * medianKw ? 0.25 : 1));
  let x = u * w.reduce((a, b) => a + b, 0);
  for (let i = 0; i < engines.length; i++) if ((x -= w[i]) < 0) return engines[i];
  return engines[engines.length - 1];
}

export function classOf(make, family) {
  if (SUVS.has(family)) return 'suv';
  if (['Audi', 'BMW', 'Mercedes-Benz', 'Porsche', 'Volvo'].includes(make)) return 'premium';
  if (make === 'Dacia') return 'budget';
  if (['Toyota', 'Honda', 'Mazda', 'Suzuki', 'Nissan'].includes(make)) return 'japanese';
  return 'normal';
}

/// "Golf IV" -> "Golf", "Serija 3 (E46)" -> "Serija 3", "Ibiza III (6L)" -> "Ibiza".
export function familyOf(make, model) {
  const base = model.replace(/\s*\(.*\)$/, '');
  if (NEW_PRICE[`${make} ${base}`]) return `${make} ${base}`;
  const stripped = base.replace(/\s+(I|II|III|IV|V|VI|VII|VIII|B\d|[A-Z])$/, '');
  if (NEW_PRICE[`${make} ${stripped}`]) return `${make} ${stripped}`;
  throw new Error(`No new price for ${make} ${model}`);
}

/// Same normalization as the app (valuation.dart): lower case, single spaces.
export const labelOf = (make, model) => `${make} ${model}`.trim().toLowerCase().replace(/\s+/g, ' ');

function rng(seedText) {
  let h = 2166136261;
  for (const c of seedText) h = Math.imul(h ^ c.charCodeAt(0), 16777619);
  return () => {
    h += 0x6d2b79f5;
    let t = h;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function normal(rand) {
  const u = Math.max(rand(), 1e-9);
  return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * rand());
}

const slug = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

export function generate(catalog, month) {
  const [nowYear, nowMonth] = month.split('-').map(Number);
  const now = nowYear + (nowMonth - 1) / 12;
  const out = [];
  for (const make of catalog.makes) {
    for (const g of make.models) {
      const family = familyOf(make.name, g.name);
      const tau = TAU[classOf(make.name, family)];
      const rand = rng(`${month}/${make.name}/${g.name}`);
      const kws = g.engines.map((e) => e[2]).sort((a, b) => a - b);
      const medianKw = kws[Math.floor(kws.length / 2)];
      const lastYear = Math.min(g.to ?? nowYear, nowYear);
      for (let i = 0; i < LISTINGS_PER_MODEL; i++) {
        const year = g.from + Math.floor(rand() * (lastYear - g.from + 1));
        const age = Math.max(0.3, now - (year + 0.5));
        const expectedKm = 260000 * (1 - Math.exp(-age / 7));
        const km = Math.max(1000, Math.round((expectedKm * Math.exp(0.3 * normal(rand))) / 1000) * 1000);
        const engine = pickEngine(g.engines, medianKw, rand());
        const [engineName, fuel, kw] = engine;
        const newPrice =
          NEW_PRICE[family] * (GENERATION_FACTOR[`${make.name} ${g.name}`] ?? 1) * 1.025 ** (year - 2000);
        const value =
          newPrice *
          (0.015 + 0.985 * Math.exp(-age / tau)) *
          (kw / medianKw) ** 0.45 *
          (kw >= 1.3 * medianKw ? 1 + Math.min(1.5, age / 18) : 1) *
          (fuel === 'D' ? Math.exp(0.15 * Math.exp(-age / 50)) : 1) *
          Math.exp(-(km - expectedKm) / 350000) *
          (1 + Math.max(-0.25, Math.min(0.25, 0.1 * normal(rand))));
        out.push({
          id: `g-${slug(make.name)}-${slug(g.name)}-${String(i + 1).padStart(2, '0')}`,
          make: make.name,
          model: g.name,
          label: labelOf(make.name, g.name),
          engine: engineName,
          kw,
          year,
          odometerKm: km,
          priceEur: Math.max(400, Math.round(value / 50) * 50),
          source: 'ocena',
          listedOn: month,
        });
      }
    }
  }
  return out;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const month = process.argv[2] ?? new Date().toISOString().slice(0, 7);
  if (!/^\d{4}-\d{2}$/.test(month)) throw new Error('Month must be YYYY-MM');
  const here = dirname(fileURLToPath(import.meta.url));
  const catalog = JSON.parse(await readFile(join(here, '..', 'app', 'assets', 'vehicle_catalog.json'), 'utf8'));
  const listings = generate(catalog, month);
  const file = join(here, '..', 'seed', 'market_listings.json');
  const note =
    'Ocenjeni tržni oglasi (niso pravi oglasi). Generira tools/generate_listings.mjs iz kataloga vozil ' +
    'z modelom amortizacije; osvežuje se vsake 3 mesece (.github/workflows/refresh-prices.yml).';
  await writeFile(file, JSON.stringify({ _comment: note, month, marketListings: listings }, null, 1) + '\n');
  console.log(`${listings.length} listings for ${month} -> seed/market_listings.json`);
}
