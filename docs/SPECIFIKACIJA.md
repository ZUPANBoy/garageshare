# GarageShare: funkcionalna specifikacija

| | |
|---|---|
| Predmet | Elektronsko in mobilno poslovanje, FRI 2026/27 |
| Avtor(ji) | Aljaž Zupan, 63240364 |
| Različica | 0.2 (osnutek) |
| Repozitorij | https://github.com/ZUPANBoy/garageshare |
| Platforma | Android (Flutter, Dart) |
| Zaledje | Firebase Authentication, Cloud Firestore |

> **TODO (pred oddajo odstrani):** osnutek sledi zgradbi z 2. vaj (9 poglavij). Primerjaj ga z uradno predlogo iz e-učilnice in po potrebi uskladi naslove poglavij. Vsebino sproti usklajuj z aplikacijo: na zagovoru se preverja, kaj aplikacija res zna.

---

## 1. Uvod

### 1.1 Namen
GarageShare je mobilna aplikacija za ljudi, ki avto vzdržujejo in popravljajo sami. Uporabnik ima v aplikaciji svojo »garažo« z vozili. Za vsako vozilo vodi servisni dnevnik, vnese tudi pretekle servise in dobi priporočilo, kaj je smiselno zamenjati naslednje. Aplikacija ocenjuje tržno vrednost vozila na podlagi tržnih oglasov in jo primerja z denarjem, ki je bil vanj vložen (nakup, servisi, naročeni deli). Dele uporabnik poišče in naroči prek aplikacije, za zahtevnejša dela pa rezervira termin v skupnostni delavnici.

### 1.2 Vloge
| Vloga | Opis |
|---|---|
| Uporabnik | Prijavljen lastnik vozil. Edina vloga v aplikaciji. |
| Skrbnik | Ni vloga v aplikaciji. Katalog, tržne oglase in stanja naročil ureja prek Firebase konzole oziroma skripte `tools/seed.mjs`. |

### 1.3 Obseg
**V obsegu:** prijava, garaža z več vozili, servisni dnevnik (tudi pretekli servisi), priporočilo naslednjega servisa, iskanje delov, katalog opravil z vodiči, košarica in naročilo (simulirano plačilo), ocena tržne vrednosti vozila, vloženi denar in vrednost garaže, rezervacija terminov v delavnici, opomniki.

**Izven obsega (Won't):**
- pravo spletno plačevanje in povezave z API-ji pravih trgovcev (naročilo je zapis v bazi, plačilo je simulirano),
- samodejno zajemanje oglasov s spletnih strani ali plačljiv zunanji API za vrednotenje (tržni oglasi so podatki v zbirki `marketListings`),
- aplikacija ali vmesnik za ponudnike (trgovce, delavnice),
- fotografija računa pri servisnem zapisu (US-13): brez Firebase Storage bi morala slika v dokument Firestore, ki je omejen na 1 MB,
- iOS različica, spletna različica,
- zaloga in samodejno zmanjševanje zaloge, vračila.

### 1.4 Povezava s predmetom
Aplikacija je primer elektronskega poslovanja: spletna prodaja delov (iskanje, primerjava ponudb več dobaviteljev, košarica, naročilo s stanji), rezervacijski sistem (termini, preprečevanje dvojnih rezervacij), vrednotenje blaga na podlagi tržnih podatkov, digitalno povezovanje ponudnikov (dobavitelji, delavnice) z uporabniki in obdelava osebnih ter finančnih podatkov (GDPR).

---

## 2. Uporabniške zgodbe

| ID | Zgodba | MoSCoW |
|---|---|---|
| US-01 | Kot uporabnik se želim registrirati in prijaviti z e-naslovom, da so moji podatki shranjeni in dostopni na vsaki napravi. | Must |
| US-02 | Kot uporabnik želim dodati svoje vozilo (tudi nakupno ceno) z izbiro znamke, modela in motorja s seznama ter ga pozneje urediti ali izbrisati, da aplikacija ve, za kateri avto vodim dnevnik, iščem dele in računam vrednost. | Must |
| US-03 | Kot uporabnik želim v dnevnik zapisati opravljen servis, tudi pretekli (datum, kilometri, strošek), ter zapis popraviti ali izbrisati, da imam točen pregled nad vzdrževanjem. | Must |
| US-04 | Kot uporabnik želim za opravilo (servis, občasno popravilo, npr. svečke ali akumulator, ali projekt za udobje in videz, npr. zvočniki, radio, sedeži) videti korake, orodje in združljive dele, da vem, kaj potrebujem, preden začnem. | Must |
| US-05 | Kot uporabnik želim dele dati v košarico in oddati naročilo za izbrano vozilo, da mi jih ni treba iskati po več trgovinah. | Must |
| US-06 | Kot uporabnik želim rezervirati termin v skupnostni delavnici, da imam za zahtevnejše delo dvigalo in orodje. | Should |
| US-07 | Kot uporabnik želim, da mi aplikacija na podlagi zadnjih servisov predlaga, kaj naj zamenjam naslednje, da se odločim, kaj je nujno. | Must |
| US-08 | Kot uporabnik želim iskati dele in jih filtrirati po kategoriji in združljivosti z mojim vozilom, da hitro najdem pravi del po najboljši ceni. | Must |
| US-09 | Kot uporabnik želim videti ocenjeno tržno vrednost svojega vozila, da vem, koliko je vredno. | Must |
| US-10 | Kot uporabnik želim videti, koliko denarja sem vložil v vozilo in kakšna je skupna vrednost moje garaže, da vem, ali se mi vzdrževanje izplača. | Must |
| US-11 | Kot uporabnik želim obvestilo, ko se bliža naslednji servis, da ga ne pozabim. | Should |
| US-12 | Kot uporabnik želim videti zgodovino in stanje svojih naročil in rezervacij ter preklicati naročilo, ki še ni potrjeno, da vem, kaj je že na poti. | Should |
| US-13 | Kot uporabnik želim zapisu servisa dodati fotografijo računa, da imam dokaz o vzdrževanju. | Won't (glej 1.3) |
| US-14 | Kot uporabnik želim oceniti delavnico, da lahko drugi izberejo boljšo. | Could |

Stanja naročila v bazi (angleško) in v aplikaciji (slovensko / angleško): `placed` = oddano / placed, `confirmed` = potrjeno / confirmed, `shipped` = poslano / shipped, `delivered` = dostavljeno / delivered, `cancelled` = preklicano / cancelled.

Pojem »garaža« v aplikaciji pomeni vsa vozila, ki jih ima uporabnik.

### Sprejemni kriteriji (Given / When / Then)

#### US-01 Prijava
```gherkin
Scenario: uspešna registracija
  Given uporabnik je na zaslonu »Prijava«
  And vnese veljaven e-naslov in geslo z vsaj 8 znaki
  When tapne »Registracija«
  Then se ustvari račun
  And odpre se zaslon »Domov«

Scenario: neveljaven e-naslov
  Given uporabnik je na zaslonu »Prijava«
  And vnese »janez@« kot e-naslov
  When tapne »Registracija«
  Then račun se ne ustvari
  And izpiše se »Vnesite veljaven e-naslov«

Scenario: ni povezave
  Given naprava nima povezave z internetom
  When uporabnik tapne »Prijava«
  Then izpiše se »Ni povezave z internetom«
```

#### US-02 Vozilo
```gherkin
Scenario: dodajanje vozila
  Given uporabnik je na zaslonu »Novo vozilo«
  And vnese znamko »VW«, model »Golf IV«, letnik 2001, stanje 214000 km in nakupno ceno 1800 €
  When tapne »Shrani«
  Then vozilo se pojavi v »Garaži«
  And stanje kilometrov je 214000

Scenario: neveljavni podatki
  Given uporabnik je na zaslonu »Novo vozilo«
  And je polje »Model« prazno ali je letnik izven obsega 1930 do tekoče leto ali so kilometri ali cena negativni
  When tapne »Shrani«
  Then vozilo se ne shrani
  And ob polju se izpiše razlog napake

Scenario: izbira s seznama
  Given uporabnik je na zaslonu »Novo vozilo«
  When v polje »Znamka« vpiše »vw« in s seznama izbere »VW«
  And v polje »Model« vpiše »golf« in izbere »Golf IV« (1997–2003)
  And vpiše letnik 2001
  And v polje »Motor« vpiše »tdi« in izbere »1.9 TDI 66 kW (90 KM)« (dizel)
  Then se vozilo shrani z motorjem »1.9 TDI 66 kW (90 KM)«

Scenario: vozila ni na seznamu
  Given uporabnik je na zaslonu »Novo vozilo«
  When vpiše znamko in model, ki ju ni na seznamu (npr. »Lada«, »Niva«)
  Then se vozilo vseeno shrani s prosto vpisanim besedilom

Scenario: urejanje vozila
  Given ima vozilo v »Garaži« stanje 214000 km in nima vpisanega motorja
  When uporabnik tapne »Uredi«, izbere motor in tapne »Shrani«
  Then se motor shrani

Scenario: stanje km pod servisnim dnevnikom
  Given ima vozilo v servisnem dnevniku zapis z 214000 km
  When uporabnik tapne »Uredi« in vpiše stanje 200000 km
  Then se vozilo ne shrani
  And izpiše se »Stanje ne sme biti manjše od 214000 km«

Scenario: brisanje vozila
  Given ima uporabnik v »Garaži« vozilo »VW Golf IV« z dvema servisnima zapisoma
  When tapne »Izbriši« pri vozilu in potrdi »Izbriši vozilo?«
  Then vozila ni več v »Garaži«
  And izbrišejo se tudi njegovi servisni zapisi
  And vozilo se ne šteje več v skupno vrednost in skupaj vloženo
```
Stanje km je pri urejanju lahko manjše od trenutnega (npr. popravek tipkarske napake), ne pa manjše od najvišjega stanja v servisnem dnevniku vozila. Naročila izbrisanega vozila ostanejo v »Mojih naročilih« (so zapis nakupa), v vloženi denar pa se ne štejejo več, ker vozila ni.
Nakupna cena je neobvezna. Brez nje se v vloženi denar šteje 0 €.

Seznam znamk, modelov (generacij z leti izdelave) in motorjev (moč v kW in KM, gorivo) je ročno pripravljen katalog v aplikaciji (`app/assets/vehicle_catalog.json`): 109 znamk, ki se prodajajo v Sloveniji (od Abarth do Zeekr, vključno z redkimi in starodobnimi), in okoli 1300 generacij modelov. Seznam se med tipkanjem oži (male/velike črke in šumniki se ne upoštevajo). Ob izbiri druge znamke se model in motor počistita, ob izbiri drugega modela pa motor. Če letnik ni v letih izdelave izbrane generacije, se pod poljem izpiše opozorilo (npr. »Golf IV se je izdeloval 1997–2003«), shranjevanje pa ni blokirano.

#### US-03 Servisni dnevnik
```gherkin
Scenario: nov zapis
  Given vozilo ima 214000 km
  And uporabnik je na zaslonu »Nov zapis«
  When izbere opravilo »Menjava motornega olja«, vnese današnji datum, 214500 km in strošek 45,90 €
  And tapne »Shrani«
  Then zapis se pojavi v dnevniku
  And stanje kilometrov vozila je 214500

Scenario: vnos preteklega servisa
  Given vozilo ima 228000 km
  When uporabnik vnese zapis z datumom pred 14 meseci in 214500 km
  Then zapis se shrani v dnevnik
  And stanje kilometrov vozila ostane 228000

Scenario: datum v prihodnosti
  Given uporabnik je na zaslonu »Nov zapis«
  When vnese datum, ki je po današnjem
  And tapne »Shrani«
  Then zapis se ne shrani
  And izpiše se »Datum ne sme biti v prihodnosti«

Scenario: ni povezave
  Given naprava nima povezave z internetom
  When uporabnik shrani nov zapis
  Then zapis se takoj prikaže v dnevniku
  And po vzpostavitvi povezave se v 1 minuti sinhronizira s strežnikom

Scenario: popravek zapisa
  Given ima dnevnik zapis »Menjava motornega olja« s stroškom 45,90 €
  When uporabnik tapne zapis, spremeni strošek v 49,90 € in tapne »Shrani«
  Then je v dnevniku en zapis s stroškom 49,90 €
  And vloženi denar vozila se poveča za 4 €

Scenario: brisanje zapisa
  Given ima dnevnik zapis »Menjava motornega olja«
  When uporabnik tapne zapis, tapne »Izbriši« in potrdi »Izbriši zapis?«
  Then zapisa ni več v dnevniku
  And njegov strošek se ne šteje več v vloženi denar
```
Stanje kilometrov vozila je največ od trenutnega stanja in kilometrov v zapisu (tudi ob popravku zapisa). Popravek ali brisanje zapisa stanja vozila ne zmanjša samo; če je bil v zapisu tipkarska napaka (npr. 2140000 namesto 214000 km), uporabnik zapis popravi in nato stanje vozila zmanjša v »Uredi« (US-02).

#### US-04 Vodič po opravilu
```gherkin
Scenario: prikaz opravila
  Given uporabnik ima vozilo »VW Golf IV«
  When odpre opravilo »Menjava zavornih ploščic«
  Then vidi korake, potrebno orodje in seznam združljivih delov s ponudbami in cenami

Scenario: ni združljivih delov
  Given za izbrano opravilo ni delov, združljivih z vozilom
  When uporabnik odpre opravilo
  Then izpiše se »Za vaše vozilo ni združljivih delov«
  And gumb »V košarico« ni prikazan
```

Občasna popravila (`kind: other`, npr. svečke, akumulator, hladilna tekočina, žarnice, amortizerji) in projekti za udobje in videz (`kind: upgrade`) nimajo intervala, zato nimajo stanja (Zamuda, Kmalu ...), niso med priporočili na »Domov« in ne sprožijo opomnikov. V S-07 ima vsaka skupina eno kartico (»Drugo« oziroma »Udobje in videz«), ki odpre zaslon S-18 s spustnim seznamom opravil te skupine; pod izbranim opravilom so koraki, orodje in deli kot v S-08. Namesto »Dodaj zadnji servis« piše »Zapiši v servisni dnevnik« (strošek se tako šteje v vloženi denar).

```gherkin
Scenario: projekt za udobje in videz
  Given ima uporabnik v garaži »VW Golf IV«
  When odpre »Opravila«, tapne »Udobje in videz« in v spustnem seznamu izbere »Menjava zvočnikov«
  Then vidi korake, orodje in dele, med njimi »Adapterji za zvočnike, VW Golf IV (par)«
  And ne vidi stanja opravila
  And na »Domov« projekt ni med priporočili

Scenario: občasno popravilo
  Given ima uporabnik v garaži vozilo
  When odpre »Opravila«, tapne »Drugo« in v spustnem seznamu izbere »Menjava vžigalnih svečk«
  Then vidi korake, orodje in dele s ponudbami
```

#### US-05 Košarica in naročilo
```gherkin
Scenario: oddaja naročila
  Given košarica vsebuje 2 artikla
  And je izbrano vozilo in uporabnik je vnesel naslov dostave
  When tapne »Oddaj naročilo«
  Then se ustvari naročilo s stanjem »oddano«, povezano z izbranim vozilom
  And košarica se izprazni
  And prikaže se skupni znesek z vključenim 22 % DDV

Scenario: prazna košarica ali naslov
  Given je košarica prazna ali je polje »Naslov dostave« prazno
  When uporabnik poskuša oddati naročilo
  Then naročilo se ne odda
  And izpiše se razlog (»Košarica je prazna« oziroma »Naslov dostave je obvezen«)

Scenario: artikel ni na zalogi
  Given je artikel označen kot ni na zalogi
  When uporabnik odpre opravilo ali rezultate iskanja z njim
  Then ob artiklu piše »Ni na zalogi«
  And artikla ni mogoče dodati v košarico
```

#### US-06 Rezervacija delavnice (Should)
```gherkin
Scenario: uspešna rezervacija
  Given ima delavnica prost termin v soboto ob 10:00
  When uporabnik izbere termin in tapne »Rezerviraj«
  Then se rezervacija potrdi
  And termin je za druge uporabnike prikazan kot zaseden

Scenario: istočasna rezervacija istega termina
  Given dva uporabnika istočasno izbereta isti prosti termin
  When oba tapneta »Rezerviraj«
  Then uspe samo prvi
  And drugi dobi sporočilo »Termin je medtem že zaseden«

Scenario: termin v preteklosti
  Given je termin že minil
  When uporabnik odpre izbiro termina
  Then termina ni mogoče izbrati
```

#### US-07 Priporočilo, kaj zamenjati naslednje
```gherkin
Scenario: zamuda
  Given je zadnja menjava olja pred 14 meseci pri 214500 km
  And je interval opravila 15000 km ali 12 mesecev
  And ima vozilo 220000 km
  When uporabnik odpre »Domov«
  Then je »Menjava motornega olja« prva med priporočili s stanjem »Zamuda«
  And razlog pove, da je mesečni interval potekel pred 2 mesecema

Scenario: kmalu
  Given je zadnja menjava olja pri 214500 km, interval 15000 km, in ima vozilo 228900 km
  When uporabnik odpre »Domov«
  Then ob opravilu piše »Kmalu« in »še 600 km«

Scenario: ni podatkov o servisu
  Given za opravilo ni nobenega zapisa v dnevniku
  When uporabnik na »Domov« tapne »Pokaži vse«
  Then ob opravilu piše »Ni podatkov«
  And je opravilo uvrščeno za opravili s podatki
  When opravilo tapne
  Then je v podrobnostih gumb »Dodaj zadnji servis«

Scenario: povzetek na začetnem zaslonu
  Given ima vozilo več opravil v stanju »Zamuda« ali »Kmalu«
  When uporabnik odpre »Domov«
  Then vidi največ 3 najnujnejša opravila
  When tapne »Pokaži vse«
  Then vidi vsa opravila malega in velikega servisa s stanjem, urejena po nujnosti

Scenario: opravila brez stanja
  Given ima vozilo zamujeno menjavo olja
  When uporabnik odpre »Opravila«
  Then vidi »Menjava motornega olja« z intervalom »vsakih 15.000 km ali 12 mesecev«
  And pri opravilih ni stanja (Zamuda, Kmalu ...)
  And pod servisi sta kartici »Drugo« in »Udobje in videz«

Scenario: veliki servis glede na motor
  Given ima vozilo »VW Golf IV« brez vpisanega motorja
  When uporabnik odpre »Opravila«
  Then vidi razdelek »Mali servis« (olje, oljni filter, sprednje in zadnje zavore, kabinski in zračni filter, brisalci, zavorna tekočina)
  And namesto velikih servisov poziv »Vnesite motor vozila«
  When vozilu vpiše motor »1.9 TDI 81 kW (110 KM)«
  Then se v razdelku »Veliki servis« prikažeta »Menjava zobatega jermena« in »Menjava sklopke in dvomasnega vztrajnika«
```

#### US-08 Iskanje delov
```gherkin
Scenario: iskanje po besedilu
  Given katalog vsebuje »Sprednje zavorne ploščice (komplet)«
  And uporabnik je na zaslonu »Deli«
  When vpiše »ploscice«
  Then vidi artikle, katerih ime, oznaka ali kategorija vsebuje iskani niz
  And iskanje ne razlikuje velikih in malih črk ter šumnikov

Scenario: samo za moje vozilo
  Given je izbrano vozilo »VW Golf IV« in je stikalo »Samo za moje vozilo« vklopljeno
  When uporabnik išče »filter«
  Then so rezultati samo deli, združljivi s tem vozilom

Scenario: primerjava ponudb
  Given isti del ponujajo trije dobavitelji
  When uporabnik odpre rezultate
  Then vidi vse tri ponudbe s ceno in dobavnim rokom
  And so ponudbe razvrščene po ceni naraščajoče

Scenario: iskanje po kategoriji
  Given je uporabnik na zaslonu »Deli«
  When tapne kategorijo »Olja«
  Then vidi samo dele kategorije »Olja«
  And iskalni niz se upošteva znotraj izbrane kategorije
  When ponovno tapne »Olja«
  Then vidi dele vseh kategorij

Scenario: ni zadetkov
  Given noben del ne ustreza iskanju
  When uporabnik vpiše »xyz«
  Then izpiše se »Ni zadetkov za »xyz««
```

#### US-09 Tržna vrednost vozila
```gherkin
Scenario: ocena vrednosti
  Given vozilo je VW Golf IV, letnik 2001, 214000 km
  And je v tržnih podatkih vsaj 6 oglasov za »VW Golf IV«
  When uporabnik odpre »Vrednost vozila«
  Then vidi ocenjeno vrednost in razpon v €
  And vidi število uporabljenih oglasov in mesec podatkov
  And je vrednost označena kot »Ocena«

Scenario: premalo tržnih podatkov
  Given je v tržnih podatkih manj kot 6 oglasov za znamko in model vozila
  When uporabnik odpre »Vrednost vozila«
  Then izpiše se »Za to vozilo ni dovolj tržnih podatkov«
  And številka vrednosti ni prikazana

Scenario: sprememba kilometrov
  Given ima vozilo ocenjeno vrednost
  When uporabnik z novim servisnim zapisom poveča stanje kilometrov
  Then se ocena ob naslednjem odprtju preračuna z novimi kilometri

Scenario: ocena upošteva motor
  Given sta v garaži dva VW Golf IV, letnik 1999, 200000 km
  And ima prvo vozilo motor »1.4 16V 55 kW (75 KM)«, drugo pa »1.9 TDI 110 kW (150 KM)«
  And je v tržnih podatkih vsaj 7 oglasov s podobnim motorjem za vsako vozilo
  When uporabnik odpre »Vrednost vozila« za vsako vozilo
  Then je ocena prvega vozila nižja od ocene drugega
  And ocena uporablja samo oglase s podobnim motorjem (moč v ±30 %)
```

#### US-10 Vloženi denar in vrednost garaže
```gherkin
Scenario: vloženi denar za vozilo
  Given ima vozilo nakupno ceno 1800 €
  And dva servisna zapisa s stroškom 45,90 € in 120 €
  And oddano naročilo za to vozilo v vrednosti 48,40 €
  When uporabnik odpre »Vrednost vozila«
  Then je »Vloženo« 2014,30 €

Scenario: preklicano naročilo
  Given je naročilo za vozilo v stanju »preklicano«
  When se izračuna vloženi denar
  Then se znesek tega naročila ne šteje

Scenario: skupaj za garažo
  Given ima uporabnik dve vozili z ocenjenima vrednostma 2000 € in 3500 €
  And vloženim denarjem 2014,30 € in 5000 €
  When odpre »Garaža«
  Then je skupna vrednost 5500 €, skupaj vloženo 7014,30 € in razlika −1514,30 €

Scenario: vozilo brez ocene
  Given eno vozilo nima ocene vrednosti
  When uporabnik odpre »Garaža«
  Then se v skupno vrednost štejejo samo vozila z oceno
  And izpiše se »1 vozilo brez ocene«
```

#### US-11 Opomniki z obvestili (Should)
```gherkin
Scenario: uporabnik zavrne dovoljenje za obvestila
  Given uporabnik je zavrnil dovoljenje za obvestila
  When opravilo preide v stanje »Kmalu« ali »Zamuda«
  Then se opomnik prikaže samo v aplikaciji
  And aplikacija deluje normalno
```
Opomniki se preverijo ob vsaki spremembi vozil, zapisov ali kataloga, dokler aplikacija teče (ni opravila v ozadju). Za isto stanje opravila se opomni samo enkrat (A7). Ko je opomnik vklopljen in dovoljenje zavrnjeno, se opomnik prikaže na zaslonu »Domov«.

#### US-12 Zgodovina naročil in rezervacij (Should)
```gherkin
Scenario: pregled naročil
  Given je uporabnik oddal naročilo
  When odpre »Moja naročila«
  Then vidi naročilo s trenutnim stanjem
  And ko skrbnik spremeni stanje, se prikaz posodobi brez ročnega osveževanja

Scenario: preklic oddanega naročila
  Given ima uporabnik naročilo v stanju »oddano« za 37,80 €
  When v »Mojih naročilih« tapne »Prekliči« in potrdi »Prekliči naročilo?«
  Then naročilo je v stanju »preklicano«
  And njegov znesek se ne šteje več v vloženi denar vozila (A4)

Scenario: potrjenega naročila ni mogoče preklicati
  Given je naročilo v stanju »potrjeno«, »poslano« ali »dostavljeno«
  When uporabnik odpre »Moja naročila«
  Then pri naročilu ni gumba »Prekliči«
  And pravila Firestore zavrnejo spremembo stanja s strani uporabnika
```
Uporabnik lahko spremeni samo polje `status` lastnega naročila, in to samo iz `placed` v `cancelled`; vse ostale spremembe stanj naredi skrbnik.

#### US-14 Ocena delavnice (Could)
```gherkin
Scenario: ocena delavnice
  Given je uporabnik na zaslonu »Delavnice«
  When pri delavnici »Skupnostna delavnica (demo)« tapne »Oceni« in izbere 4 zvezdice
  Then pri delavnici piše povprečna ocena in število ocen (npr. »4,0 ★ (1 ocena)«)

Scenario: ponovna ocena
  Given je uporabnik delavnico že ocenil s 4 zvezdicami
  When jo oceni s 2 zvezdicama
  Then se šteje samo nova ocena (en uporabnik = ena ocena delavnice)

Scenario: delavnica brez ocen
  Given delavnice še nihče ni ocenil
  Then pri njej piše »Še ni ocen«
```
Ocena je celo število od 1 do 5 v dokumentu `workshopRatings/{workshopId}_{uid}`, zato ima vsak uporabnik za delavnico največ eno oceno, ki jo lahko spremeni. Povprečje se izračuna v aplikaciji iz vseh ocen (zbirka je majhna; aplikacija jo posluša od prvega odprtja zaslona »Delavnice«, zato se povprečje po oceni takoj posodobi). Pravila dovolijo pisati samo lastno oceno obstoječe delavnice, z `stars` med 1 in 5.

---

## 3. Nefunkcionalne zahteve

| ID | Kategorija (ISO/IEC 25010, MASVS) | Zahteva | Kako preverimo |
|---|---|---|---|
| NFR-01 | Učinkovitost | Seznam 100 servisnih zapisov se ob zagonu iz predpomnilnika prikaže v manj kot 1 s. | Ročna meritev (DevTools) na testni napravi |
| NFR-02 | Zanesljivost | Zapis, narejen brez povezave, se v 60 s po vzpostavitvi povezave sinhronizira. | Ročni test: način letala, zapis, izklop načina |
| NFR-03 | Varnost: STORAGE | V repozitoriju ni skrivnosti (service account, keystore). Geslo hrani samo Firebase Authentication. | Pregled repozitorija, `.gitignore` |
| NFR-04 | Varnost: AUTH | Uporabnik lahko bere in piše samo svoja vozila, zapise in naročila (`firestore.rules`). Nakupna cena je vidna samo lastniku. Cene v naročilu pošlje aplikacija; ker brez lastnega strežnika pravila ne morejo preračunati cen iz zbirke `parts`, jih skrbnik pred potrditvijo primerja s katalogom (pravi spletni trgovec bi jih preračunal na strežniku). | Preizkus pravil z Firebase emulatorjem |
| NFR-05 | Varnost: NETWORK | Ves promet poteka prek TLS, `usesCleartextTraffic` je izključen. Izjema je samo razvojna (debug) različica, ki sme prek HTTP do lokalnih Firebase emulatorjev na `10.0.2.2`. | Pregled `AndroidManifest.xml` in `src/debug/res/xml/network_security_config_debug.xml` |
| NFR-06 | Zasebnost: PRIVACY | Zbiramo samo e-naslov, podatke o vozilih (tudi nakupno ceno), servisne zapise, naslov dostave in rezervacije. Lokacije ne zbiramo. Baza je v EU regiji. | Pregled podatkovnega modela, nastavitev Firestore |
| NFR-07 | Uporabnost: dostopnost | Interaktivni elementi so večji od 48 × 48 dp, ikonski gumbi imajo opis za bralnik zaslona, kontrast besedila je vsaj 4,5 : 1. | Pregled s TalkBack, Flutter `meetsGuideline` testi |
| NFR-08 | Prenosljivost | Deluje na Androidu 8.0 (API 26) ali novejšem. | Preizkus na [naprava / emulator] |
| NFR-09 | Vzdrževanost | `flutter analyze` brez napak, vsi testi uspejo. | CI ali lokalni zagon |
| NFR-10 | Učinkovitost: iskanje | Iskanje in filtriranje med 500 deli traja manj kot 300 ms. | Unit test z generiranimi podatki |
| NFR-11 | Pravilnost: ocena vrednosti | Na sintetičnih podatkih z znano linearno zvezo (brez šuma) ocena odstopa za manj kot 1 %. Vrednost je vedno označena kot »Ocena« in ima prikazano število oglasov ter mesec podatkov. | Unit test algoritma A5, pregled zaslona S-17 |

### Osebni podatki in dovoljenja
| Podatek ali dovoljenje | Zakaj | Kdaj | Če uporabnik zavrne |
|---|---|---|---|
| E-naslov | prijava | ob registraciji | ni računa, aplikacija se ne uporablja |
| Nakupna cena vozila | izračun vloženega denarja | ob vnosu vozila, neobvezno | vloženo se računa brez nakupne cene |
| Naslov dostave | naročilo delov | ob oddaji naročila | naročila ni mogoče oddati |
| INTERNET | Firebase | stalno | delo brez povezave prek predpomnilnika (NFR-02) |
| Obvestila (POST_NOTIFICATIONS) | opomniki US-11 | šele ob vklopu opomnikov | opomniki samo v aplikaciji |

---

## 4. Uporabniški vmesnik

Skice zaslonov: `docs/img/` (TODO: dodaj skice ali posnetke zaslona, npr. Figma, Excalidraw ali fotografija skice na papirju).

Spodnja navigacija: **Domov**, **Garaža**, **Opravila**, **Deli**, **Več** (delavnice, naročila, rezervacije, profil).

Videz: svetla ali temna tema (Material 3, ista barva) ali sledenje nastavitvi telefona. Izbira v S-15 »Videz« se shrani lokalno na napravi.

Jezik: privzeto **angleščina**, v S-15 »Jezik« (»Language«) se lahko izbere **slovenščina**; izbira se shrani lokalno na napravi. Številke in datumi sledijo jeziku (`sl_SI`: 214.000 km, 45,90 €; `en_IE`: 214,000 km, €45.90). Besedila v scenarijih Gherkin v tem dokumentu so navedena v slovenščini, torej veljajo za izbrani jezik slovenščina; v angleščini se prikaže ustrezen prevod (npr. »Zamuda« = »Overdue«, »Kmalu« = »Soon«, »Ni podatkov« = »No data«).

### Tok zaslonov
```mermaid
flowchart TD
  P[S-01 Prijava] --> D[S-02 Domov]
  D --> G[S-03 Garaža]
  G --> NV[S-04 Novo vozilo]
  G --> VV[S-17 Vrednost vozila]
  D --> SD[S-05 Servisni dnevnik]
  SD --> NZ[S-06 Nov zapis]
  D --> O[S-07 Opravila]
  O --> PO[S-08 Podrobnosti opravila]
  O --> DR[S-18 Drugo / Udobje in videz]
  D --> PO
  O --> NZ
  PO --> K[S-09 Košarica]
  D --> DP[S-16 Iskanje delov]
  DP --> K
  K --> PN[S-10 Potrditev naročila]
  D --> VE[S-15 Več]
  VE --> DE[S-11 Delavnice]
  DE --> IT[S-12 Izbira termina]
  VE --> MN[S-13 Moja naročila]
  VE --> MR[S-14 Moje rezervacije]
```

### Zasloni
| ID | Zaslon | Glavni elementi | Pokriva |
|---|---|---|---|
| S-01 | Prijava | e-naslov, geslo, »Prijava«, »Registracija« | US-01 |
| S-02 | Domov | opomnik v aplikaciji (US-11), izbrano vozilo, stanje km, največ 3 priporočila s stanjem in razlogom, »Pokaži vse« (vsa opravila malega in velikega servisa s stanjem, urejena po nujnosti), vrednost in vloženo | US-01, US-07, US-09, US-10, US-11 |
| S-03 | Garaža | seznam vozil z oceno vrednosti in vloženim denarjem, skupna vrednost, skupaj vloženo, razlika, »Dodaj vozilo«, pri vozilu motor, »Uredi« in »Izbriši« (s potrditvijo) | US-02, US-10 |
| S-04 | Novo vozilo / Uredi vozilo | znamka, model in motor (neobvezno) s seznamom predlogov, ki se oži med tipkanjem (model z leti izdelave, motor s kW, KM in gorivom), letnik z opozorilom, km, nakupna cena (neobvezno), »Shrani« | US-02 |
| S-05 | Servisni dnevnik | seznam zapisov po datumu, skupni stroški; tap na zapis odpre S-06 za popravek | US-03 |
| S-06 | Nov zapis / Uredi zapis | opravilo, datum (tudi pretekli), km, strošek, opomba, »Shrani«; pri urejanju še »Izbriši« (s potrditvijo) | US-03 |
| S-07 | Opravila | razdelka »Mali servis« in »Veliki servis« (opravila za izbrano vozilo po abecedi, z intervalom, brez stanja; brez motorja poziv »Vnesite motor vozila«), kartici »Drugo« (občasna popravila) in »Udobje in videz« (projekti brez intervala), ki odpreta S-18 | US-04, US-07 |
| S-08 | Podrobnosti opravila | koraki, orodje, deli s ponudbami, »V košarico«, »Dodaj zadnji servis« | US-04, US-05, US-07 |
| S-18 | Drugo / Udobje in videz | spustni seznam opravil skupine, pod izbranim opravilom koraki, orodje, deli s ponudbami, »V košarico«, »Zapiši v servisni dnevnik« | US-04, US-05 |
| S-09 | Košarica | artikli, količine, skupaj z DDV, izbira vozila, »Naprej« | US-05 |
| S-10 | Potrditev naročila | naslov dostave, povzetek, »Oddaj naročilo« | US-05 |
| S-11 | Delavnice | seznam delavnic, cena na uro, orodje, povprečna ocena in število ocen, »Oceni« (1 do 5 zvezdic) | US-06, US-14 |
| S-12 | Izbira termina | izbira dneva (naslednjih 14 dni, samo odprti dnevi), termini s stanjem prosto, zasedeno, vaš termin, minilo (sprotno), »Rezerviraj« | US-06 |
| S-13 | Moja naročila | seznam naročil in stanja, »Prekliči« pri naročilih v stanju »oddano« (s potrditvijo) | US-05, US-12 |
| S-14 | Moje rezervacije | seznam rezervacij, »Prekliči« | US-06, US-12 |
| S-15 | Več | povezave na delavnice, naročila, rezervacije, vklop opomnikov, »Jezik« (English, Slovenščina), »Videz« (Sistem, Svetla, Temna), odjava | US-01, US-06, US-11, US-12 |
| S-16 | Iskanje delov | iskalno polje, kategorije (npr. Olja, Filtri, Tekočine, Zvok; tap izbere ali počisti), stikalo »Samo za moje vozilo«, razvrščanje po ceni, ponudbe z dobavnim rokom, »V košarico« | US-08, US-05 |
| S-17 | Vrednost vozila | ocena in razpon, število oglasov, mesec podatkov, vloženo, razlika, razčlenitev vloženega | US-09, US-10 |

Smernice: Material Design 3 (Android).

---

## 5. Arhitektura

### Raven 1: kontekst
```mermaid
flowchart LR
  U((Uporabnik)) --> A[GarageShare<br/>mobilna aplikacija]
  A --> F[Firebase<br/>Authentication in Firestore]
  S((Skrbnik)) -->|konzola, skripta| F
```

### Raven 2: kontejnerji
```mermaid
flowchart LR
  U((Uporabnik)) --> A[Aplikacija<br/>Flutter, Android]
  A -->|TLS| FA[Firebase Authentication]
  A -->|TLS| FS[(Cloud Firestore, EU)]
  A --> LC[(Lokalno: Firestore predpomnilnik,<br/>košarica in izbrano vozilo v SharedPreferences)]
  S((Skrbnik)) -->|Firebase konzola, seed skripta| FS
```

### Plasti aplikacije
```mermaid
flowchart TD
  UI[UI: screens in widgets] --> VM[ViewModel: ChangeNotifier, provider]
  VM --> R[Repository]
  R --> FS[(Firestore)]
  R --> FA[Firebase Auth]
  R --> SP[(SharedPreferences)]
  VM --> L[logic: service_due, part_search, valuation, investment, vat, slot_id]
```
Poslovna logika (`logic/`) so čiste funkcije brez Firebase in Flutter odvisnosti, zato jih pokrivajo unit testi.

### Odločitve
| Odločitev | Razlog |
|---|---|
| Flutter | Ena kodna baza, hiter razvoj z vročim nalaganjem, razvijalec pozna Dart iz vaj. |
| Firebase namesto lastnega strežnika | Avtentikacija, baza in predpomnilnik za delo brez povezave so že vgrajeni, manj kode za vzdrževanje. |
| provider + ChangeNotifier | Preprost vzorec ViewModel brez dodatne ceremonije. |
| Iskanje delov na napravi | Firestore nima iskanja po besedilu. Katalog je majhen in v predpomnilniku, zato se filtrira v pomnilniku (NFR-10). |
| Vrednotenje z lastnim modelom nad tržnimi oglasi | Zunanji API-ji za vrednotenje so komercialni. Linearna regresija nad oglasi v zbirki je razložljiva in preizkusljiva (A5). |
| Ocenjeni oglasi namesto zajemanja z oglasnikov | Zajemanje oglasov (npr. avto.net, mobile.de) je izven obsega in v nasprotju s pogoji teh strani. Model amortizacije pokrije vse modele iz kataloga vozil in se samodejno osvežuje vsake 3 mesece. |
| Branje oglasov samo za vozila v garaži | Oglasov je več tisoč; branje vseh ob vsakem zagonu bi porabilo brezplačno kvoto Firestore. |
| Košarica samo lokalno | Ni potrebe po sinhronizaciji, košarica je začasna. |
| Dva jezika s funkcijo `tr('slovensko', 'English')` | Vsako besedilo je v kodi zapisano v obeh jezikih na istem mestu, zato se scenariji iz specifikacije neposredno ujemajo s kodo; preklop jezika ponovno zgradi vse zaslone. |
| Katalog vozil kot datoteka v aplikaciji | Seznam znamk, modelov in motorjev je statičen in potreben tudi brez povezave; plačljivih API-jev za podatke o vozilih ne uporabljamo. |

---

## 6. Podatki

Glavni vir podatkov je Cloud Firestore (regija v EU). Naprava hrani predpomnilnik (offline). Košarica in izbrano vozilo sta samo na napravi.

```mermaid
erDiagram
  USER ||--o{ VEHICLE : owns
  VEHICLE ||--o{ SERVICE_RECORD : has
  TASK ||--o{ SERVICE_RECORD : "type of"
  TASK }o--o{ PART : requires
  SUPPLIER ||--o{ PART : supplies
  USER ||--o{ ORDER : places
  VEHICLE ||--o{ ORDER : "ordered for"
  ORDER ||--|{ ORDER_ITEM : contains
  PART ||--o{ ORDER_ITEM : "ordered as"
  USER ||--o{ BOOKING : makes
  WORKSHOP ||--o{ BOOKING : "has slots"

  VEHICLE {
    string id PK
    string make
    string model
    int year
    string engine
    int odometerKm
    float purchasePriceEur
    datetime createdAt
  }
  SERVICE_RECORD {
    string id PK
    string taskId
    string title
    datetime date
    int odometerKm
    float costEur
    string note
  }
  TASK {
    string id PK
    string name
    string kind
    int intervalKm
    int intervalMonths
  }
  PART {
    string id PK
    string partNumber
    string name
    string sku
    float priceEur
    bool inStock
  }
  ORDER {
    string id PK
    string userId
    string vehicleId
    float totalEur
    string status
    datetime createdAt
  }
  BOOKING {
    string id PK
    string userId
    string workshopId
    datetime startAt
  }
  WORKSHOP {
    string id PK
    string name
    float pricePerHourEur
    int slotMinutes
  }
  MARKET_LISTING {
    string id PK
    string make
    string model
    string label
    int year
    int odometerKm
    float priceEur
    string listedOn
  }
```
`MARKET_LISTING` nima povezave z drugimi entitetami: ujema se po znamki in modelu vozila.

Tržni oglasi so **ocene, ne pravi oglasi**. Skripta `tools/generate_listings.mjs` za vsako generacijo modela iz kataloga vozil (S-04) ustvari 6 do 14 oglasov (14 za pogoste znamke, npr. VW in Renault, 8 za srednje pogoste, 6 za redke; skupaj okoli 12.300, kar gre v en dnevni brezplačni Firestore limit) z modelom amortizacije: nova cena družine modela (raven leta 2000, +2,5 % na leto) × faktor generacije (privzeto 1) × `(dno + (1 − dno) · e^(−starost/τ))` × `(kW / mediana kW generacije)^0,45` × dodatek za športne motorje (kW ≥ 1,3 × mediana: `1 + min(1,5; starost/18)`) × dodatek za dizel `e^(0,15 · e^(−starost/50))` × `e^(−(km − običajni km)/350000)` × naključni odmik ±10 %, kjer je običajni km `260000 · (1 − e^(−starost/7))`. Časovna konstanta τ in dno sta odvisna od razreda: običajna vozila 9 let, premium 10, cenovni razred (npr. Dacia) 10, japonske znamke 8, SUV 12, gospodarska vozila in pick-upi 14 (dno 0,015); športni avtomobili 7 let z dnom 0,3 in eksotični (npr. Ferrari, Lamborghini, Porsche 911) 8 let z dnom 0,5, ker obdržijo velik del cene. Vsak oglas dobi motor svoje generacije (polji `engine`, `kw`); športni motorji so izbrani s štirikrat manjšo verjetnostjo, ker so tudi v pravih oglasih redkejši. Parametri krivulje in nove cene 20 družin so umerjeni (december 2026) na ročno zbranem vzorcu približno 2460 cen rabljenih vozil v Sloveniji (47 generacij, letniki 1997–2023, povprečna absolutna napaka logaritma cene 0,21). Generacije, katerih mediana v vzorcu odstopa od krivulje družine za več kot 10 % (npr. Golf IV in BMW E46 držita vrednost, Mégane II in Astra H sta cenejša), imajo svoj faktor. Za ostale družine je v `tools/price_data.json` ročno ocenjena današnja cenikovna cena, ki se pomnoži s faktorjem znamke (okoli 0,75 do 1,6, nastavljen s primerjavo tipičnih cen približno 140 modelov vseh znamk) in pri cenah pod 25.000 € s `(25000 / cena)^0,6` (majhni avtomobili obdržijo večji delež cene), nato preračuna na raven leta 2000 (`/ 1,025^25`). Starodobniki (npr. Golf I in II, BMW E30, Mercedes W124, Trabant, Zastava 750) ne izgubljajo več vrednosti: njihova cena je stalna zbirateljska vrednost × faktor motorja × naključni odmik, km ne vplivajo. Vzorec pravih oglasov ni del repozitorija. Rezultat je v `seed/market_listings.json`. Delovni tok GitHub Actions `.github/workflows/refresh-prices.yml` vsake 3 mesece (1. januar, april, julij, oktober) oceno ponovi za tekoči mesec, jo naloži v Firestore in shrani v repozitorij, zato se ocene s staranjem vozil spreminjajo. Ob vsakem osveževanju se vse cene pomnožijo še s faktorjem tržnega gibanja: zadnja vrednost uradnega indeksa cen rabljenih avtomobilov v Sloveniji (HICP, rabljeni osebni avtomobili, Eurostat; brezplačno javno prek ECB Data Portal API) deljeno z vrednostjo ob umerjanju (`marketIndex` v `tools/price_data.json`), omejeno na 0,7 do 1,3; če indeksa ni mogoče prebrati, je faktor 1. Pravih oglasov (npr. avto.net, mobile.de) aplikacija ne zajema (glej obseg).

### Zbirke v Firestore
| Pot | Vsebina | Pisanje |
|---|---|---|
| `users/{uid}/vehicles/{vehicleId}` | vozila uporabnika (garaža) | lastnik |
| `users/{uid}/vehicles/{vehicleId}/services/{serviceId}` | servisni zapisi | lastnik |
| `tasks/{taskId}` | opravila: koraki, orodje, interval, `partNumbers`, `compatible`, `kind` (`small` mali servis, `big` veliki servis, `other` občasno popravilo brez intervala, `upgrade` projekt za udobje in videz brez intervala), `engines` (neobvezno) | skrbnik |
| `parts/{partId}` | ponudbe delov: `partNumber`, cena z DDV, dobavitelj, `compatible`, zaloga | skrbnik |
| `suppliers/{supplierId}` | dobavitelji, dobavni rok | skrbnik |
| `workshops/{workshopId}` | delavnice, odpiralni čas, dolžina termina | skrbnik |
| `marketListings/{id}` | ocenjeni tržni oglasi: znamka, model, `label` (znamka in model z malimi črkami), letnik, km, cena; aplikacija bere samo oglase za modele vozil v garaži (`where label ==`) | skrbnik |
| `orders/{orderId}` | naročila z `items[]` in `vehicleId` | uporabnik (ustvari, prekliče oddano), skrbnik (stanje) |
| `bookings/{workshopId}_{yyyyMMdd_HHmm}` | rezervacije, id jamči en termin = ena rezervacija | uporabnik |
| `workshopRatings/{workshopId}_{uid}` | ocene delavnic, id jamči eno oceno na uporabnika in delavnico | uporabnik (samo svojo) |

Isti `partNumber` pri več dobaviteljih pomeni več ponudb za isti del. Združljivost: vozilo ima oznako `"<make> <model>"`, del ali opravilo je združljivo, če `compatible` vsebuje to oznako ali `"*"`. Opravilo z neprazno tabelo `engines` (npr. `["1.9 TDI"]`) velja samo za vozila, katerih motor se začne s katerim od teh nizov (male/velike črke in presledki se ne upoštevajo); vozilo brez vpisanega motorja takih opravil ne vidi.

Besedila katalogov (`tasks`: `name`, `description`, `steps`, `tools`; `parts`: `name`, `category`; `workshops`: `name`, `tools`) so v korenu dokumenta v slovenščini, angleški prevod pa v polju `en` (npr. `en.name`). Če prevoda ni, se prikaže slovensko besedilo.

Katalog vozil za obrazec S-04 (znamke, generacije modelov z leti izdelave, motorji z gorivom, kW in KM) ni v Firestore, ampak je statična datoteka v aplikaciji (`app/assets/vehicle_catalog.json`): podatki se ne spreminjajo, delujejo brez povezave in ne potrebujejo pravil. Shrani se samo izbrano besedilo v polja `make`, `model` in `engine`.

### Tabele atributov (izbrane)
**vehicle**
| Polje | Tip | Obvezno | Omejitve |
|---|---|---|---|
| make | string | da | 1 do 40 znakov |
| model | string | da | 1 do 40 znakov |
| year | int | da | 1930 do tekoče leto |
| engine | string | ne | do 60 znakov; ob izbiri s seznama oblika »1.9 TDI 66 kW (90 KM)« |
| odometerKm | int | da | 0 ali več |
| purchasePriceEur | double | ne | 0 ali več |
| createdAt | timestamp | da | strežniški čas |

**service record**
| Polje | Tip | Obvezno | Omejitve |
|---|---|---|---|
| taskId | string | ne | id opravila iz kataloga |
| title | string | da | ime opravila (iz kataloga ali prosto) |
| date | timestamp | da | ni v prihodnosti |
| odometerKm | int | da | 0 ali več |
| costEur | double | ne | 0 ali več. Deli, naročeni prek aplikacije, se vanj ne vpisujejo, ker se štejejo prek naročil. |
| note | string | ne | do 500 znakov |

**order**
| Polje | Tip | Obvezno | Omejitve |
|---|---|---|---|
| userId | string | da | enak `auth.uid` |
| vehicleId | string | da | id vozila uporabnika (pravila preverijo, da vozilo obstaja v `users/{uid}/vehicles`) |
| items | array | da | vsaj 1 postavka (`partId`, `name`, `qty`, `unitPriceEur`) |
| totalEur | double | da | vsota `qty * unitPriceEur` |
| vatEur | double | da | glej A3 |
| deliveryAddress | string | da | neprazen |
| status | string | da | `placed`, `confirmed`, `shipped`, `delivered`, `cancelled` |
| createdAt | timestamp | da | strežniški čas |

**booking**
| Polje | Tip | Obvezno | Omejitve |
|---|---|---|---|
| userId | string | da | enak `auth.uid` |
| workshopId | string | da | obstoječa delavnica |
| startAt | timestamp | da | v prihodnosti, znotraj odpiralnega časa, poravnano na `slotMinutes` |
| createdAt | timestamp | da | strežniški čas |

**workshop rating**
| Polje | Tip | Obvezno | Omejitve |
|---|---|---|---|
| userId | string | da | enak `auth.uid`, id dokumenta je `{workshopId}_{userId}` |
| workshopId | string | da | obstoječa delavnica |
| stars | int | da | 1 do 5 |
| updatedAt | timestamp | da | strežniški čas |

**market listing**
| Polje | Tip | Obvezno | Omejitve |
|---|---|---|---|
| make, model | string | da | enako zapisano kot pri vozilu (primerjava brez razlikovanja velikosti črk) |
| label | string | da | `"<make> <model>"` z malimi črkami in enojnimi presledki, npr. `vw golf iv`; po njem se oglasi berejo |
| year | int | da | 1930 do tekoče leto |
| odometerKm | int | da | 0 ali več |
| priceEur | double | da | večja od 0 |
| listedOn | string | da | mesec podatkov, npr. `2026-11` |
| engine | string | ne | motor iz kataloga vozil, npr. `1.4 16V` |
| kw | int | ne | moč motorja v kW; po njej A5 izbere podobne motorje |
| source | string | da | `ocena` za oglase iz `generate_listings.mjs`, `demo` za ročne demo oglase v `seed/katalog.json` (samo testni podatki, v Firestore se ne nalagajo) |

---

## 7. Zunanji vmesniki (API)

Aplikacija nima lastnega strežnika, zato datoteka `openapi.yaml` ni potrebna. Vsi klici gredo na storitve Firebase prek uradnih SDK-jev (TLS).

| Vmesnik | Namen | Zahteva | Odgovor | Avtentikacija | Napake, omejitve |
|---|---|---|---|---|---|
| Firebase Authentication | registracija in prijava | `createUserWithEmailAndPassword`, `signInWithEmailAndPassword` | uporabnik z `uid` | e-naslov + geslo | neveljaven e-naslov, šibko geslo, ni povezave: izpis sporočila |
| Cloud Firestore: branje | katalog, tržni oglasi, vozila, zapisi, naročila | poizvedbe po zbirkah iz poglavja 6 | dokumenti, `snapshots()` za sprotne spremembe | Firebase ID žeton | `permission-denied` ob kršitvi pravil, brez povezave se uporabi predpomnilnik |
| Cloud Firestore: pisanje | vozila, zapisi, naročila, rezervacije | `add`, `set`, `delete`, transakcija za rezervacijo | potrditev ali napaka | Firebase ID žeton | brez povezave se zapis čaka v vrsti in se sinhronizira |
| Obvestila naprave | opomniki (US-11) | lokalno obvestilo | prikaz obvestila | dovoljenje POST_NOTIFICATIONS | ob zavrnitvi samo opozorilo v aplikaciji |

---

## 8. Dinamika

### Oddaja naročila
```mermaid
sequenceDiagram
  actor U as Uporabnik
  participant A as Aplikacija
  participant FS as Firestore
  U->>A: Oddaj naročilo
  A->>A: preveri košarico, vozilo in naslov
  alt podatki neveljavni
    A-->>U: sporočilo o napaki
  else podatki veljavni
    A->>FS: add orders (status = placed, vehicleId)
    alt uspeh
      FS-->>A: potrditev
      A->>A: izprazni košarico
      A-->>U: Naročilo oddano
    else brez povezave
      A->>A: zapis v čakalni vrsti
      A-->>U: Naročilo bo oddano ob povezavi
    end
  end
```

### Ocena vrednosti vozila
```mermaid
sequenceDiagram
  actor U as Uporabnik
  participant A as Aplikacija
  participant FS as Firestore
  U->>A: odpre Vrednost vozila
  A->>FS: marketListings za znamko in model
  FS-->>A: oglasi
  alt vsaj 6 oglasov
    A->>A: regresija (A5), ocena in razpon
    A->>FS: servisni zapisi in naročila vozila
    FS-->>A: stroški
    A->>A: vloženo (A4), razlika
    A-->>U: ocena, razpon, vloženo
  else manj kot 6 oglasov
    A-->>U: Ni dovolj tržnih podatkov
  end
```

### Rezervacija termina
```mermaid
sequenceDiagram
  actor U as Uporabnik
  participant A as Aplikacija
  participant FS as Firestore
  U->>A: Rezerviraj
  A->>FS: transakcija: get bookings/{workshopId}_{termin}
  alt dokument ne obstaja
    A->>FS: set bookings/{workshopId}_{termin}
    FS-->>A: potrditev
    A-->>U: Rezervacija potrjena
  else dokument obstaja
    FS-->>A: termin zaseden
    A-->>U: Termin je medtem že zaseden
  end
```

### Stanja naročila
```mermaid
stateDiagram-v2
  [*] --> placed
  placed --> confirmed: skrbnik potrdi
  confirmed --> shipped
  shipped --> delivered
  placed --> cancelled: uporabnik ali skrbnik prekliče
  confirmed --> cancelled: skrbnik prekliče
  delivered --> [*]
  cancelled --> [*]
```

### Stanja termina
```mermaid
stateDiagram-v2
  [*] --> prosto
  prosto --> rezervirano: Rezerviraj
  rezervirano --> prosto: Prekliči
  rezervirano --> minilo: čas termina mine
```

### Stanja servisnega opravila
```mermaid
stateDiagram-v2
  [*] --> NiPodatkov
  NiPodatkov --> OK: dodan zapis
  OK --> Kmalu: nujnost ≥ 0,9
  Kmalu --> Zamuda: nujnost ≥ 1
  Zamuda --> OK: dodan nov zapis
  Kmalu --> OK: dodan nov zapis
```

### Algoritmi

**A1: stanje servisnega opravila in razvrstitev priporočil**
| | |
|---|---|
| Vhod | zadnji zapis opravila (datum `d0`, km `k0`), interval opravila (`Δkm`, `Δmes`), trenutno stanje km `k`, danes `t` |
| Izhod | stanje `OK`, `KMALU`, `ZAMUDA` ali `NI_PODATKOV`, nujnost `u` in preostanek v km in dnevih |
| Pravilo | `rKm = (k − k0) / Δkm` (če `Δkm > 0`), `rČas = (t − d0 v dnevih) / (Δmes · 30,4375)` (če `Δmes > 0`). Nujnost `u = max` razpoložljivih razmerij. `ZAMUDA`, če `u ≥ 1`. `KMALU`, če `u ≥ 0,9`. Sicer `OK`. Preostanek km: `Δkm − (k − k0)`. |
| Razvrstitev | opravila padajoče po `u`. Opravila brez zapisa (`NI_PODATKOV`) so na koncu. Upoštevajo se samo opravila, združljiva z vozilom. |
| Robni primeri | brez zapisa: `NI_PODATKOV`. `Δkm = 0`: samo datum. `Δmes = 0`: samo kilometri. Pretekli zapis pri nižjih km kot sedanje stanje je običajen primer (vnos zgodovine), `k` je vedno največ vseh znanih km. |
| Primer 1 | olje, `k0 = 214500`, `Δkm = 15000`, `k = 228900`: `u = 0,96`, stanje `KMALU`, še 600 km |
| Primer 2 | olje, zapis pred 14 meseci, `Δmes = 12`: `rČas = 14 / 12 = 1,17`, stanje `ZAMUDA` |

**A2: rezervacija termina brez dvojnih rezervacij**
| | |
|---|---|
| Vhod | delavnica `w`, začetek `t`, uporabnik `u` |
| Izhod | potrjena rezervacija ali napaka »Termin je medtem že zaseden« |
| Pravilo | `t` je v prihodnosti, znotraj `openHour` do `closeHour` in v `openDays`, poravnan na `slotMinutes`. Id dokumenta je `w + "_" + yyyyMMdd_HHmm(t)`. V Firestore transakciji: če dokument obstaja, napaka, sicer ustvari z `userId = u`. |
| Robni primeri | dva istočasna zahtevka: uspe prvi, drugi vidi obstoječi dokument. Preklic: lastnik izbriše dokument, termin je spet prost. |
| Primer | `w-skupnostna`, sobota 10:00: id `w-skupnostna_20270109_1000` |

**A3: DDV na naročilu**
| | |
|---|---|
| Vhod | postavke (`qty`, `unitPriceEur` z vključenim DDV) |
| Izhod | `totalEur`, `vatEur` |
| Pravilo | `totalEur = Σ qty · unitPriceEur`, `vatEur = totalEur − totalEur / 1,22`, oboje zaokroženo na 2 decimalki |
| Robni primeri | prazna košarica: naročila ni mogoče oddati |
| Primer | 39,90 € + 8,50 € = 48,40 €, DDV = 8,73 € |

**A4: vloženi denar in vrednost garaže**
| | |
|---|---|
| Vhod | vozilo (`purchasePriceEur`, lahko prazna), njegovi servisni zapisi, njegova naročila, ocena vrednosti iz A5 (lahko prazna) |
| Izhod | `invested` za vozilo, za garažo: `garageValue`, `garageInvested`, `difference`, `unvalued` |
| Pravilo | `invested = purchasePriceEur (ali 0) + Σ costEur zapisov + Σ totalEur naročil s stanjem ≠ cancelled`. `garageInvested = Σ invested` vseh vozil. `garageValue = Σ ocen` vozil, ki ocene imajo. `difference = garageValue − garageInvested`. `unvalued` = število vozil brez ocene. |
| Robni primeri | prazne vrednosti se štejejo kot 0. Preklicana naročila se ne štejejo. |
| Primer | 1800 + 45,90 + 120 + 48,40 = 2014,30 €. Garaža: 2000 + 3500 = 5500 €, vloženo 7014,30 €, razlika −1514,30 € |

**A5: ocena tržne vrednosti**
| | |
|---|---|
| Vhod | vozilo (`make`, `model`, `year`, `odometerKm`, moč motorja v kW iz `engine`, lahko prazna), oglasi z isto znamko in modelom (`kw` lahko prazen) |
| Izhod | ocena `v` in razpon `[v − σ, v + σ]` v €, število oglasov `n`, mesec podatkov. Ali: ni dovolj podatkov. |
| Pravilo | Če `n < 6`: ni dovolj podatkov. Če je moč vozila znana (»55 kW« v polju `engine`) in ima vsaj 7 oglasov podoben motor (`|kw − moč| ≤ 0,3 · moč`), se uporabijo samo ti oglasi in z metodo najmanjših kvadratov prilagodi `cena = β0 + β1 · letnik + β2 · km / 1000 + β3 · kW`, `σ = sqrt(SSE / (n − 4))`. Sicer se na vseh oglasih prilagodi `cena = β0 + β1 · letnik + β2 · km / 1000`, `σ = sqrt(SSE / (n − 3))`. Ocena `v = max(0, napoved za vozilo)`, spodnja meja razpona je najmanj 0. |
| Robni primeri | oglasi z enakim letnikom in km (singularna matrika): ni dovolj podatkov. Vsi podobni oglasi z enako močjo (singularna matrika z kW): ocena brez člena kW na teh oglasih. Znamka in model se primerjata brez razlikovanja velikosti črk in odvečnih presledkov. |
| Primer | če vsi oglasi natančno sledijo `cena = 3200 + 190 · (letnik − 1998) − 7,5 · km / 1000`, je ocena za letnik 2001 in 214000 km enaka 2165 € (NFR-11) |

**A6: iskanje delov**
| | |
|---|---|
| Vhod | iskalni niz, izbrana kategorija (lahko prazna), vozilo (lahko prazno), stikalo »Samo za moje vozilo«, katalog delov |
| Izhod | seznam ponudb, razvrščen po ceni naraščajoče |
| Pravilo | Niz in polja `name`, `sku`, `partNumber`, `category` se normalizirajo (male črke, brez šumnikov in drugih naglasov, npr. ë, é, ter brez presledkov na robovih). Del se prikaže, če normaliziran niz najde v katerem polju. Če je izbrana kategorija, mora biti `category` dela enaka izbrani (normalizirano). Če je stikalo vklopljeno, mora biti `compatible` enak `"*"` ali oznaki vozila. Seznam kategorij so vse različne vrednosti `category` v katalogu, po abecedi. |
| Robni primeri | prazen niz: prikaže se ves (filtriran) katalog. Ni zadetkov: sporočilo z iskanim nizom. |
| Primer | niz `ploscice` najde »Sprednje zavorne ploščice (komplet)« |

**A7: opomniki (US-11)**
| | |
|---|---|
| Vhod | stanja vseh združljivih opravil vseh vozil (A1), stanja ob prejšnjem preverjanju (shranjena na napravi) |
| Izhod | opravila, za katera se pokaže opomnik |
| Pravilo | Opomni se za opravilo, ki je v stanju `KMALU` ali `ZAMUDA` in je imelo ob prejšnjem preverjanju drugačno stanje. Ob vklopljenih opomnikih in danem dovoljenju se pokaže obvestilo naprave, brez dovoljenja opomnik na zaslonu »Domov«. |
| Robni primeri | prehod `KMALU` → `ZAMUDA` sproži nov opomnik. Po novem zapisu (stanje `OK`) se lahko opravilo kasneje znova opomni. |

---

## 9. Sledljivost

| Zgodba | MoSCoW | Zasloni | Podatki, algoritmi | Testi | Stanje |
|---|---|---|---|---|---|
| US-01 | Must | S-01, S-02, S-15 | Firebase Auth | 3 scenariji: `login_screen_test`, `must_stories_test` | 🟡 |
| US-02 | Must | S-03, S-04 | `vehicles`, `services`, katalog vozil | 7 scenarijev: `must_stories_test`, `vehicle_picker_test`, `vehicle_catalog_test`, `validation_test` | 🟡 |
| US-03 | Must | S-05, S-06 | `services` | 6 scenarijev: `must_stories_test`, `validation_test` (offline: ročni test NFR-02) | 🟡 |
| US-04 | Must | S-07, S-08, S-18 | `tasks`, `parts` | 4 scenariji: `must_stories_test`, `upgrades_test` | 🟡 |
| US-05 | Must | S-08, S-09, S-10, S-13, S-16 | `orders`, A3 | 3 scenariji: `must_stories_test`, `money_test` | 🟡 |
| US-06 | Should | S-11, S-12, S-14, S-15 | `bookings`, A2 | 3 scenariji: `booking_test`, `slot_id_test`, `rules.test.mjs` | 🟡 |
| US-07 | Must | S-02, S-07, S-08 | `services`, `tasks`, A1 | 6 scenarijev: `must_stories_test`, `vehicle_picker_test`, `service_due_test`, `vehicle_catalog_test` | 🟡 |
| US-08 | Must | S-16 | `parts`, A6 | 5 scenarijev: `must_stories_test`, `part_search_test` | 🟡 |
| US-09 | Must | S-02, S-03, S-17 | `marketListings`, A5 | 4 scenariji: `must_stories_test`, `valuation_test`, `generate_listings.test.mjs` | 🟡 |
| US-10 | Must | S-02, S-03, S-17 | `orders`, `services`, A4 | 4 scenariji: `must_stories_test`, `money_test` | 🟡 |
| US-11 | Should | S-02, S-15 | A1, A7 | 1 scenarij: `reminders_test` (oba) | 🟡 |
| US-12 | Should | S-13, S-14 | `orders`, `bookings`, A4 | 3 scenariji: `must_stories_test`, `rules.test.mjs` | 🟡 |
| US-13 | Won't | – | – | izločeno (glej 1.3) | – |
| US-14 | Could | S-11 | `workshopRatings` | 3 scenariji: `booking_test`, `rating_test`, `rules.test.mjs` | 🟡 |

Testi so v `app/test/` (unit testi za `logic/`, celotni tokovi aplikacije nad Firestore v pomnilniku v `app/test/flows/`), testi pravil pa v `tools/rules.test.mjs` (Firebase emulator). Testi scenarijev tečejo v slovenščini (`app/test/flutter_test_config.dart`), angleščino in preklop jezika preverja `language_test`. 🟡 pomeni, da scenariji uspejo v testih, preizkus na napravi pa še ni opravljen.

Stanje: ⬜ ni narejeno, 🟡 v delu, ✅ narejeno in preizkušeno.

---

## Dodatek: tehnologije in odprta vprašanja

- Paketi: `firebase_core`, `firebase_auth`, `cloud_firestore`, `provider`, `shared_preferences`, `intl`, `flutter_local_notifications` (US-11). Za teste: `fake_cloud_firestore`, v `tools/` pa `firebase-admin` (seed) in `@firebase/rules-unit-testing` (testi pravil).
- Razvoj brez pravega projekta: `firebase emulators:start --project demo-garageshare` in `flutter run --dart-define=USE_EMULATOR=true` (aplikacija se poveže na Auth in Firestore emulator).
- Demo podatki (katalog delov, delavnice) so izmišljeni (`seed/katalog.json`). Tržni oglasi so ocene modela amortizacije (`seed/market_listings.json`), zato je ocena vrednosti približek in ne prava tržna cena. Na zaslonu S-17 je to izrecno navedeno.
- Odprto: priključitev resničnih tržnih podatkov (uvoz oglasov ali komercialni API za vrednotenje), vir podatkov o združljivosti delov (v tej različici ročno vzdrževan katalog za nekaj modelov), poslovni model (npr. provizija od naročil in rezervacij), resnično plačilo.
