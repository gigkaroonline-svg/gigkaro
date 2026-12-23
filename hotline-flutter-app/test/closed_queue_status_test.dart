import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/auth/portal_auth.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/call/disposition_form.dart';
import 'package:gigkaro_hotline/features/callbacks/callback_board.dart';
import 'package:gigkaro_hotline/features/dialer/handoff_controller.dart';
import 'package:gigkaro_hotline/features/dialer/pending_call.dart';
import 'package:gigkaro_hotline/features/dialer/pending_call_store.dart';
import 'package:gigkaro_hotline/features/dialer/phone_dialer.dart';
import 'package:gigkaro_hotline/features/jobs/job_calling.dart';
import 'package:gigkaro_hotline/features/queue/hotline_queue_api.dart';
import 'package:gigkaro_hotline/features/team/hotline_team.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a closed queue row leaves the status screen', (tester) async {
    final scope = ProviderContainer(
      overrides: [
        hotlineQueueApiProvider.overrideWithValue(_ClosedQueueApi()),
        pendingCallStoreProvider.overrideWithValue(MemoryPendingCallStore()),
        phoneDialerProvider.overrideWithValue(_Dialer()),
      ],
    );
    addTearDown(scope.dispose);
    scope.read(portalAccountProvider.notifier).restore(
      const PortalAccount(
        accessToken: 'token',
        id: 'aaaaaaaaaaaaaaaaaaaaaaaa',
        username: 'QA HR',
        email: 'qa-hr@earlyjobs.ai',
        role: 'HR',
      ),
    );
    final opened = await scope.read(handoffProvider.notifier).open(
      candidateId: 'cand_aditi',
      jobId: 'job_bde',
      source: CallSource.queue,
    );
    expect(opened, HandoffOpen.opened);
    scope.read(callSessionProvider.notifier).beginReportedReview(
      candidateId: '6ad0c034a4c30ca2bf907543',
      jobId: 'job_bde',
      outcome: CallOutcome.connected,
      recordId: 'call_closed',
      dialedNumber: '+917975041266',
      openedAt: DateTime.now(),
    );

    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: const MaterialApp(home: Scaffold(body: DispositionForm())),
      ),
    );
    await tester.tap(find.text('Already Employed'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    expect(scope.read(handoffProvider).pending, isNull);
    expect(
      find.text(
        'This number is already closed. You can continue to the next call.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('updating a saved status sends the correction', (tester) async {
    final api = _ClosedQueueApi();
    final scope = ProviderContainer(
      overrides: [
        hotlineQueueApiProvider.overrideWithValue(api),
        pendingCallStoreProvider.overrideWithValue(MemoryPendingCallStore()),
        phoneDialerProvider.overrideWithValue(_Dialer()),
      ],
    );
    addTearDown(scope.dispose);
    scope.read(portalAccountProvider.notifier).restore(
      const PortalAccount(
        accessToken: 'token',
        id: 'aaaaaaaaaaaaaaaaaaaaaaaa',
        username: 'QA HR',
        email: 'qa-hr@earlyjobs.ai',
        role: 'HR',
      ),
    );
    scope.read(callSessionProvider.notifier).beginReportedReview(
      candidateId: '6ad0c034a4c30ca2bf907543',
      jobId: 'job_bde',
      outcome: CallOutcome.connected,
      recordId: '6ad0c034a4c30ca2bf907544',
      dialedNumber: '+917975041266',
      openedAt: DateTime.now(),
      revising: true,
    );

    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: const MaterialApp(home: Scaffold(body: DispositionForm())),
      ),
    );
    expect(find.text('Update status'), findsOneWidget);
    await tester.tap(find.text('DND'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.revise, isTrue);
    expect(find.text('Saved · DND.'), findsOneWidget);
    scope.read(callSessionProvider.notifier).reset();
    await tester.pump();
  });

  testWidgets('a dialer number stores the name entered with the status', (
    tester,
  ) async {
    final api = _ClosedQueueApi();
    final scope = ProviderContainer(
      overrides: [
        hotlineQueueApiProvider.overrideWithValue(api),
        pendingCallStoreProvider.overrideWithValue(MemoryPendingCallStore()),
        phoneDialerProvider.overrideWithValue(_Dialer()),
      ],
    );
    addTearDown(scope.dispose);
    scope.read(portalAccountProvider.notifier).restore(
      const PortalAccount(
        accessToken: 'token',
        id: 'aaaaaaaaaaaaaaaaaaaaaaaa',
        username: 'QA HR',
        email: 'qa-hr@earlyjobs.ai',
        role: 'HR',
      ),
    );
    scope.read(callSessionProvider.notifier).beginReportedReview(
      candidateId: UnlistedCall.candidateId,
      jobId: UnlistedCall.jobId,
      outcome: CallOutcome.connected,
      recordId: 'call_dialer',
      dialedNumber: '7975041266',
      openedAt: DateTime.now(),
    );

    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: const MaterialApp(home: Scaffold(body: DispositionForm())),
      ),
    );
    await tester.tap(find.text('Already Employed'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Add the candidate name.'), findsOneWidget);
    expect(api.loggedName, isNull);

    await tester.enterText(find.byKey(const ValueKey('candidate-name')), 'Ruksana');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Choose a source.'), findsOneWidget);
    expect(find.text('Select a company'), findsNothing);
    expect(api.loggedName, isNull);

    await tester.tap(find.byKey(const ValueKey('candidate-source')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('picker-search')), 'Apna');
    await tester.pump();
    await tester.tap(find.text('Apna.co'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(api.loggedName, 'Ruksana');
    expect(api.loggedCompany, isNull);
    expect(api.loggedSource, 'Apna.co');
    scope.read(callSessionProvider.notifier).reset();
    await tester.pump();
  });

  test('a dialer Call Back is added to Callbacks', () async {
    final api = _ClosedQueueApi();
    final scope = ProviderContainer(
      overrides: [
        hotlineQueueApiProvider.overrideWithValue(api),
        pendingCallStoreProvider.overrideWithValue(MemoryPendingCallStore()),
        phoneDialerProvider.overrideWithValue(_Dialer()),
      ],
    );
    addTearDown(scope.dispose);
    scope.read(portalAccountProvider.notifier).restore(
      const PortalAccount(
        accessToken: 'token',
        id: 'aaaaaaaaaaaaaaaaaaaaaaaa',
        username: 'QA HR',
        email: 'qa-hr@earlyjobs.ai',
        role: 'HR',
      ),
    );
    final openedAt = DateTime(2026, 10, 23, 12);
    final due = openedAt.add(const Duration(hours: 3));
    expect(
      scope.read(callSessionProvider.notifier).beginReportedReview(
        candidateId: UnlistedCall.candidateId,
        jobId: UnlistedCall.jobId,
        outcome: CallOutcome.connected,
        recordId: 'call_dialer_callback',
        dialedNumber: '7975041266',
        openedAt: openedAt,
      ),
      isTrue,
    );

    expect(
      await scope.read(callSessionProvider.notifier).submitDisposition(
        disposition: CallDisposition.callbackRequested,
        followUpAt: due,
        candidateName: 'Ruksana',
        company: 'City Hospital',
        source: 'apna',
        note: 'Asked to call later',
      ),
      isTrue,
    );

    expect(api.loggedName, 'Ruksana');
    expect(api.loggedCompany, 'City Hospital');
    expect(api.loggedSource, 'apna');
    expect(api.callbackPhone, '7975041266');
    expect(api.callbackName, 'Ruksana');
    expect(api.callbackCompany, 'City Hospital');
    expect(api.callbackSource, 'apna');
    expect(api.callbackDue, due);
  });
}

class _Dialer implements PhoneDialer {
  @override
  Future<DialerLaunch> open(String telUri) async => DialerLaunch.opened;
}

class _ClosedQueueApi implements HotlineQueueApi {
  bool? revise;
  String? revisedCallId;
  String? loggedName;
  String? loggedCompany;
  String? loggedSource;
  String? callbackPhone;
  String? callbackName;
  String? callbackCompany;
  String? callbackSource;
  DateTime? callbackDue;
  @override
  Future<HotlineQueuePayload> list({
    required String token,
    int page = 1,
    int limit = 20,
    String? category,
    String? search,
    String? metric,
    String? disposition,
  }) async {
    return const HotlineQueuePayload(
      rows: [],
      pending: 0,
      completedToday: 0,
      callbacksDue: 0,
      priorityLeads: 0,
      categoryCounts: {},
    );
  }

  @override
  Future<void> saveOutcome({
    required String token,
    required String id,
    required String disposition,
    String? note,
    DateTime? nextAttemptAt,
    String? clientCallId,
    DateTime? startedAt,
    DateTime? endedAt,
    DateTime? connectedAt,
    String? lineOutcome,
    String? dialedNumber,
    bool incoming = false,
    bool revise = false,
    String? callId,
  }) async {
    this.revise = revise;
    if (revise) return;
    throw HotlineQueueException(queueItemAlreadyClosedMessage, statusCode: 400);
  }

  @override
  Future<List<PortalCallback>> callbacks({required String token}) async => [];

  @override
  Future<HotlineCallPage> calls({
    required String token,
    DateTime? from,
    DateTime? to,
    int? page,
    int? limit,
    String? query,
    String? tab,
  }) async {
    return const HotlineCallPage(items: []);
  }

  @override
  Future<void> start({required String token, required String id}) =>
      Future.value();

  @override
  Future<void> release({required String token, required String id}) =>
      Future.value();

  @override
  Future<List<JobSummary>> assignedJobs({required String token}) async => [];

  @override
  Future<List<HotlineTeamMember>> team({required String token}) async => [];

  @override
  Future<Map<String, Object?>> stats({
    required String token,
    required DateTime from,
    required DateTime to,
  }) async =>
      {};

  @override
  Future<void> reviseCall({
    required String token,
    required String id,
    required String disposition,
    String? note,
    DateTime? nextAttemptAt,
    String? company,
    String? source,
  }) async {
    revise = true;
    revisedCallId = id;
  }

  @override
  Future<void> logCall({
    required String token,
    required PortalRecentCallDraft draft,
  }) async {
    loggedName = draft.candidateName;
    loggedCompany = draft.company;
    loggedSource = draft.source;
  }

  @override
  Future<void> scheduleCallback({
    required String token,
    required String id,
    required DateTime dueAt,
    required String reason,
  }) =>
      Future.value();

  @override
  Future<void> createCallbackByPhone({
    required String token,
    required String phone,
    required DateTime dueAt,
    String name = '',
    String company = '',
    String source = '',
  }) async {
    callbackPhone = phone;
    callbackName = name;
    callbackCompany = company;
    callbackSource = source;
    callbackDue = dueAt;
  }

  @override
  Future<void> rescheduleCallback({
    required String token,
    required String id,
    required DateTime dueAt,
    required String reason,
  }) =>
      Future.value();

  @override
  Future<void> cancelCallback({required String token, required String id}) =>
      Future.value();

  @override
  Future<void> clearCallbackIndicators({
    required String token,
    required List<String> ids,
  }) =>
      Future.value();
}
