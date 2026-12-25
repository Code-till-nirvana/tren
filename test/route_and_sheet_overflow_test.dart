import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tren/app/tren_app.dart';
import 'package:tren/l10n/l10n.dart';
import 'package:tren/models/workout.dart';
import 'package:tren/screens/routines_screen.dart';
import 'package:tren/services/local_store.dart';
import 'package:tren/state/fit_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    setAppLanguage('en');
  });

  test('default theme is amoled black', () {
    expect(fit.themePref, 'amoled');
    expect(fit.dark, isTrue);
  });

  testWidgets('rapid tab and route transitions do not throw InheritedElement assertions', (tester) async {
    tester.view.physicalSize = const Size(720, 1604);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TrenApp());
    await tester.pumpAndSettle();

    final routes = [
      fit.goProgress,
      fit.goExercises,
      fit.goSettings,
      fit.goHome,
      fit.goProgress,
      fit.goRoutines,
      fit.goTools,
      fit.goNotes,
      fit.goHome,
    ];
    for (final go in routes) {
      go();
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('routine menu sheet fits without overflow on compact screens', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final r = Routine('r1', 'Full Body (copy)', ['barbell-bench-press']);
    fit.routines.add(r);
    fit.routines.add(Routine('r2', 'Upper', ['barbell-bench-press']));

    await tester.pumpWidget(const TrenApp());
    await tester.pumpAndSettle();

    final ctx = tester.element(find.byType(Scaffold).first);
    showRoutineMenu(ctx, r);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Duplicate routine'), findsOneWidget);
  });
}
