import 'dart:async';
import '../l10n/lang.dart';

/// Result of a Firestore write from the user's point of view.
enum WriteOutcome { saved, queued, failed }

class WriteResult {
  const WriteResult(this.outcome, [this.message]);
  final WriteOutcome outcome;
  final String? message;
  bool get ok => outcome != WriteOutcome.failed;
}

/// Waits briefly for the server. Offline the write stays in Firestore's local queue (already
/// visible in the cache) and syncs when the connection is back, so a timeout counts as "queued".
Future<WriteResult> awaitWrite(Future<void> done, {Duration wait = const Duration(seconds: 3)}) async {
  try {
    await done.timeout(wait);
    return const WriteResult(WriteOutcome.saved);
  } on TimeoutException {
    // Keep listening so a later rejection does not go unhandled.
    unawaited(done.catchError((_) {}));
    return const WriteResult(WriteOutcome.queued);
  } catch (e) {
    final text = e.toString();
    if (text.contains('permission-denied')) {
      return WriteResult(WriteOutcome.failed, tr('Ni dovoljenja za to dejanje', 'You are not allowed to do this'));
    }
    return WriteResult(WriteOutcome.failed, tr('Shranjevanje ni uspelo. Poskusite znova.', 'Saving failed. Try again.'));
  }
}
