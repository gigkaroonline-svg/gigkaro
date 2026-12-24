import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../dialer/handoff_controller.dart';
import '../dialer/pending_call.dart';
import '../queue/hotline_queue_api.dart';
import '../queue/queue_dial_list.dart';
import 'call_session.dart';
import 'call_session_controller.dart';
import 'disposition_draft.dart';

const interviewModes = ['Phone', 'Video', 'In person'];

const approachSources = [
  'GigKaro',
  'Naukri.com',
  'Indeed India',
  'LinkedIn Jobs',
  'Foundit',
  'Shine.com',
  'TimesJobs',
  'Glassdoor',
  'Google Jobs',
  'Freshersworld',
  'Apna.co',
  'Cutshort',
  'Hirect',
  'Hirist',
  'LetsIntern',
  'JobsForHer',
  'WorkIndia',
  'Wellfound',
  'QuikrJobs',
  'Jobsora',
  'WisdomJobs',
  'Jagran Josh Jobs',
  'CareerIndia',
  'CareerAge',
  'Neuvoo / Talent.com',
  'Recruit.net',
  'WhatJobs.com',
  'JobSquare',
  'SarkariNaukri.com',
  'FreeJobAlert.com',
  'RozgarIndia',
  'JobGranth',
  'NaukriHub',
  'MonsterGulf',
  'CareerJet India',
  'JobSarkari',
  'Times Ascent',
  'Updazz',
  'Instahyre',
  'PlacementIndia',
  'SarkariResult.com',
  'FreshersLive',
  'JobStreet India',
  'PlacementIndia.com',
  'Youth4Work',
  'JobNukkad',
  'TeamLease Jobs',
  'Babajob',
  'Jooble India',
  'ClickIndia Jobs',
  'Olx Jobs',
  'Internshala',
  'Twenty19',
  'KillerLaunch',
  'Placement Season',
  'HelloIntern',
  'Edugorilla Jobs',
  'RecruitNXT',
  'FirstNaukri',
  'JobBuzz',
  'Peeljobs',
  'MyJobStreet',
  'DreamStarts',
  'BigShyft',
  'iimjobs',
  'Engineeristic',
  'PharmaTutor Jobs',
  'MedJobsIndia',
  'BioJobIndia',
  'CXOJobs',
  'JobSahaayata',
  'WorkIndia.in',
  'QuickJobs',
  'Youth4Work Jobs',
  'Rozgar Bazaar',
  'MahaJobs (Maharashtra Govt.)',
  'TNVelaiPortal (Tamil Nadu Govt.)',
  'Kerala PSC Jobs Portal',
  'MP Rojgar Portal',
  'Haryana Rojgar Portal',
  'UP Rojgar Sangam',
  'SkillConnect Portal (Karnataka Govt.)',
  'Punjab Ghar Ghar Rozgar',
  'Himachal Rojgar Portal',
  'Chhattisgarh Rojgar Portal',
  'Odisha Employment Portal',
  'Assam Career',
  'SarkariExam.com',
  'SarkariJobFind.com',
  'EmploymentNews.gov.in',
  'JobMela.in',
  'Jobhai.com',
  'Rocket.in',
  'GigIndia',
  'FlexingIt',
  'Truelancer',
  'WorkNHire',
  'Freelancer.in',
  'Upwork India',
  'Fiverr India',
  'Others',
];

class DispositionForm extends ConsumerStatefulWidget {
  const DispositionForm({super.key});

  @override
  ConsumerState<DispositionForm> createState() => _DispositionFormState();
}

class _DispositionFormState extends ConsumerState<DispositionForm> {
  late final TextEditingController _name;
  late final TextEditingController _note;
  late final TextEditingController _place;
  late final TextEditingController _reason;
  late final TextEditingController _salary;
  late final TextEditingController _location;
  var _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final session = ref.read(callSessionProvider);
    final draft = ref.read(dispositionDraftProvider);
    final sameCall =
        draft.callId != null && draft.callId == session.callRecordId;
    _name = TextEditingController(text: sameCall ? draft.candidateName : '');
    _note = TextEditingController(
      text: sameCall ? draft.note : (session.note ?? ''),
    );
    _place = TextEditingController(text: sameCall ? draft.interviewPlace : '');
    _reason = TextEditingController(text: sameCall ? draft.reason : '');
    _salary = TextEditingController(text: sameCall ? draft.expectedSalary : '');
    _location = TextEditingController(
      text: sameCall ? draft.preferredLocation : '',
    );
    for (final controller in [
      _name,
      _note,
      _place,
      _reason,
      _salary,
      _location,
    ]) {
      controller.addListener(_publishFields);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _note,
      _place,
      _reason,
      _salary,
      _location,
    ]) {
      controller.removeListener(_publishFields);
    }
    _name.dispose();
    _note.dispose();
    _place.dispose();
    _reason.dispose();
    _salary.dispose();
    _location.dispose();
    super.dispose();
  }

  void _publishFields() {
    if (!mounted) return;
    ref
        .read(dispositionDraftProvider.notifier)
        .setFields(
          note: _note.text,
          interviewPlace: _place.text,
          reason: _reason.text,
          expectedSalary: _salary.text,
          preferredLocation: _location.text,
          candidateName: _name.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(callSessionProvider);
    final draft = ref.watch(dispositionDraftProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final candidate = snapshot.candidateById(session.candidateId);
    final job = snapshot.jobById(session.jobId);
    final pending = ref.watch(handoffProvider).pending;
    final listed =
        candidate != null && candidate.id != UnlistedCall.candidateId;
    final askName =
        session.candidateId == UnlistedCall.candidateId && !session.revising;
    final typedName = draft.candidateName.trim();
    final typedCompany = draft.company.trim();
    final typedSource = dialerSourceLabel(draft.source).trim();
    final cancelled = session.outcome == CallOutcome.cancelled;
    final outcome = session.outcome ??
        (session.phase == CallPhase.dispositionRequired ||
                session.phase == CallPhase.ended
            ? CallOutcome.connected
            : null);
    final options = dispositionsFor(outcome);
    final text = Theme.of(context).textTheme;

    final summary = _Summary(
      name: listed
          ? candidate.name
          : (typedName.isNotEmpty
                ? typedName
                : (pending?.candidateName ?? 'Unknown number')),
      phone: listed
          ? candidate.phone
          : (session.dialedNumber ?? pending?.phone ?? 'No number'),
      role: job != null
          ? job.headline
          : _dialerRole(
              company: typedCompany,
              source: typedSource,
              pending: pending,
            ),
      outcome: session.recruiterReported
          ? '${session.outcome?.label ?? 'Call ended'} · Recruiter reported'
          : session.outcome?.label ?? 'Call ended',
      duration: _talkLabel(session),
    );
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (askName) ...[
          Text('Candidate name', style: text.titleSmall),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('candidate-name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            maxLength: 80,
            decoration: const InputDecoration(
              hintText: 'Name of the person you called',
            ),
          ),
          const SizedBox(height: 8),
          Text('Source', style: text.titleSmall),
          const SizedBox(height: 8),
          _SearchPicker(
            fieldKey: const ValueKey('candidate-source'),
            value: dialerSourceLabel(draft.source),
            hint: 'Select a source',
            searchHint: 'Search sources',
            options: approachSources,
            emptyLabel: 'No sources match that search.',
            onSelected: (value) {
              ref.read(dispositionDraftProvider.notifier).setSource(value);
            },
          ),
          const SizedBox(height: 8),
        ],
        Text('Call status', style: text.titleSmall),
        const SizedBox(height: 8),
        if (cancelled)
          Text(
            'This dial was cancelled before a conversation, so no disposition is required.',
            style: text.bodyMedium,
          )
        else ...[
          if (options.isEmpty)
            Text(
              'No call status is available for this call.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          else
            for (final option in options)
              _Choice(
                label: option.label,
                selected: draft.disposition == option,
                onTap: () {
                  ref
                      .read(dispositionDraftProvider.notifier)
                      .setDisposition(option);
                  setState(() => _error = null);
                },
              ),
          if (draft.disposition != null)
            _ContextFields(
              disposition: draft.disposition!,
              scheduledAt: draft.scheduledAt,
              interviewMode: draft.interviewMode,
              place: _place,
              reason: _reason,
              salary: _salary,
              location: _location,
              onPickTime: _pickSchedule,
              onMode: (mode) {
                ref
                    .read(dispositionDraftProvider.notifier)
                    .setInterviewMode(mode);
                setState(() => _error = null);
              },
            ),
        ],
        const SizedBox(height: 8),
        Text('Notes', style: text.titleSmall),
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 4,
          maxLength: 280,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Optional. Stays in this demo workspace.',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Text(
            _error!,
            style: text.bodySmall?.copyWith(color: AppColors.danger),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saving ? null : () => _save(andNext: false),
                child: const Text('Save'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : () => _save(andNext: true),
                child: const Text('Save & next'),
              ),
            ),
          ],
        ),
      ],
    );

    return ContentFrame(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          if (!wide) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Text(
                  session.revising
                      ? 'Update status'
                      : session.recruiterReported
                      ? 'Update call outcome'
                      : 'Log this call',
                  style: text.titleLarge,
                ),
                const SizedBox(height: 12),
                fields,
                const SizedBox(height: 16),
                summary,
              ],
            );
          }
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.revising
                      ? 'Update status'
                      : session.recruiterReported
                      ? 'Update call outcome'
                      : 'Log this call',
                  style: text.titleLarge,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 360, child: summary),
                      const SizedBox(width: 24),
                      Expanded(child: ListView(children: [fields])),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final existing = ref.read(dispositionDraftProvider).scheduledAt ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: existing,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 120)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(existing),
    );
    if (time == null || !mounted) return;
    ref
        .read(dispositionDraftProvider.notifier)
        .setScheduled(
          DateTime(date.year, date.month, date.day, time.hour, time.minute),
        );
    setState(() => _error = null);
  }

  Future<bool> _submit(DispositionDraft draft) {
    final disposition = draft.disposition;
    return ref.read(callSessionProvider.notifier).submitDisposition(
      disposition: disposition,
      note: draft.note,
      followUpAt: disposition == CallDisposition.callbackRequested
          ? draft.scheduledAt
          : null,
      scheduledAt: disposition?.needsSchedule == true ? draft.scheduledAt : null,
      scheduleMode: disposition == CallDisposition.interviewScheduled
          ? draft.interviewMode
          : null,
      schedulePlace: disposition == CallDisposition.interviewScheduled
          ? draft.interviewPlace
          : null,
      dispositionReason: disposition?.needsReason == true ? draft.reason : null,
      expectedSalary: disposition == CallDisposition.salaryIssue
          ? draft.expectedSalary
          : null,
      preferredLocation: disposition == CallDisposition.locationIssue
          ? draft.preferredLocation
          : null,
      candidateName: draft.candidateName,
      company: draft.company,
      source: draft.source,
    );
  }

  void _restoreDraft(DispositionDraft draft) {
    final notifier = ref.read(dispositionDraftProvider.notifier);
    if (draft.disposition != null) notifier.setDisposition(draft.disposition!);
    notifier.setFields(
      note: draft.note,
      interviewPlace: draft.interviewPlace,
      reason: draft.reason,
      expectedSalary: draft.expectedSalary,
      preferredLocation: draft.preferredLocation,
      candidateName: draft.candidateName,
      company: draft.company,
      source: draft.source,
    );
    if (draft.scheduledAt != null) notifier.setScheduled(draft.scheduledAt!);
    if (draft.interviewMode.isNotEmpty) {
      notifier.setInterviewMode(draft.interviewMode);
    }
  }

  Future<void> _save({required bool andNext}) async {
    if (_saving) return;
    _publishFields();
    final container = ProviderScope.containerOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final session = ref.read(callSessionProvider);
    final draft = ref.read(dispositionDraftProvider);
    final error = dispositionError(
      draft,
      dispositionRequired: session.outcome != CallOutcome.cancelled,
      now: DateTime.now(),
      nameRequired: session.candidateId == UnlistedCall.candidateId &&
          !session.revising,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final disposition = draft.disposition;
    var saved = await _submit(draft);
    if (!saved &&
        queueItemAlreadyClosed(
          container.read(callSessionProvider.notifier).portalError,
        )) {
      await _leaveClosedQueue(container, messenger);
      return;
    }
    if (!saved &&
        container.read(callSessionProvider).phase != CallPhase.completed) {
      final pendingCall = container.read(handoffProvider).pending;
      if (pendingCall != null) {
        container.read(handoffProvider.notifier).openStatusForm();
        _restoreDraft(draft);
        saved = await _submit(container.read(dispositionDraftProvider));
      }
    }
    if (!saved) {
      final portalError = container
          .read(callSessionProvider.notifier)
          .portalError;
      final logged =
          container.read(callSessionProvider).phase == CallPhase.completed;
      final message =
          portalError ??
          (logged
              ? 'This call is already logged.'
              : 'Finish the phone call, then choose a status.');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = message;
        });
      }
      messenger.showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    final sessionAfter = container.read(callSessionProvider);
    container.read(dispositionDraftProvider.notifier).clear();
    if (session.recruiterReported || sessionAfter.recruiterReported) {
      await container.read(handoffProvider.notifier).completeSaved();
    }
    final savedCandidateId = session.candidateId ?? sessionAfter.candidateId;
    final label = disposition?.label ?? 'Cancelled';
    final snapshot = container.read(mockRepositoryProvider);
    final dialList = container.read(queueDialListProvider);
    final next = andNext
        ? dialList?.nextAfter(snapshot, savedCandidateId ?? '')
        : null;
    if (andNext) {
      container.read(callSessionProvider.notifier).releaseToIdle();
    }
    final scheduled = snapshot.activities
        .where(
          (item) => item.id.startsWith(
            'fua_${session.callRecordId ?? sessionAfter.callRecordId}_',
          ),
        )
        .length;
    final followUp = scheduled == 0
        ? ''
        : ' $scheduled follow-up ${scheduled == 1 ? 'step is' : 'steps are'} on the local list. Nothing was sent.';
    final onServer = disposition == CallDisposition.callbackRequested
        ? ' It is on the Callbacks list.'
        : '';
    final message = next == null
        ? (andNext
              ? 'Saved · $label. No one else is waiting in this queue.$followUp$onServer'
              : 'Saved · $label.$followUp$onServer')
        : 'Saved · $label. ${next.name} is next. Tap Call when you are ready.$followUp$onServer';
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (next != null) {
      container
          .read(handoffProvider.notifier)
          .showNext(
            NextCandidatePrompt(
              candidateId: next.candidateId,
              jobId: next.jobId,
              name: next.name,
              phone: next.phone ?? '',
              jobTitle: next.jobTitle ?? '',
              company: next.company ?? '',
              portal: next.portal,
              waiting: dialList?.remaining(snapshot) ?? 0,
            ),
          );
    }
  }

  Future<void> _leaveClosedQueue(
    ProviderContainer container,
    ScaffoldMessengerState messenger,
  ) async {
    container.read(dispositionDraftProvider.notifier).clear();
    await container.read(handoffProvider.notifier).completeSaved();
    if (!mounted) return;
    container.read(callSessionProvider.notifier).reset();
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'This number is already closed. You can continue to the next call.',
        ),
      ),
    );
  }
}

String _dialerRole({
  required String company,
  required String? source,
  required PendingCallContext? pending,
}) {
  final typed = [
    company,
    source ?? '',
  ].where((part) => part.isNotEmpty).join(' · ');
  if (typed.isNotEmpty) return typed;
  if (pending == null || pending.jobTitle.isEmpty) return 'No job on this number';
  return '${pending.jobTitle}${pending.company.isEmpty ? '' : ' · ${pending.company}'}';
}

String _talkLabel(CallSession session) {
  final started = session.connectedAt;
  final ended = session.endedAt;
  if (started == null || ended == null || ended.isBefore(started)) {
    return session.recruiterReported ? 'Not available' : 'No talk time';
  }
  return formatTimer(ended.difference(started));
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.name,
    required this.phone,
    required this.role,
    required this.outcome,
    required this.duration,
  });

  final String name;
  final String phone;
  final String role;
  final String outcome;
  final String duration;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarInitials(initials: initialsFor(name), size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: text.titleMedium),
                    Text(
                      phone,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(role, style: text.bodyMedium),
          const SizedBox(height: 12),
          Text('Call outcome', style: text.bodySmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(label: outcome, tone: StatusTone.neutral),
              StatusChip(label: duration, tone: StatusTone.info),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContextFields extends StatelessWidget {
  const _ContextFields({
    required this.disposition,
    required this.scheduledAt,
    required this.interviewMode,
    required this.place,
    required this.reason,
    required this.salary,
    required this.location,
    required this.onPickTime,
    required this.onMode,
  });

  final CallDisposition disposition;
  final DateTime? scheduledAt;
  final String interviewMode;
  final TextEditingController place;
  final TextEditingController reason;
  final TextEditingController salary;
  final TextEditingController location;
  final VoidCallback onPickTime;
  final ValueChanged<String> onMode;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final when = scheduledAt;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (disposition.needsSchedule) ...[
            Text(
              disposition == CallDisposition.callbackRequested
                  ? 'Callback time'
                  : disposition == CallDisposition.schedule
                      ? 'Schedule time'
                      : 'Interview time',
              style: text.titleSmall,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onPickTime,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                when == null ? 'Choose date and time' : formatSchedule(when),
              ),
            ),
          ],
          if (disposition == CallDisposition.interviewScheduled) ...[
            const SizedBox(height: 12),
            Text('Mode', style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mode in interviewModes)
                  ChoiceChip(
                    label: Text(mode),
                    selected: interviewMode == mode,
                    onSelected: (_) => onMode(mode),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: place,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Location or meeting link',
              ),
            ),
          ],
          if (disposition.needsReason) ...[
            Text('Reason', style: text.titleSmall),
            const SizedBox(height: 8),
            TextField(
              controller: reason,
              minLines: 2,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Required'),
            ),
          ],
          if (disposition == CallDisposition.salaryIssue)
            TextField(
              controller: salary,
              decoration: const InputDecoration(
                labelText: 'Expected salary',
                hintText: '₹4.5 LPA',
              ),
            ),
          if (disposition == CallDisposition.locationIssue)
            TextField(
              controller: location,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Preferred location',
                hintText: 'Chennai',
              ),
            ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 20,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchPicker extends StatelessWidget {
  const _SearchPicker({
    required this.fieldKey,
    required this.value,
    required this.hint,
    required this.searchHint,
    required this.options,
    required this.emptyLabel,
    required this.onSelected,
    this.loading = false,
  });

  final Key fieldKey;
  final String value;
  final String hint;
  final String searchHint;
  final List<String> options;
  final String emptyLabel;
  final ValueChanged<String> onSelected;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final shown = value.trim();
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        key: fieldKey,
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    shown.isEmpty ? hint : shown,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: shown.isEmpty
                          ? AppColors.textMuted
                          : AppColors.text,
                    ),
                  ),
                ),
                if (loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.textMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => _OptionDialog(
        title: hint,
        searchHint: searchHint,
        options: options,
        selected: value,
        emptyLabel: emptyLabel,
      ),
    );
    if (picked == null || picked.trim().isEmpty) return;
    onSelected(picked);
  }
}

class _OptionDialog extends StatefulWidget {
  const _OptionDialog({
    required this.title,
    required this.searchHint,
    required this.options,
    required this.selected,
    required this.emptyLabel,
  });

  final String title;
  final String searchHint;
  final List<String> options;
  final String selected;
  final String emptyLabel;

  @override
  State<_OptionDialog> createState() => _OptionDialogState();
}

class _OptionDialogState extends State<_OptionDialog> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final shown = query.isEmpty
        ? widget.options
        : widget.options
              .where((option) => option.toLowerCase().contains(query))
              .toList();
    final text = Theme.of(context).textTheme;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: text.titleMedium),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('picker-search'),
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: shown.isEmpty
                    ? Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            widget.emptyLabel,
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView(
                        children: [
                          for (final option in shown)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(option),
                              trailing: option == widget.selected
                                  ? Icon(
                                      Icons.check,
                                      color: AppColors.primary,
                                    )
                                  : null,
                              onTap: () => Navigator.of(context).pop(option),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
