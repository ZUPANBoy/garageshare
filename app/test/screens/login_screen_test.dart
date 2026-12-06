import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:garageshare/repositories/auth_repository.dart';
import 'package:garageshare/screens/s01_login_screen.dart';
import 'package:garageshare/viewmodels/auth_view_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.failWith});
  final String? failWith;
  final _uid = StreamController<String?>.broadcast();
  int registerCalls = 0;
  int signInCalls = 0;

  @override
  Stream<String?> uidChanges() => _uid.stream;
  @override
  String? get currentEmail => null;

  @override
  Future<void> register(String email, String password) async {
    registerCalls++;
    if (failWith != null) throw AuthFailure(authMessage(failWith!));
    _uid.add('u1');
  }

  @override
  Future<void> signIn(String email, String password) async {
    signInCalls++;
    if (failWith != null) throw AuthFailure(authMessage(failWith!));
    _uid.add('u1');
  }

  @override
  Future<void> signOut() async => _uid.add(null);
}

Future<void> pumpLogin(WidgetTester tester, FakeAuthRepository repo) => tester.pumpWidget(
  ChangeNotifierProvider(
    create: (_) => AuthViewModel(repo),
    child: const MaterialApp(home: LoginScreen()),
  ),
);

void main() {
  testWidgets('US-01: invalid email "janez@" is rejected without creating an account', (tester) async {
    final repo = FakeAuthRepository();
    await pumpLogin(tester, repo);
    await tester.enterText(find.byType(TextFormField).at(0), 'janez@');
    await tester.enterText(find.byType(TextFormField).at(1), 'geslo1234');
    await tester.tap(find.text('Registracija'));
    await tester.pump();
    expect(find.text('Vnesite veljaven e-naslov'), findsOneWidget);
    expect(repo.registerCalls, 0);
  });

  testWidgets('US-01: valid email and 8+ character password registers', (tester) async {
    final repo = FakeAuthRepository();
    await pumpLogin(tester, repo);
    await tester.enterText(find.byType(TextFormField).at(0), 'janez@example.si');
    await tester.enterText(find.byType(TextFormField).at(1), 'geslo1234');
    await tester.tap(find.text('Registracija'));
    await tester.pump();
    expect(repo.registerCalls, 1);
    expect(find.byKey(const Key('authError')), findsNothing);
  });

  testWidgets('US-01: no connection shows "Ni povezave z internetom"', (tester) async {
    final repo = FakeAuthRepository(failWith: 'network-request-failed');
    await pumpLogin(tester, repo);
    await tester.enterText(find.byType(TextFormField).at(0), 'janez@example.si');
    await tester.enterText(find.byType(TextFormField).at(1), 'geslo1234');
    await tester.tap(find.text('Prijava').last);
    await tester.pump();
    expect(repo.signInCalls, 1);
    expect(find.text('Ni povezave z internetom'), findsOneWidget);
  });

  testWidgets('NFR-07: login screen meets tap target and label guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpLogin(tester, FakeAuthRepository());
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
