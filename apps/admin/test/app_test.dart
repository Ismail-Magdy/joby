import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/app.dart';
import 'package:joby_admin/core/di/injector.dart';
import 'package:joby_design_system/joby_design_system.dart';

import 'support.dart';

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('email')), 'admin@joby.test');
  await tester.enterText(find.byKey(const Key('password')), 'password123');
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
}

void useWidth(WidgetTester tester, double width) {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
}

void main() {
  setUp(() => configureDependencies(testConfig));
  tearDown(getIt.reset);

  testWidgets('starts in English and switches to Arabic RTL', (tester) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    expect(find.text('Administrator sign-in'), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    final title = find.text('تسجيل دخول المشرف');
    expect(title, findsOneWidget);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
  });

  testWidgets('rejects a wrong password', (tester) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('email')), 'admin@joby.test');
    await tester.enterText(find.byKey(const Key('password')), 'short');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('The email or password is not correct.'), findsOneWidget);
  });

  testWidgets('uses a rail when wide', (tester) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(JobyPillNavBar), findsNothing);
  });

  testWidgets('uses the pill bar when narrow', (tester) async {
    useWidth(tester, 390);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(JobyPillNavBar), findsOneWidget);
  });

  testWidgets('searches the jobs list', (tester) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.byIcon(Icons.work_outline_rounded).first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('jobSearch')), 'flutter');
    await tester.pumpAndSettle();
    expect(find.text('Senior Flutter Developer'), findsOneWidget);
    expect(find.text('Product Designer'), findsNothing);
  });
}
