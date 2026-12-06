# GarageShare: project guide for Claude Code

University seminar project (FRI, course "Elektronsko in mobilno poslovanje", 2026/27).
Grading: idea 10 %, functional spec + repo 30 %, working app + live defense 60 %.
Defenses run 14 Dec 2026 to 15 Jan 2027. There are no defenses after the semester.

## What the app is
GarageShare is an Android app for people who repair their own car. The user has a "garage" (all their vehicles).
Per vehicle they keep a service log (including past services), get a recommendation of what to change next,
search and order parts (simulated checkout, no real payment), see an estimated market value of the car next to the
money invested in it (purchase price + service costs + orders), and can book a slot in a community workshop.
The e-business link: parts shop (search, offers from several suppliers, cart, order lifecycle), booking system,
valuation from market data.

Source of truth for scope and behaviour: `docs/SPECIFIKACIJA.md`
(user stories US-xx with MoSCoW, Gherkin scenarios, data model, algorithms A1-A6, diagrams).
The defense checks the app against that document, so **they must always match**.

## Hard constraints
- A real mobile app: Flutter (Dart), Android only. No PWA, no web-only app, no Flutter web target.
- Backend is Firebase only: Authentication (email/password) and Cloud Firestore. No own server.
- Market value uses the `marketListings` collection (estimates from tools/generate_listings.mjs) and our own regression (algorithm A5).
  Do not scrape websites and do not add a paid valuation API.
- Public GitHub repo. Never commit secrets: service-account JSON, keystores, `key.properties`, `.env`.
  (`app/lib/firebase_options.dart` and `google-services.json` are public client config and may be committed;
  protection comes from `firestore.rules`.)
- UI text: English by default, Slovenian selectable in S-15 ("Language" / "Jezik"). Every UI string goes through
  `tr('slovensko', 'English')` from `lib/l10n/lang.dart`. Catalog documents keep Slovenian texts in the root and
  English ones in an `en` map. Code identifiers, Firestore collection and field names are in English.
- Spec text is Slovenian; Gherkin keywords (Given/When/Then) stay English.

## Scope discipline
- MoSCoW in the spec: Must = US-01..05, 07..10. Should = US-06 (booking), US-11, US-12. Could = US-14. Won't = US-13 (receipt photo: no Firebase Storage).
- Build all Must stories end to end before any Should/Could.
- Do not add features that are not in the spec. If you think something is needed, propose it and update the spec first.
- "Won't" items in the spec stay out (real payments, merchant APIs, scraping, vendor app, iOS).
- One user story at a time, as a vertical slice: UI + view model + repository + rules + tests.

## Architecture (see spec section 5)
`UI (screens/widgets)` → `ViewModel (ChangeNotifier via provider)` → `Repository` → `Firestore / Auth / SharedPreferences`.

```
app/lib/
  main.dart
  firebase_options.dart
  models/         plain Dart classes with fromMap/toMap
  repositories/   all Firestore/Auth access lives here, nowhere else
  viewmodels/     ChangeNotifier classes, no Flutter widgets inside
  screens/        one file per screen S-xx from the spec
  widgets/        small reusable widgets
  logic/          pure functions, no Firebase/Flutter imports, all unit-tested:
                  service_due.dart (A1), slot_id.dart (A2), vat.dart (A3),
                  investment.dart (A4), valuation.dart (A5, least squares), part_search.dart (A6)
app/test/         unit tests for logic/, widget tests for key screens
```

Firestore layout (details in spec section 6):
`users/{uid}/vehicles/{vehicleId}/services/{serviceId}`, `tasks`, `parts`, `suppliers`, `workshops`,
`marketListings`, `orders`, `bookings/{workshopId}_{yyyyMMdd_HHmm}`.
- Parts: same `partNumber` from different suppliers = several offers for the same part. Tasks reference `partNumbers`.
- Compatibility: vehicle label is `"<make> <model>"`; part/task is compatible if `compatible` contains it or `"*"`.
- Part search runs on the cached catalog in memory (diacritic- and case-insensitive), not with Firestore queries.
- Queries on `orders` must include `where('userId', isEqualTo: uid)` or the rules will reject them.
- Orders carry `vehicleId` (needed for "invested" in A4). Cancelled orders are not counted.
- Booking must use a Firestore transaction and the deterministic document id (algorithm A2).
- Cart and selected vehicle are local only (SharedPreferences), not in Firestore.
- Vehicle odometer = max(current odometer, km of any service record); past services must not lower it.
  Editing a vehicle may lower it, but never below the highest km in its service log.

## Commands
```
cd app
flutter pub get
flutter analyze            # must be clean
flutter test               # must pass
flutter run                # emulator or USB phone
firebase deploy --only firestore:rules   # from repo root
```

## Definition of done for a story
1. Every Gherkin scenario of the story works on a device or emulator (or has a test).
2. `flutter analyze` is clean and `flutter test` passes.
3. Traceability table in spec section 9 updated (status ✅ and screen ids).
4. Any change in screens, fields, states, algorithms or rules is reflected in the spec.
5. Small commit with a clear message (e.g. `US-03: service log with offline sync`).

## Style
- Material 3, `ColorScheme.fromSeed`, tap targets at least 48x48 dp, `Semantics`/`tooltip` on icon buttons.
- Bottom navigation: Home, Garage, Tasks, Parts, More (sl: Domov, Garaža, Opravila, Deli, Več).
- Handle loading, empty and error states on every list screen (messages in both languages via `tr`).
- Market value is always labelled "Estimate" / "Ocena" and shows the number of listings and the data month.
- Money is `double` in EUR with 2 decimals shown via `intl` (`Lang.locale`: en_IE or sl_SI); catalog prices already include 22 % VAT.
- Keep widgets small; no business logic inside `build()`.
