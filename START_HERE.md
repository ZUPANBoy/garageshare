# START HERE (delete this file before you submit)

Plan for building GarageShare with Claude Code. Do the steps in order.

## 0. Rules from the course that shape the plan
- Real mobile app (Flutter is fine). No PWA or web app.
- Grade: idea 10 %, spec + public repo 30 %, working app + defense 60 %.
- Defense window 14 Dec to 15 Jan, live or on Zoom. January slots fill fast. No defenses after the semester.
- Tech document is due by 23:59 the day before your defense. Repo link is mandatory.
- Lecturer's line: five working stories beat fifteen half-working ones.
  The spec has **9 Must** stories (US-01..05, 07..10) and 3 Should (booking, notifications, order history).
  Everything you listed is in, but booking is built after the Must stories, so it is the first thing to drop if time is short.

## 1. Check your machine (10 min)
```
flutter --version        # your samples use the `.fromSeed` dot shorthand, so you need a recent Flutter (Dart 3.10+)
flutter doctor           # Android toolchain must be green
node --version           # for Firebase CLI and the seed script
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
```
You need an Android emulator (Android Studio > Device Manager) or a phone with USB debugging.

## 2. Create the repo (5 min)
```
unzip garageshare-starter.zip && cd garageshare
git init -b main
gh repo create garageshare --public --source=. --remote=origin   # or create it on github.com
git add . && git commit -m "Add project spec draft and starter files" && git push -u origin main
```
Add the repo link to `docs/SPECIFIKACIJA.md` and your name and student ID in the header table.

## 3. Firebase project (10 min, in the browser)
1. console.firebase.google.com > new project (e.g. `garageshare-fri`). Do not reuse the `okvare` project.
2. Build > Authentication > Sign-in method > enable **Email/Password**.
3. Build > Firestore Database > Create database. Pick an EU location (e.g. `eur3` or `europe-west3`) and **production mode**.
   Do not use test mode: the repo is public and test mode leaves the database open.
4. In the repo root: `firebase init firestore` (keep `firestore.rules` as it is, do not overwrite it), then
   `firebase deploy --only firestore:rules`.

## 4. Create the Flutter app (5 min)
```
flutter create --org com.example --project-name garageshare --platforms android app
cd app
flutterfire configure            # choose your Firebase project, Android only; creates lib/firebase_options.dart
flutter pub add firebase_core firebase_auth cloud_firestore provider shared_preferences intl
flutter run                      # the default counter app should start
```
Set `minSdk` to 26 in `android/app/build.gradle(.kts)` (Firebase needs 23 or higher, the spec says 26).
Commit and push.

## 5. Start Claude Code
From the repo root run `claude`. It reads `CLAUDE.md` automatically. Use plan mode (Shift+Tab) for the first prompt of each story, check the plan, then let it implement.

### Build order and prompts
Paste one at a time. Test on the device between prompts and commit after each.

**P1: skeleton and US-01**
```
Read CLAUDE.md and docs/SPECIFIKACIJA.md. Plan story US-01: project skeleton in app/lib following the folder layout
in CLAUDE.md, Firebase init in main.dart, email/password sign-in and registration screen (S-01) with the Gherkin
scenarios, an auth gate, and a bottom-navigation shell (Domov, Garaža, Opravila, Deli, Več) with placeholder
screens and a sign-out button in Več. List the files you will create, then wait for my OK.
```

**P2: US-02 and US-03 (garage, vehicles, service log)**
```
Implement US-02 and US-03 exactly as in the spec: models, repositories, view models, screens S-03 to S-06,
validation messages from the Gherkin scenarios. Optional purchase price on the vehicle. Past services must be
possible and must not lower the vehicle odometer. Selected vehicle is stored in SharedPreferences. Firestore offline
persistence must keep working (US-03 offline scenario). Add unit tests for the validation logic. Update the
traceability table and commit.
```

**P3: seed data (needed for everything that follows)**
```
Write tools/seed.mjs (Node, firebase-admin) that loads seed/katalog.json into the collections tasks, parts,
suppliers, workshops and marketListings, using the document ids from the file. The service account key path comes
from the env var GOOGLE_APPLICATION_CREDENTIALS and must never be committed. Add short run instructions at the top
of the script.
```
Then in the Firebase console: Project settings > Service accounts > generate a key, save it **outside the repo**, run
`GOOGLE_APPLICATION_CREDENTIALS=/path/key.json node tools/seed.mjs` (after `npm i firebase-admin` in `tools/`).

**P4: US-07 recommendations (the "what to change next" feature) and US-04 guide**
```
Implement algorithm A1 in logic/service_due.dart with unit tests (include both spec examples: 600 km left = KMALU,
14 months with a 12-month interval = ZAMUDA, and tasks without records = NI_PODATKOV sorted last). Then screens
S-07 and S-08: tasks compatible with the selected vehicle sorted by urgency with the reason text, "Dodaj zadnji
servis" button that opens S-06 with the task preselected, and the guide (steps, tools, compatible parts with offers).
Show the top 3 on Domov (S-02). Cover the Gherkin scenarios of US-07 and US-04.
```

**P5: US-08 part search**
```
Implement algorithm A6 in logic/part_search.dart with unit tests (diacritics and case insensitive, compatibility
switch, sorted by price, no results). Then screen S-16 with search field, "Samo za moje vozilo" switch and offers from
several suppliers with delivery days. Load the catalog once and keep it cached; filter in memory. Cover US-08.
```

**P6: US-05 cart and order**
```
Implement US-05: local cart in SharedPreferences, screens S-09, S-10, S-13, VAT per algorithm A3 in logic/vat.dart
with unit tests, order creation that satisfies firestore.rules (status placed, vehicleId, items). Orders are queried
with where userId == uid. "V košarico" works from S-08 and S-16. Cover all three scenarios.
```

**P7: US-09 and US-10 (market value, money invested, garage totals)**
```
Implement algorithm A5 in logic/valuation.dart (ordinary least squares on year and km/1000, at least 6 listings,
sigma range, singular matrix handling) with unit tests including the exact-linear example from the spec, and A4 in
logic/investment.dart with the spec examples. Then screen S-17, the totals on S-03 and the summary on S-02.
The value is always labelled "Ocena" with the listing count and data month. Cover US-09 and US-10.
```

**P8: rules check**
```
Set up the Firebase Local Emulator Suite for Firestore and write rules tests for firestore.rules
(own data allowed, other user's data denied, catalog and marketListings not writable, order must have status placed,
second booking of the same slot denied). Run them and fix the rules if needed.
```

**P9 (Should): US-06 workshop booking**
```
Implement US-06: screens S-11, S-12, S-14. Slot ids and the Firestore transaction exactly as algorithm A2, with
logic/slot_id.dart unit-tested. Show occupied slots live with snapshots. Cancel deletes the booking document.
```

**P10 (Should): US-11 and US-12**
```
Add local notifications for tasks that become KMALU or ZAMUDA, asking for the permission only when the user turns
reminders on in S-15, and keep working when it is denied. Then order and booking history with live status updates (US-12).
```

**P11: spec sync (do this before the end)**
```
Compare docs/SPECIFIKACIJA.md with the real code and Firestore rules. List every difference, then fix the document
(not the code) unless the code is wrong. Update screens, fields, states, algorithms and the traceability table.
Do not invent features.
```

## 6. Suggested timeline (today is Fri 4 Dec; kolokvij 1 is 7 to 11 Dec)
| When | Goal |
|---|---|
| Fri 4 to Sun 6 Dec | Steps 1 to 4 and P1 (login works on the device) |
| 7 to 11 Dec | Kolokvij 1 first. At most P2 in the evenings. |
| 12 to 20 Dec | P3 to P7 (all Must stories working), sketches into `docs/img/` |
| 21 Dec to 3 Jan | P8 to P10, P11, finish spec, record a 2-minute screen recording as a backup for the defense |
| ~4 to 9 Jan | Defense, before kolokvij 2 (11 to 15 Jan). Book a slot as soon as sign-up is open. |

This is a lot for three weeks next to other courses. If it slips, cut in this order: US-11, US-12, US-06. Then update the
spec table and README so they say what is really built. Use a 20-minute consultation once the first Must stories work
or you are unsure about the spec.

## 7. About the market value
There is no free source of live Slovenian listings that is legal to scrape, and commercial valuation APIs are paid
(for example AutoUncle's B2B API, or listings on API marketplaces with trial plans). So the kit works like this:
`marketListings` holds a few dozen **synthetic demo listings** (VW Golf IV and BMW 320d) and the app fits a regression on them.
That is a real, explainable "based on the market" calculation, but the numbers are demo numbers. Say so at the defense.
Later you can replace the seed with real listings you collect by hand, or an API.
To value a different car in the demo, add listings for that make and model (at least 6) to `seed/katalog.json`,
with the same spelling of make and model as in the vehicle form.

## 8. Defense tips
- Prepare demo data: two vehicles (Golf IV and 320d), a few service records (some old ones so recommendations show Zamuda and Kmalu), one order, one booking.
- Show the live status change: change `status` of an order in the Firebase console and let the app update by itself.
- Be ready to explain the rules file, the valuation regression (A5), the booking transaction (A2) and the offline behaviour (NFR-02).

## 9. Submission checklist
- [ ] Public repo with README, `docs/SPECIFIKACIJA.md`, `firestore.rules`, app code, no secrets
- [ ] Spec matches the app (traceability table all ✅ or honestly marked)
- [ ] Spec exported to PDF (open it on GitHub and print to PDF so Mermaid diagrams render) and uploaded by 23:59 the day before the defense, with the repo link
- [ ] `START_HERE.md` deleted
- [ ] Defense slot booked
