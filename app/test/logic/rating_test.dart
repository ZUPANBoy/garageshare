import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/logic/rating.dart';

void main() {
  test('average and count', () {
    final r = summarizeRatings([4, 5, 3]);
    expect(r.average, 4.0);
    expect(r.count, 3);
  });

  test('no ratings', () {
    expect(summarizeRatings(const []).count, 0);
  });

  test('values outside 1..5 are ignored', () {
    final r = summarizeRatings([0, 6, 2]);
    expect(r.average, 2.0);
    expect(r.count, 1);
  });

  test('one rating per user and workshop', () {
    expect(ratingId('w-skupnostna', 'u1'), 'w-skupnostna_u1');
  });
}
