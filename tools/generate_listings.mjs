// Generates estimated market listings (marketListings) for every model generation in
// app/assets/vehicle_catalog.json and writes them to seed/market_listings.json.
//
// These are NOT real ads. Prices come from a simple depreciation model:
//   new price of the model family (EUR, year 2000 level, +2.5 % per year for later years)
//   x (0.005 + 0.995 * e^(-age / 10))         value curve by age
//   x (kW / median kW of the generation)^0.35 engine: stronger engines cost a bit more
//   x (1 + min(1.5, age / 18)) for sporty engines (kW >= 1.3 x median): they keep their value
//                                             (GTI, 1.8T, 150 hp TDI), more so the older the car
// No diesel bonus: in a hand-checked sample of Slovenian Golf IV listings (2026) a 1.9 TDI
// sold for about the same as a 1.4 petrol; the curve was calibrated on that sample.
//   x e^(-(km - typicalKm) / 600000)          more / fewer km than typical lowers / raises it,
//                                             typicalKm = 300000 * (1 - e^(-age / 15))
//   x (1 + noise), noise ~ N(0, 0.10)          spread between individual cars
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
  'Audi A3': 26000, 'Audi A4': 33000, 'Audi A6': 45000,
  'BMW Serija 1': 27000, 'BMW Serija 3': 35000, 'BMW Serija 5': 48000, 'BMW X3': 45000,
  'Citroën C3': 13000, 'Citroën C4': 18000, 'Citroën Berlingo': 17000,
  'Dacia Logan': 8500, 'Dacia Sandero': 8500, 'Dacia Duster': 13000,
  'Fiat Punto': 11000, 'Fiat Grande Punto': 12000, 'Fiat Panda': 9500, 'Fiat 500': 13000,
  'Ford Fiesta': 12500, 'Ford Focus': 18000, 'Ford Mondeo': 24000,
  'Honda Civic': 19000, 'Honda Jazz': 13500,
  'Hyundai i20': 12500, 'Hyundai i30': 16500, 'Hyundai Tucson': 24000,
  'Kia Ceed': 16500, 'Kia Rio': 12000, 'Kia Sportage': 23000,
  'Mazda 3': 18500, 'Mazda 6': 24000,
  'Mercedes-Benz Razred A': 24000, 'Mercedes-Benz Razred C': 36000, 'Mercedes-Benz Razred E': 48000,
  'Nissan Micra': 12000, 'Nissan Qashqai': 22000,
  'Opel Astra': 17000, 'Opel Corsa': 12000, 'Opel Vectra': 22000, 'Opel Insignia': 26000, 'Opel Zafira': 21000,
  'Peugeot 206': 11500, 'Peugeot 207': 13000, 'Peugeot 208': 14000, 'Peugeot 307': 16500, 'Peugeot 308': 18500,
  'Renault Clio': 12000, 'Renault Mégane': 17000, 'Renault Scénic': 19000, 'Renault Kangoo': 15000,
  'Seat Ibiza': 12500, 'Seat Leon': 17500,
  'Škoda Fabia': 11500, 'Škoda Octavia': 18500, 'Škoda Superb': 26000,
  'Suzuki Swift': 11500, 'Suzuki Vitara': 19000,
  'Toyota Yaris': 12500, 'Toyota Corolla': 18000, 'Toyota Auris': 18000, 'Toyota RAV4': 27000,
  'Volvo V70': 33000, 'Volvo V40': 26000, 'Volvo XC60': 42000,
  'VW Golf': 19000, 'VW Passat': 26000, 'VW Polo': 13000, 'VW Touran': 23000, 'VW Tiguan': 28000, 'VW Caddy': 17000,
};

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
      const rand = rng(`${month}/${make.name}/${g.name}`);
      const kws = g.engines.map((e) => e[2]).sort((a, b) => a - b);
      const medianKw = kws[Math.floor(kws.length / 2)];
      const lastYear = Math.min(g.to ?? nowYear, nowYear);
      for (let i = 0; i < LISTINGS_PER_MODEL; i++) {
        const year = g.from + Math.floor(rand() * (lastYear - g.from + 1));
        const age = Math.max(0.3, now - (year + 0.5));
        const expectedKm = 300000 * (1 - Math.exp(-age / 15));
        const km = Math.max(1000, Math.round((expectedKm * Math.exp(0.3 * normal(rand))) / 1000) * 1000);
        const engine = g.engines[Math.floor(rand() * g.engines.length)];
        const [engineName, , kw] = engine;
        const newPrice = NEW_PRICE[family] * 1.025 ** (year - 2000);
        const value =
          newPrice *
          (0.005 + 0.995 * Math.exp(-age / 10)) *
          (kw / medianKw) ** 0.35 *
          (kw >= 1.3 * medianKw ? 1 + Math.min(1.5, age / 18) : 1) *
          Math.exp(-(km - expectedKm) / 600000) *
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
