import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';
import '../l10n/lang.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo) : _uid = _repo.uidChanges();
  final AuthRepository _repo;
  final Stream<String?> _uid;

  bool busy = false;
  String? error;

  Stream<String?> uidChanges() => _uid;
  String? get email => _repo.currentEmail;

  Future<void> signIn(String email, String password) => _run(() => _repo.signIn(email, password));

  Future<void> register(String email, String password) =>
      _run(() => _repo.register(email, password));

  Future<void> signOut() => _repo.signOut();

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } on AuthFailure catch (e) {
      error = e.message;
    } catch (_) {
      error = tr('Prišlo je do napake. Poskusite znova.', 'Something went wrong. Try again.');
    }
    busy = false;
    notifyListeners();
  }
}
