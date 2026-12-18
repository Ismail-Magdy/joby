import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/app.dart';
import 'package:joby_admin/core/config/app_config.dart';
import 'package:joby_admin/core/di/injector.dart';
import 'package:joby_admin/core/widgets/common.dart';
import 'package:joby_admin/core/storage/key_value_store.dart';
import 'package:joby_admin/features/authentication/presentation/auth_cubit.dart';
import 'package:joby_admin/features/jobs/domain/job.dart';
import 'package:joby_admin/features/jobs/domain/jobs_repository.dart';
import 'package:joby_admin/features/jobs/domain/pdf_import.dart';
import 'package:joby_design_system/joby_design_system.dart';

import 'fakes/fake_pdf_picker.dart';
import 'support.dart';

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('email')), 'admin@joby.test');
  await tester.tap(find.text('Sign in (development)'));
  await tester.pumpAndSettle();
}

void useWidth(WidgetTester tester, double width) {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
}

void main() {
  setUp(() => configureDependencies(testConfig, data: registerFakeData));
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

  testWidgets('refuses an address that is not an administrator', (
    tester,
  ) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('email')), 'someone@joby.test');
    await tester.tap(find.text('Sign in (development)'));
    await tester.pumpAndSettle();
    expect(find.text('This account is not an administrator.'), findsOneWidget);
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

  testWidgets('remembers the language and the session', (tester) async {
    useWidth(tester, 1200);
    final store = MemoryStore();
    await getIt.reset();
    configureDependencies(
      testConfig,
      store: store,
      data: registerFakeData,
    );
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);

    // A reload builds everything again from the same stored values.
    await tester.pumpWidget(const SizedBox.shrink());
    await getIt.reset();
    store.values['joby.admin.locale'] = 'ar';
    configureDependencies(
      testConfig,
      store: store,
      data: registerFakeData,
    );
    await tester.runAsync(() => getIt<AuthCubit>().restore());
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('الرئيسية'), findsWidgets);
  });

  testWidgets('shows rejected suggestions', (tester) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.byIcon(Icons.fact_check_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Rejected ('));
    await tester.pumpAndSettle();
    expect(find.text('Easy Money Agent'), findsOneWidget);
    expect(find.text('Return to review'), findsOneWidget);
  });

  testWidgets('imports a PDF and lists its jobs in the file order', (
    tester,
  ) async {
    useWidth(tester, 1200);
    await getIt.reset();
    configureDependencies(
      testConfig,
      data: registerFakeData,
      pdfPicker: FakePdfPicker(samplePdf()),
    );
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.byIcon(Icons.fact_check_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-pdf')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 new for review'), findsOneWidget);
    // The selected job is also shown in the preview card, which comes after
    // the list in the tree, so the first match is the one in the list.
    final firstCard = find.widgetWithText(SoftCard, 'Imported First').first;
    final secondCard = find.widgetWithText(SoftCard, 'Imported Second').first;
    final first = tester.getTopLeft(firstCard).dy;
    final second = tester.getTopLeft(secondCard).dy;
    expect(first, lessThan(second));
  });

  testWidgets('refuses a file that is not a PDF', (tester) async {
    useWidth(tester, 1200);
    await getIt.reset();
    configureDependencies(
      testConfig,
      data: registerFakeData,
      pdfPicker: FakePdfPicker(
        PickedPdf('notes.pdf', Uint8List.fromList([1, 2, 3, 4, 5, 6])),
      ),
    );
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.byIcon(Icons.fact_check_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-pdf')));
    await tester.pumpAndSettle();
    expect(find.text('Only PDF or text files (.txt, .md) with readable text are supported.'), findsOneWidget);
    expect(find.text('Imported First'), findsNothing);
  });

  testWidgets('shows the version of the deployment', (tester) async {
    useWidth(tester, 1200);
    await getIt.reset();
    configureDependencies(
      const AppConfig(devSignIn: true, version: '1.2.3+20261218.1245'),
      data: registerFakeData,
    );
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    expect(find.text('v1.2.3 · 20261218.1245'), findsOneWidget);
    await signIn(tester);
    expect(find.text('v1.2.3'), findsOneWidget);
    expect(find.text('20261218.1245'), findsOneWidget);
  });

  testWidgets('lists feedback, marks it and deletes it', (tester) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.byIcon(Icons.forum_outlined));
    await tester.pumpAndSettle();

    expect(find.text('The search page is slow on my phone.'), findsOneWidget);
    expect(find.text('Please add a filter for remote jobs.'), findsOneWidget);
    expect(find.text('New (1)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter-read')));
    await tester.pumpAndSettle();
    expect(find.text('The search page is slow on my phone.'), findsNothing);
    expect(find.text('Please add a filter for remote jobs.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mark-resolved-f1')));
    await tester.pumpAndSettle();
    expect(find.text('New (0)'), findsOneWidget);
    expect(find.text('Resolved (1)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-f2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('Please add a filter for remote jobs.'), findsNothing);
  });

  testWidgets('a job without a closing date says so in the list', (
    tester,
  ) async {
    useWidth(tester, 1200);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await signIn(tester);
    await getIt<JobsRepository>().publish(
      Job(
        id: '',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        titleEn: 'Open ended role',
        companyName: 'Nileview',
        categoryId: 'design',
        descriptionEn: 'Role',
        applyUrl: 'https://example.com/apply',
      ),
    );
    await tester.tap(find.byIcon(Icons.work_outline_rounded).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('jobSearch')), 'open ended');
    await tester.pumpAndSettle();
    expect(find.text('Open ended role'), findsOneWidget);
    expect(find.text('No closing date'), findsOneWidget);
  });
}
