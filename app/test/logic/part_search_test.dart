import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/compatibility.dart';
import 'package:garageshare/logic/part_search.dart';

SearchablePart p(String name, double price, List<String> compatible,
        {String sku = 'SKU', String pn = 'PN', String cat = 'Kat'}) =>
    SearchablePart(
      name: name,
      sku: sku,
      partNumber: pn,
      category: cat,
      priceEur: price,
      compatible: compatible,
    );

void main() {
  final catalog = [
    p('Sprednje zavorne ploščice (komplet)', 38.5, ['VW Golf IV'], cat: 'Zavore'),
    p('Sprednje zavorne ploščice (komplet)', 34.9, ['VW Golf IV'], cat: 'Zavore'),
    p('Oljni filter', 8.5, ['VW Golf IV'], cat: 'Filtri', sku: 'AD-OF-001'),
    p('Zračni filter', 14.0, ['BMW 320d'], cat: 'Filtri'),
    p('Motorno olje 5W-30, 5 L', 39.9, ['*'], cat: 'Olja'),
  ];

  List<SearchablePart> run(String q, {String? label, bool only = false}) => searchParts(
    catalog: catalog,
    fields: (x) => x,
    query: q,
    vehicleLabel: label,
    onlyCompatible: only,
  );

  test('diacritics and case insensitive: "ploscice" finds "ploščice"', () {
    final r = run('PLOSCICE');
    expect(r, hasLength(2));
    expect(r.every((x) => x.name.contains('ploščice')), isTrue);
  });

  test('offers sorted by price ascending', () {
    final r = run('ploščice');
    expect(r.map((x) => x.priceEur), [34.9, 38.5]);
  });

  test('searches sku and category too', () {
    expect(run('ad-of'), hasLength(1));
    expect(run('zavore'), hasLength(2));
  });

  test('"Samo za moje vozilo" keeps only compatible parts', () {
    final r = run('filter', label: 'VW Golf IV', only: true);
    expect(r.map((x) => x.name), ['Oljni filter']);
    final all = run('filter', label: 'VW Golf IV');
    expect(all, hasLength(2));
  });

  test('category filter: only that category, query applies inside, bilingual category text', () {
    final bilingual = [
      SearchablePart(name: 'Oljni filter', sku: 'S', partNumber: 'P', category: 'Filtri Filters', filterCategory: 'Filtri', priceEur: 8.5, compatible: ['*']),
      SearchablePart(name: 'Motorno olje', sku: 'S', partNumber: 'P', category: 'Olja Oils', filterCategory: 'Olja', priceEur: 39.9, compatible: ['*']),
    ];
    List<SearchablePart> cat(String q, String c) =>
        searchParts(catalog: bilingual, fields: (x) => x, query: q, category: c);
    expect(cat('', 'olja').map((x) => x.name), ['Motorno olje']);
    expect(cat('filter', 'Olja'), isEmpty);
    expect(cat('filter', 'Filtri'), hasLength(1));
    expect(run('').length, catalog.length); // no category = all
  });

  test('"*" is compatible with every vehicle', () {
    final r = run('olje', label: 'BMW 320d', only: true);
    expect(r, hasLength(1));
  });

  test('no results', () {
    expect(run('xyz'), isEmpty);
  });

  test('empty query returns the whole filtered catalog', () {
    expect(run('  '), hasLength(5));
    expect(run('', label: 'BMW 320d', only: true), hasLength(2));
  });

  test('NFR-10: 500 parts are searched in under 300 ms', () {
    final big = [
      for (var i = 0; i < 500; i++)
        p('Del številka $i ploščica', (i * 7 % 100).toDouble(), i.isEven ? ['VW Golf IV'] : ['*']),
    ];
    final sw = Stopwatch()..start();
    final r = searchParts(
      catalog: big,
      fields: (x) => x,
      query: 'ploscica',
      vehicleLabel: 'VW Golf IV',
      onlyCompatible: true,
    );
    sw.stop();
    expect(r, hasLength(500));
    expect(sw.elapsedMilliseconds, lessThan(300));
  });

  test('compatibility label', () {
    expect(vehicleLabel(' VW ', 'Golf IV '), 'VW Golf IV');
    expect(isCompatible(['vw golf iv'], 'VW Golf IV'), isTrue);
    expect(isCompatible(['BMW 320d'], null), isFalse);
  });
}
