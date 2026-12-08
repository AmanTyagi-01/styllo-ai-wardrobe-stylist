// Smoke test: the app boots against an in-memory store and shows
// the onboarding brand screen for a brand-new user.

import 'package:flutter_test/flutter_test.dart';
import 'package:swipewardrobe/core/data/local_store.dart';
import 'package:swipewardrobe/main.dart';
import 'package:swipewardrobe/state/app_state.dart';

void main() {
  testWidgets('App boots to onboarding for a new user', (tester) async {
    final state = AppState(WardrobeRepository(InMemoryLocalStore()));
    await state.init();

    await tester.pumpWidget(SwipeWardrobeApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('SwipeWardrobe'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
