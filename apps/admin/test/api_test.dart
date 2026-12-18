import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:joby_admin/core/data/api_client.dart';
import 'package:joby_admin/core/data/app_failure.dart';
import 'package:joby_admin/core/storage/key_value_store.dart';
import 'package:joby_admin/features/analytics/data/api_analytics_repository.dart';
import 'package:joby_admin/features/analytics/domain/analytics_report.dart';
import 'package:joby_admin/features/authentication/data/api_auth_repository.dart';
import 'package:joby_admin/features/feedback/data/api_feedback_repository.dart';
import 'package:joby_admin/features/feedback/domain/feedback_item.dart';
import 'package:joby_admin/features/jobs/data/api_jobs_repository.dart';
import 'package:joby_admin/features/jobs/domain/job.dart';
import 'package:joby_admin/features/jobs/domain/pdf_import.dart';

Matcher failsWith(FailureCode code) =>
    throwsA(isA<AppFailure>().having((error) => error.code, 'code', code));

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Records what was sent and answers with [reply].
class Server {
  Server(this.reply);

  final http.Response Function(http.Request request) reply;
  final List<http.Request> requests = [];
  final MemoryStore store = MemoryStore();

  late final ApiClient api = ApiClient(
    baseUrl: 'http://api.test',
    store: store,
    client: MockClient((request) async {
      requests.add(request);
      return reply(request);
    }),
  );
}

void main() {
  test('the token is kept after sign-in and sent with later calls', () async {
    final server = Server(
      (request) => request.url.path == '/v1/auth/dev'
          ? json({
              'token': 'secret-token',
              'admin': {'id': '1', 'name': 'Owner', 'email': 'owner@joby.test'},
            })
          : json({'jobs': <Object>[]}),
    );
    final admin = await ApiAuthRepository(
      server.api,
    ).signInForDevelopment(' Owner@Joby.test ');
    expect(admin.email, 'owner@joby.test');
    expect(jsonDecode(server.requests.single.body), {
      'email': 'owner@joby.test',
    });
    expect(server.requests.single.headers['Authorization'], isNull);

    await server.api.get('/v1/admin/jobs');
    expect(
      server.requests.last.headers['Authorization'],
      'Bearer secret-token',
    );
  });

  test('a refused session is dropped and reported', () async {
    final server = Server((_) => json({'error': 'unauthorized'}, 401));
    var expired = false;
    server.api.onSessionExpired = () => expired = true;
    await server.api.saveToken('old');

    await expectLater(
      server.api.get('/v1/admin/jobs'),
      failsWith(FailureCode.sessionExpired),
    );
    expect(expired, isTrue);
    expect(server.api.hasToken, isFalse);
  });

  test('an unreachable server is a network failure', () {
    final api = ApiClient(
      baseUrl: 'http://api.test',
      store: MemoryStore(),
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(api.get('/v1/admin/jobs'), failsWith(FailureCode.network));
  });

  test('error codes become failures the screens can explain', () {
    expect(ApiClient.failureFor(403, 'not_an_admin'), FailureCode.notAnAdmin);
    expect(ApiClient.failureFor(409, 'last_admin'), FailureCode.lastAdmin);
    expect(ApiClient.failureFor(422, 'incomplete'), FailureCode.incompleteJob);
    expect(ApiClient.failureFor(429, null), FailureCode.tooManyAttempts);
    expect(ApiClient.failureFor(503, 'over_capacity'), FailureCode.server);
  });

  Job draft({Uint8List? logo, bool logoRemoved = false}) => Job(
    id: '',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    titleEn: 'Designer',
    companyName: 'Acme',
    companyLogo: logo,
    logoRemoved: logoRemoved,
    expiresAt: DateTime(2027, 3, 5),
  );

  Server jobsServer() => Server(
    (request) => request.url.path == '/v1/admin/logos'
        ? json({'key': 'abc'}, 201)
        : json({
            'job': {
              'id': '9',
              'titleEn': 'Designer',
              'status': 'expired',
              'visibility': 'locked',
              'expiresOn': '2027-03-05',
            },
          }, 201),
  );

  Map<String, dynamic> sentJob(Server server) =>
      (jsonDecode(server.requests.last.body) as Map<String, dynamic>)['job']
          as Map<String, dynamic>;

  test('a saved job uses the field names the API expects', () async {
    final server = jobsServer();
    final saved = await ApiJobsRepository(server.api).save(draft());
    final sent = sentJob(server);
    expect(sent['expiresOn'], '2027-03-05');
    expect(sent['jobType'], 'fullTime');
    // Unknown fields are refused by the API, and no logo change was asked for.
    expect(sent.containsKey('companyLogoKey'), isFalse);
    expect(sent.containsKey('status'), isFalse);
    expect(saved.status, JobStatus.expired);
    expect(saved.visibility, JobVisibility.locked);
    expect(saved.expiresAt, DateTime(2027, 3, 5));
  });

  test('a new logo is uploaded first; removing one sends null', () async {
    final server = jobsServer();
    await ApiJobsRepository(
      server.api,
    ).save(draft(logo: Uint8List.fromList([1, 2, 3])));
    expect(server.requests.first.url.path, '/v1/admin/logos');
    expect(sentJob(server)['companyLogoKey'], 'abc');

    final removal = jobsServer();
    await ApiJobsRepository(removal.api).save(draft(logoRemoved: true));
    expect(sentJob(removal).containsKey('companyLogoKey'), isTrue);
    expect(sentJob(removal)['companyLogoKey'], isNull);
  });

  test('a report fills the days that had no events', () {
    final report = ApiAnalyticsRepository.reportFromJson({
      'from': '2026-03-01',
      'to': '2026-03-03',
      'jobs': {'total': 4, 'published': 2, 'locked': 1, 'expired': 1},
      'daily': [
        {'day': '2026-03-02', 'event': 'job_details_view', 'count': 5},
        {'day': '2026-03-02', 'event': 'apply_now_click', 'count': 2},
      ],
      'top': <Object>[],
    });
    expect(report.viewsByDay.map((day) => day.count), [0, 5, 0]);
    expect(report.totals[AnalyticsEvent.applyNowClick], 2);
    expect(report.jobs.locked, 1);
  });

  test('a PDF is sent as base64 text and the counts come back', () async {
    final server = Server(
      (request) => json({
        'found': 3,
        'created': 2,
        'duplicates': 1,
        'refused': 0,
        'leftOut': 0,
        'ids': <Object>[],
      }),
    );
    final result = await ApiJobsRepository(server.api).importPdf(
      PickedPdf('jobs list.pdf', Uint8List.fromList([0x25, 0x50, 0x44, 0x46])),
    );
    final request = server.requests.single;
    expect(request.url.path, '/v1/admin/imports/pdf');
    expect(request.url.queryParameters['name'], 'jobs list.pdf');
    expect(request.headers['Content-Type'], startsWith('text/plain'));
    expect(request.body, base64Encode([0x25, 0x50, 0x44, 0x46]));
    expect(result.created, 2);
    expect(result.duplicates, 1);
  });

  test('the import errors become messages the dashboard can show', () async {
    Future<void> failing(int status, String error, FailureCode code) async {
      final server = Server((request) => json({'error': error}, status));
      await expectLater(
        ApiJobsRepository(server.api).importPdf(
          PickedPdf('a.pdf', Uint8List.fromList([1])),
        ),
        failsWith(code),
      );
    }

    await failing(503, 'import_unavailable', FailureCode.importUnavailable);
    await failing(429, 'ai_quota', FailureCode.aiQuota);
    await failing(502, 'ai_failed', FailureCode.aiFailed);
    await failing(429, 'rate_limited', FailureCode.tooManyAttempts);
  });

  test('checkPdf reads the content, not the name', () {
    expect(checkPdf(Uint8List.fromList([1, 2, 3, 4, 5, 6])), PdfProblem.notAPdf);
    expect(checkPdf(Uint8List(maxPdfBytes + 1)), PdfProblem.tooLarge);
    expect(
      checkPdf(Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31])),
      isNull,
    );
  });

  test('a text file is sent as the text itself, to its own address', () async {
    final server = Server(
      (request) => json({
        'found': 2,
        'created': 2,
        'duplicates': 0,
        'refused': 0,
        'leftOut': 0,
        'ids': <Object>[],
      }),
    );
    const text = 'Flutter developer at Nileview, Cairo. وظيفة مطور فلاتر.';
    final result = await ApiJobsRepository(
      server.api,
    ).importPdf(PickedPdf('today.TXT', Uint8List.fromList(utf8.encode(text))));
    final request = server.requests.single;
    expect(request.url.path, '/v1/admin/imports/text');
    expect(request.url.queryParameters['name'], 'today.TXT');
    expect(request.body, text);
    expect(result.created, 2);
  });

  test('reads feedback and sets its status', () async {
    final server = Server(
      (request) => request.method == 'GET'
          ? json({
              'feedback': [
                {
                  'id': 'a1',
                  'kind': 'suggestion',
                  'message': 'Add a remote filter please.',
                  'name': '',
                  'contact': 'x@example.com',
                  'locale': 'ar',
                  'status': 'new',
                  'createdAt': '2026-12-17T10:00:00.000Z',
                },
              ],
              'counts': {'new': 1, 'read': 0, 'resolved': 0},
            })
          : http.Response('', 204),
    );
    final repository = ApiFeedbackRepository(server.api);
    final items = await repository.fetchAll();
    expect(items.single.kind, FeedbackKind.suggestion);
    expect(items.single.status, FeedbackStatus.received);
    expect(items.single.locale, 'ar');

    await repository.setStatus('a1', FeedbackStatus.resolved);
    final put = server.requests.last;
    expect(put.method, 'PUT');
    expect(put.url.path, '/v1/admin/feedback/a1');
    expect(jsonDecode(put.body), {'status': 'resolved'});
  });

  test('checkDocument accepts readable text and refuses the rest', () {
    PickedPdf text(List<int> bytes, [String name = 'jobs.txt']) =>
        PickedPdf(name, Uint8List.fromList(bytes));
    expect(
      checkDocument(text(utf8.encode('Flutter developer at Nileview, Cairo.'))),
      isNull,
    );
    expect(checkDocument(text(utf8.encode('short'))), PdfProblem.notAPdf);
    expect(checkDocument(text([0xff, 0xfe, 0xfd])), PdfProblem.notAPdf);
    expect(
      checkDocument(text(List.filled(maxTextBytes + 1, 0x61))),
      PdfProblem.tooLarge,
    );
    expect(
      checkDocument(text([1, 2, 3, 4, 5, 6], 'jobs.pdf')),
      PdfProblem.notAPdf,
    );
  });
}
