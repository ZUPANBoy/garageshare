/// US-14: average of workshop ratings (1 to 5 stars, one per user).
class RatingSummary {
  const RatingSummary(this.average, this.count);
  final double average;
  final int count;

  static const none = RatingSummary(0, 0);
}

/// Ignores values outside 1..5 (the rules reject them, this keeps the average safe anyway).
RatingSummary summarizeRatings(Iterable<int> stars) {
  var sum = 0;
  var count = 0;
  for (final s in stars) {
    if (s < 1 || s > 5) continue;
    sum += s;
    count++;
  }
  return count == 0 ? RatingSummary.none : RatingSummary(sum / count, count);
}

/// Document id of a rating: one per user and workshop, so a new rating replaces the old one.
String ratingId(String workshopId, String uid) => '${workshopId}_$uid';
