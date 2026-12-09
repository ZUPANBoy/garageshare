// Generates estimated market listings (marketListings) for every model generation in
// app/assets/vehicle_catalog.json and writes them to seed/market_listings.json.
//
// These are NOT real ads. Prices come from a simple depreciation model:
//   new price of the model family (EUR, year 2000 level, +2.5 % per year for later years)
//   x generation factor (default 1)
//   x (floor + (1 - floor) * e^(-age / tau))  value curve by age; tau and floor depend on the
//                                             class (CLASSES): normal 9 years, premium 10,
//                                             budget 10, Japanese 8, SUV 12, utility (vans,
//                                             pick-ups) 14, all with floor 0.015; sports cars
//                                             7 with floor 0.3 and exotics 8 with floor 0.5
//                                             (they keep a large part of their price)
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
// Families outside the sample (tools/price_data.json) have a typical list price of today (EUR,
// estimated by hand) x the brand's retention factor / 1.025^25 (back to the year-2000 level).
// x (25000 / list)^0.6 for list prices below 25000 EUR (small cars keep more of their price).
// Retention factors (about 0.75 to 1.6) were set by comparing typical used prices of about 140
// models across all brands with the estimate; most brands are near 1.
// Classic cars (production ended long ago, price_data.json "classics") do not depreciate any
// more: their price is a fixed collector value x engine factor x noise, km do not matter.
// Estimates per generation depend on how common the brand is (price_data.json "listings":
// 14, 8 or 6), so the whole file stays within the Firestore free quota of one upload.
// The result is rounded to 50 EUR, at least 400 EUR. The app fits A5 on these points.
//
// Market trend: x priceFactor = latest Slovenian HICP index for second-hand cars (Eurostat, read
// from the free ECB Data Portal API) / the index at calibration (price_data.json "marketIndex"),
// limited to 0.7 .. 1.3. When the index cannot be read the factor is 1.
//
// The output depends only on the month and the factor (deterministic random seed), so re-running
// in the same month gives the same file. The GitHub workflow .github/workflows/refresh-prices.yml re-runs it
// every 3 months: cars get older, so the estimates move with time.
//
// Run:  node generate_listings.mjs [YYYY-MM]

import { readFile, writeFile } from 'node:fs/promises';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

/// Brands (retention, class, listings per generation), family list prices, classic values.
const PRICE_DATA = JSON.parse(readFileSync(new URL('./price_data.json', import.meta.url), 'utf8'));

/// New price (EUR, year-2000 level) of the 20 families fitted on real Slovenian prices.
const NEW_PRICE = {
  'Audi A4': 21600, 'BMW Serija 3': 20700, 'Dacia Sandero': 8200, 'Dacia Duster': 10700,
  'Ford Focus': 9600, 'Hyundai i20': 9400, 'Hyundai i30': 12300, 'Hyundai Tucson': 14800,
  'Mercedes-Benz Razred C': 22600, 'Opel Astra': 9600, 'Peugeot 206': 6800,
  'Porsche Cayenne': 47000, 'Renault Clio': 10000, 'Renault Mégane': 10300, 'Škoda Fabia': 9700,
  'Škoda Octavia': 15900, 'Toyota Yaris': 16200, 'VW Golf': 17500, 'VW Passat': 19400,
  'VW Tiguan': 18900,
};

/// Generations whose real median differed from the family curve by more than 10 % in the
/// calibration sample (at least 8 prices; factor capped at 0.6 to 1.6). Popular old cars such as
/// the Golf IV and the E46 hold their value, some others are cheaper than their family.
const GENERATION_FACTOR = {
  'VW Golf IV': 1.27, 'VW Passat B6': 0.88, 'BMW Serija 3 (E46)': 1.59, 'Audi A4 (B6)': 0.65,
  'Škoda Octavia I': 0.83, 'Škoda Octavia II': 0.85, 'Škoda Fabia I': 0.69,
  'Renault Clio II': 0.6, 'Renault Mégane II': 0.62, 'Opel Astra H': 0.74, 'Hyundai i30 (I)': 0.81,
};

/// Value curve per class: tau = years after which the car has lost about 63 % of what it can
/// lose, floor = share of the new price that it keeps for good.
const CLASSES = {
  normal: { tau: 9, floor: 0.015 }, premium: { tau: 10, floor: 0.015 },
  budget: { tau: 10, floor: 0.015 }, japanese: { tau: 8, floor: 0.015 },
  suv: { tau: 12, floor: 0.015 }, utility: { tau: 14, floor: 0.015 },
  sports: { tau: 7, floor: 0.3 }, exotic: { tau: 8, floor: 0.5 },
};
/// Calibrated families (NEW_PRICE) that are SUVs.
const SUVS = new Set(['Dacia Duster', 'Hyundai Tucson', 'Porsche Cayenne', 'VW Tiguan']);

/// Weighted pick: sporty engines (kW >= 1.3 x median) are a quarter as likely as the others.
function pickEngine(engines, medianKw, u) {
  const w = engines.map((e) => (e[2] >= 1.3 * medianKw ? 0.25 : 1));
  let x = u * w.reduce((a, b) => a + b, 0);
  for (let i = 0; i < engines.length; i++) if ((x -= w[i]) < 0) return engines[i];
  return engines[engines.length - 1];
}

export function classOf(make, family) {
  return PRICE_DATA.families[family]?.class ?? (SUVS.has(family) ? 'suv' : PRICE_DATA.makes[make].class);
}

/// "Golf IV" -> "Golf", "Serija 3 (E46)" -> "Serija 3", "Ibiza III (6L)" -> "Ibiza".
export function familyOf(make, model) {
  const known = (f) => NEW_PRICE[f] || PRICE_DATA.families[f];
  const base = model.replace(/\s*\(.*\)$/, '');
  if (known(`${make} ${base}`)) return `${make} ${base}`;
  const stripped = base.replace(/\s+(I|II|III|IV|V|VI|VII|VIII|B\d|[A-Z])$/, '');
  if (known(`${make} ${stripped}`)) return `${make} ${stripped}`;
  throw new Error(`No new price for ${make} ${model}`);
}

/// How a generation is priced: a fixed classic value, or a family new price (year-2000 level).
export function pricingOf(make, model) {
  const classic = PRICE_DATA.classics[`${make} ${model}`];
  if (classic) return { classic };
  const family = familyOf(make, model);
  const list = PRICE_DATA.families[family]?.list;
  // Small cars keep a larger share of their (low) list price: (25000 / list)^0.6 below 25000 EUR.
  const newPrice = NEW_PRICE[family] ??
    (list * PRICE_DATA.makes[make].retention * Math.max(1, (25000 / list) ** 0.6)) / 1.025 ** 25;
  const factor = GENERATION_FACTOR[`${make} ${model}`] ?? PRICE_DATA.generationFactors[`${make} ${model}`] ?? 1;
  return { family, newPrice: newPrice * factor, curve: CLASSES[classOf(make, family)] };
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

/// [perGeneration] overrides the number of listings per generation (tests use a large sample).
/// [priceFactor] scales every price (market trend since calibration, see marketFactor).
export function generate(catalog, month, perGeneration, priceFactor = 1) {
  const [nowYear, nowMonth] = month.split('-').map(Number);
  const now = nowYear + (nowMonth - 1) / 12;
  const out = [];
  for (const make of catalog.makes) {
    for (const g of make.models) {
      const pricing = pricingOf(make.name, g.name);
      const count = perGeneration ?? PRICE_DATA.makes[make.name].listings;
      const rand = rng(`${month}/${make.name}/${g.name}`);
      const kws = g.engines.map((e) => e[2]).sort((a, b) => a - b);
      const medianKw = kws[Math.floor(kws.length / 2)];
      const lastYear = Math.min(g.to ?? nowYear, nowYear);
      for (let i = 0; i < count; i++) {
        const year = g.from + Math.floor(rand() * (lastYear - g.from + 1));
        const age = Math.max(0.3, now - (year + 0.5));
        const expectedKm = pricing.classic ? 100000 : 260000 * (1 - Math.exp(-age / 7));
        const km = Math.max(1000, Math.round((expectedKm * Math.exp(0.3 * normal(rand))) / 1000) * 1000);
        const engine = pickEngine(g.engines, medianKw, rand());
        const [engineName, fuel, kw] = engine;
        const noise = 1 + Math.max(-0.25, Math.min(0.25, 0.1 * normal(rand)));
        const value = pricing.classic
          ? pricing.classic * (kw / medianKw) ** 0.45 * noise
          : pricing.newPrice *
            1.025 ** (year - 2000) *
            (pricing.curve.floor + (1 - pricing.curve.floor) * Math.exp(-age / pricing.curve.tau)) *
            (kw / medianKw) ** 0.45 *
            (kw >= 1.3 * medianKw ? 1 + Math.min(1.5, age / 18) : 1) *
            (fuel === 'D' ? Math.exp(0.15 * Math.exp(-age / 50)) : 1) *
            Math.exp(-(km - expectedKm) / 350000) *
            noise;
        const price = value * priceFactor;
        out.push({
          id: `g-${slug(make.name)}-${slug(g.name)}-${String(i + 1).padStart(2, '0')}`,
          make: make.name,
          model: g.name,
          label: labelOf(make.name, g.name),
          engine: engineName,
          kw,
          year,
          odometerKm: km,
          priceEur: Math.max(400, Math.round(price / (price >= 100000 ? 500 : 50)) * (price >= 100000 ? 500 : 50)),
          source: 'ocena',
          listedOn: month,
        });
      }
    }
  }
  return out;
}

/// Latest index / index at calibration, limited to 0.7 .. 1.3. [csv] is the ECB csvdata answer.
export function marketFactor(csv, reference = PRICE_DATA.marketIndex) {
  const [header, ...rows] = csv.trim().split('\n').map((l) => l.split(','));
  const at = (name) => header.indexOf(name);
  const last = rows.map((r) => ({ month: r[at('TIME_PERIOD')], value: Number(r[at('OBS_VALUE')]) }))
    .filter((r) => r.value > 0)
    .sort((a, b) => a.month.localeCompare(b.month))
    .at(-1);
  if (!last) throw new Error('no index values');
  return { ...last, factor: Math.min(1.3, Math.max(0.7, last.value / reference.value)) };
}

async function readMarketIndex() {
  try {
    const res = await fetch(`${PRICE_DATA.marketIndex.url}&startPeriod=${PRICE_DATA.marketIndex.month}`);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return marketFactor(await res.text());
  } catch (e) {
    console.warn(`Market index not available (${e.message}), prices are not adjusted.`);
    return { month: null, value: null, factor: 1 };
  }
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const month = process.argv[2] ?? new Date().toISOString().slice(0, 7);
  if (!/^\d{4}-\d{2}$/.test(month)) throw new Error('Month must be YYYY-MM');
  const here = dirname(fileURLToPath(import.meta.url));
  const catalog = JSON.parse(await readFile(join(here, '..', 'app', 'assets', 'vehicle_catalog.json'), 'utf8'));
  const index = await readMarketIndex();
  const listings = generate(catalog, month, undefined, index.factor);
  const file = join(here, '..', 'seed', 'market_listings.json');
  const note =
    'Ocenjeni tržni oglasi (niso pravi oglasi). Generira tools/generate_listings.mjs iz kataloga vozil ' +
    'z modelom amortizacije; osvežuje se vsake 3 mesece (.github/workflows/refresh-prices.yml).';
  await writeFile(file, JSON.stringify({ _comment: note, month, marketIndex: index, marketListings: listings }, null, 1) + '\n');
  console.log(`${listings.length} listings for ${month} (market index ${index.month ?? '-'}: x${index.factor.toFixed(3)}) -> seed/market_listings.json`);
}
