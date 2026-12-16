import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/app.dart';
import 'package:joby_admin/core/config/app_config.dart';
import 'package:joby_admin/core/di/injector.dart';
import 'package:joby_design_system/joby_design_system.dart';

void main() {
  setUp(() {
    configureDependencies(
      const AppConfig(supabaseUrl: '', supabaseAnonKey: ''),
    );
  });

  tearDown(getIt.reset);

  testWidgets('starts in English and switches to Arabic RTL', (tester) async {
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    expect(find.text('Administrator sign-in'), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    final title = find.text('تسجيل دخول المشرف');
    expect(title, findsOneWidget);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
  });

  testWidgets('shell uses a rail when wide and the pill bar when narrow', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    for (final (width, wide) in [(1200.0, true), (390.0, false)]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(AdminApp(key: ValueKey(width)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview layout'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), wide ? findsOneWidget : findsNothing);
      expect(find.byType(JobyPillNavBar), wide ? findsNothing : findsOneWidget);
    }
  });

  test('backend needs both the URL and the key', () {
    const partial = AppConfig(supabaseUrl: 'https://x', supabaseAnonKey: '');
    expect(partial.hasBackend, isFalse);
  });
}
