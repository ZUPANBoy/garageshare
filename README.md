# GarageShare

Mobilna aplikacija (Android, Flutter) za ljudi, ki avto vzdržujejo sami: garaža z vozili, servisni dnevnik,
priporočilo, kaj zamenjati naslednje, iskanje in naročanje delov, ocena tržne vrednosti vozila v primerjavi z
vloženim denarjem ter rezervacija skupnostne delavnice.
Seminarska naloga pri predmetu Elektronsko in mobilno poslovanje (FRI, 2026/27).

Specifikacija: [docs/SPECIFIKACIJA.md](docs/SPECIFIKACIJA.md)

## Stanje funkcionalnosti

| Zgodba | Opis | MoSCoW | Stanje |
|---|---|---|---|
| US-01 | Prijava in registracija | Must | 🟡 |
| US-02 | Dodajanje vozila v garažo | Must | 🟡 |
| US-03 | Servisni dnevnik (tudi pretekli servisi) | Must | 🟡 |
| US-04 | Vodič po opravilu in seznam delov | Must | 🟡 |
| US-05 | Košarica in naročilo delov | Must | 🟡 |
| US-07 | Priporočilo, kaj zamenjati naslednje | Must | 🟡 |
| US-08 | Iskanje delov in primerjava ponudb | Must | 🟡 |
| US-09 | Ocena tržne vrednosti vozila | Must | 🟡 |
| US-10 | Vloženi denar in vrednost garaže | Must | 🟡 |
| US-06 | Rezervacija delavnice | Should | 🟡 |
| US-11 | Opomniki z obvestili | Should | 🟡 |
| US-12 | Zgodovina naročil in rezervacij | Should | 🟡 |

🟡 = scenariji uspejo v testih, preizkus na napravi še ni opravljen.

## Tehnologije
Flutter (Dart), Firebase Authentication, Cloud Firestore, `provider`, `shared_preferences`, `intl`.

## Zagon
```
git clone <povezava do repozitorija>
cd garageshare/app
flutter pub get
flutter run
```
Aplikacija uporablja Firebase projekt, nastavljen v `app/lib/firebase_options.dart` (javna odjemalska
konfiguracija, dostop varujejo `firestore.rules`). Demo podatke (katalog delov, opravila, delavnice, sintetični
tržni oglasi) naloži `tools/seed.mjs` (navodila v zgornjem delu datoteke).

## Testi
```
cd app && flutter analyze && flutter test        # unit testi in celotni tokovi aplikacije
cd tools && npm install && npm test              # varnostna pravila na Firebase emulatorju (Java 21+)
```

## Razvoj z lokalnimi emulatorji
```
firebase emulators:start --only auth,firestore --project demo-garageshare
cd tools && FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node seed.mjs
cd app && flutter run --dart-define=USE_EMULATOR=true
```

## Struktura
```
app/        Flutter aplikacija
docs/       SPECIFIKACIJA.md, slike skic zaslonov
seed/       demo podatki (katalog delov, opravila, delavnice, tržni oglasi)
tools/      skripta za nalaganje demo podatkov
firestore.rules   varnostna pravila baze
```

## Opomba o podatkih
Katalog, delavnice in tržni oglasi so izmišljeni (demo). Ocena vrednosti vozila je izračunana iz teh podatkov z
linearno regresijo in je namenjena prikazu delovanja, ne pravi tržni ceni.
