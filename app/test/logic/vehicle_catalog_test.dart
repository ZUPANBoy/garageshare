// US-02: vehicle catalog (make -> model generation -> engine) and engine-specific tasks.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/compatibility.dart';
import 'package:garageshare/logic/vehicle_catalog.dart';

void main() {
  final catalog = VehicleCatalog.fromJson(
    jsonDecode(File('assets/vehicle_catalog.json').readAsStringSync()) as Map<String, dynamic>,
  );

  group('data', () {
    test('every make has models and every model has engines and a valid year range', () {
      expect(catalog.makes.length, greaterThanOrEqualTo(100));
      for (final m in catalog.makes) {
        expect(m.models, isNotEmpty, reason: m.name);
        for (final g in m.models) {
          expect(g.engines, isNotEmpty, reason: '${m.name} ${g.name}');
          expect(g.from, inInclusiveRange(1930, DateTime.now().year), reason: g.name);
          if (g.to != null) expect(g.to, greaterThanOrEqualTo(g.from), reason: g.name);
        }
      }
    });

    test('hp matches kW (1 kW = 1.36 KM) for every engine', () {
      for (final m in catalog.makes) {
        for (final g in m.models) {
          for (final e in g.engines) {
            expect((e.hp - e.kw * 1.35962).abs(), lessThan(2.5), reason: '${m.name} ${g.name} ${e.label}');
            expect(fuelLabels.keys, contains(e.fuel), reason: e.label);
          }
        }
      }
    });

    test('demo vehicles from the seed are in the catalog', () {
      expect(catalog.model('VW', 'Golf IV'), isNotNull);
      expect(catalog.model('BMW', 'Serija 3 (E46)'), isNotNull);
    });
  });

  group('filtering', () {
    test('makes: case and diacritics ignored, empty query lists all', () {
      expect(catalog.makesMatching('').length, catalog.makes.length);
      expect(catalog.makesMatching('SKO').map((m) => m.name), ['Škoda']);
      expect(catalog.makesMatching('citroen').map((m) => m.name), ['Citroën']);
    });

    test('models only of the chosen make', () {
      final golfs = catalog.modelsMatching('vw', 'golf').map((m) => m.name);
      expect(golfs, ['Golf I', 'Golf II', 'Golf III', 'Golf IV', 'Golf Plus', 'Golf Sportsvan', 'Golf V', 'Golf VI', 'Golf VII', 'Golf VIII']);
      expect(catalog.modelsMatching('Neznana', ''), isEmpty);
    });

    test('engines of the chosen model, with kW and KM in the label', () {
      final tdi = catalog.enginesMatching('VW', 'Golf IV', 'tdi');
      expect(tdi.first.label, '1.9 TDI 66 kW (90 KM)');
      expect(tdi.every((e) => e.fuelLabel == 'dizel'), isTrue);
      expect(catalog.enginesMatching('VW', 'Golf IV', 'dizel').length, 6);
      expect(catalog.enginesMatching('VW', 'Neznan', ''), isEmpty);
    });

    test('year range of a generation', () {
      final g = catalog.model('VW', 'Golf IV')!;
      expect(g.years, '1997–2003');
      expect(g.coversYear(2001), isTrue);
      expect(g.coversYear(2010), isFalse);
      expect(catalog.model('VW', 'Golf VIII')!.coversYear(DateTime.now().year), isTrue);
    });
  });

  group('engine-specific tasks', () {
    test('no engine list = every engine', () => expect(engineMatches([], null), isTrue));
    test('prefix match, case and spaces ignored', () {
      expect(engineMatches(['1.9 TDI'], '1.9 TDI 66 kW (90 KM)'), isTrue);
      expect(engineMatches(['1.9 TDI'], '1.9  tdi'), isTrue);
      expect(engineMatches(['1.9 TDI'], '1.6 74 kW (101 KM)'), isFalse);
      expect(engineMatches(['1.9 TDI'], null), isFalse);
      expect(engineMatches(['1.9 TDI'], ''), isFalse);
    });
  });
}
