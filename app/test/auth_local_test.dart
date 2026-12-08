/// Local-account regression tests: sign-up, sign-in, sign-out and
/// on-device password reset (salted SHA-256; no plaintext storage).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:swipewardrobe/core/data/local_store.dart';
import 'package:swipewardrobe/state/app_state.dart';

void main() {
  Future<AppState> freshState() async {
    final state = AppState(WardrobeRepository(InMemoryLocalStore()));
    await state.init();
    return state;
  }

  group('Local account', () {
    test('sign-up creates an account and starts a session', () async {
      final state = await freshState();
      final ok = await state.signUpLocal(
        name: 'Aman',
        email: 'aman@example.com',
        password: 'secret1',
      );
      expect(ok, isTrue);
      expect(state.hasAccount, isTrue);
      expect(state.preferences.signedIn, isTrue);
      expect(state.preferences.displayName, 'Aman');
      expect(state.preferences.email, 'aman@example.com');
    });

    test('password is stored only as a salted hash', () async {
      final state = await freshState();
      await state.signUpLocal(
        name: 'Aman',
        email: 'aman@example.com',
        password: 'secret1',
      );
      final hash = state.preferences.passwordHash;
      expect(hash, isNotEmpty);
      expect(hash, isNot(contains('secret1')));
      expect(hash.length, 64); // SHA-256 hex
    });

    test('sign-up rejects invalid email and short password', () async {
      final state = await freshState();
      expect(
        await state.signUpLocal(
            name: 'X', email: 'not-an-email', password: 'secret1'),
        isFalse,
      );
      expect(
        await state.signUpLocal(
            name: 'X', email: 'x@example.com', password: '12345'),
        isFalse,
      );
      expect(state.hasAccount, isFalse);
    });

    test('sign-in verifies the password; sign-out keeps the account',
        () async {
      final state = await freshState();
      await state.signUpLocal(
        name: 'Aman',
        email: 'aman@example.com',
        password: 'secret1',
      );
      await state.signOut();
      expect(state.preferences.signedIn, isFalse);
      expect(state.hasAccount, isTrue);

      expect(await state.signInLocal('aman@example.com', 'wrong-pass'),
          isFalse);
      expect(state.preferences.signedIn, isFalse);
      expect(await state.signInLocal('aman@example.com', 'secret1'),
          isTrue);
      expect(state.preferences.signedIn, isTrue);
      expect(await state.signInLocal('other@example.com', 'secret1'),
          isFalse);
    });

    test('on-device reset changes the password for the matching email only',
        () async {
      final state = await freshState();
      await state.signUpLocal(
        name: 'Aman',
        email: 'aman@example.com',
        password: 'secret1',
      );
      await state.signOut();

      expect(
        await state.resetLocalPassword('other@example.com', 'newpass1'),
        isFalse,
      );
      expect(
        await state.resetLocalPassword('aman@example.com', 'newpass1'),
        isTrue,
      );
      expect(await state.signInLocal('aman@example.com', 'secret1'),
          isFalse);
      expect(await state.signInLocal('aman@example.com', 'newpass1'),
          isTrue);
    });

    test('guest mode works without an account', () async {
      final state = await freshState();
      await state.continueAsGuest();
      expect(state.preferences.isGuest, isTrue);
      expect(state.hasAccount, isFalse);
    });
  });
}
