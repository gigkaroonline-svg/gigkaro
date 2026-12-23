import '../models/models.dart';
import 'demo_snapshot.dart';

abstract final class DemoIds {
  static const priya = 'rec_priya';
  static const arjun = 'rec_arjun';
  static const kavya = 'rec_kavya';
  static const rohan = 'rec_rohan';
  static const ananya = 'rec_ananya';
  static const vikram = 'rec_vikram';

  static const bde = 'job_bde';
  static const field = 'job_field';
  static const support = 'job_support';
  static const inside = 'job_inside';
  static const nurse = 'job_nurse';
}

class DemoSeed {
  static DemoSnapshot build({DateTime? now}) {
    final clock = now ?? DateTime.now();
    final calls = <CallRecord>[];
    final events = <CommunicationEvent>[];

    DateTime todayPast(int minutesAgo, {int guardMinutes = 0}) {
      final start = DateTime(clock.year, clock.month, clock.day);
      final earliest = start.add(Duration(minutes: guardMinutes));
      var moment = clock.subtract(Duration(minutes: minutesAgo));
      if (moment.isBefore(earliest)) {
        final window = clock.difference(earliest).inMinutes;
        if (window <= 1) {
          moment = clock.isBefore(earliest) ? clock : earliest;
        } else {
          final slot = 1 + (minutesAgo % window);
          moment = earliest.add(Duration(minutes: slot));
          if (moment.isAfter(clock)) moment = clock;
        }
      }
      if (moment.isAfter(clock)) moment = clock;
      return moment;
    }

    DateTime yesterdayAt(int hour, int minute) {
      final day = DateTime(
        clock.year,
        clock.month,
        clock.day,
      ).subtract(const Duration(days: 1));
      return DateTime(day.year, day.month, day.day, hour, minute);
    }

    DateTime tomorrowAt(int hour, int minute) {
      final day = DateTime(
        clock.year,
        clock.month,
        clock.day,
      ).add(const Duration(days: 1));
      return DateTime(day.year, day.month, day.day, hour, minute);
    }

    void addCall({
      required String id,
      required String recruiterId,
      required String candidateId,
      required String jobId,
      required DateTime endedAt,
      required CallOutcome outcome,
      CallDisposition? disposition,
      int talkMinutes = 0,
      String? note,
      bool incoming = false,
    }) {
      final connectedAt = outcome == CallOutcome.connected
          ? endedAt.subtract(Duration(minutes: talkMinutes))
          : null;
      var startedAt = (connectedAt ?? endedAt).subtract(
        const Duration(seconds: 25),
      );
      final dayStart = DateTime(endedAt.year, endedAt.month, endedAt.day);
      if (startedAt.isBefore(dayStart)) {
        startedAt = dayStart.add(const Duration(minutes: 1));
      }
      calls.add(
        CallRecord(
          id: id,
          recruiterId: recruiterId,
          candidateId: candidateId,
          jobId: jobId,
          startedAt: startedAt,
          connectedAt: connectedAt,
          endedAt: endedAt,
          outcome: outcome,
          disposition: disposition,
          note: note,
          incoming: incoming,
        ),
      );
      events.add(
        CommunicationEvent(
          id: 'evt_$id',
          recruiterId: recruiterId,
          candidateId: candidateId,
          channel: CommunicationChannel.call,
          summary: _summary(outcome, disposition, candidateId),
          occurredAt: endedAt,
        ),
      );
    }

    addCall(
      id: 'call_priya_01',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_meera',
      jobId: DemoIds.nurse,
      endedAt: todayPast(200, guardMinutes: 10),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interviewScheduled,
      talkMinutes: 7,
      note: 'Friday 11:00 AM at Horizon Hospitals, Adyar.',
    );
    addCall(
      id: 'call_priya_02',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_lakshmi',
      jobId: DemoIds.bde,
      endedAt: todayPast(170, guardMinutes: 12),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interested,
      talkMinutes: 9,
      note: 'Open to Northstar. Wants the salary band on WhatsApp later.',
    );
    addCall(
      id: 'call_priya_03',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_divya',
      jobId: DemoIds.support,
      endedAt: todayPast(140, guardMinutes: 8),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.callbackRequested,
      talkMinutes: 5,
      note: 'Asked for a call after her shift handover.',
    );
    addCall(
      id: 'call_priya_04',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_revathi',
      jobId: DemoIds.bde,
      endedAt: todayPast(110, guardMinutes: 6),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.notInterested,
      talkMinutes: 3,
      note: 'Happy with her current incentive plan.',
    );
    addCall(
      id: 'call_priya_05',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_joseph',
      jobId: DemoIds.bde,
      endedAt: todayPast(90, guardMinutes: 6),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.alreadyEmployed,
      talkMinutes: 4,
      note: 'Joined a bank sales role last week.',
    );
    addCall(
      id: 'call_priya_06',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_arun',
      jobId: DemoIds.bde,
      endedAt: todayPast(70),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );
    addCall(
      id: 'call_priya_07',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_vignesh',
      jobId: DemoIds.bde,
      endedAt: todayPast(50),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
      incoming: true,
    );
    addCall(
      id: 'call_priya_08',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_harish',
      jobId: DemoIds.field,
      endedAt: todayPast(35),
      outcome: CallOutcome.busy,
      disposition: CallDisposition.switchedOff,
    );
    addCall(
      id: 'call_priya_09',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_karthik',
      jobId: DemoIds.bde,
      endedAt: todayPast(18),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );

    for (final yesterday in <CallRecordSpec>[
      CallRecordSpec(
        'call_priya_y1',
        'cand_lakshmi',
        DemoIds.bde,
        10,
        15,
        CallOutcome.noAnswer,
        CallDisposition.notReachable,
      ),
      CallRecordSpec(
        'call_priya_y2',
        'cand_meera',
        DemoIds.nurse,
        11,
        5,
        CallOutcome.connected,
        CallDisposition.interested,
        talk: 6,
      ),
      CallRecordSpec(
        'call_priya_y3',
        'cand_revathi',
        DemoIds.bde,
        12,
        40,
        CallOutcome.busy,
        CallDisposition.switchedOff,
      ),
      CallRecordSpec(
        'call_priya_y4',
        'cand_joseph',
        DemoIds.bde,
        15,
        10,
        CallOutcome.noAnswer,
        CallDisposition.notReachable,
      ),
      CallRecordSpec(
        'call_priya_y5',
        'cand_harish',
        DemoIds.field,
        16,
        20,
        CallOutcome.connected,
        CallDisposition.callbackRequested,
        talk: 4,
      ),
    ]) {
      addCall(
        id: yesterday.id,
        recruiterId: DemoIds.priya,
        candidateId: yesterday.candidateId,
        jobId: yesterday.jobId,
        endedAt: yesterdayAt(yesterday.hour, yesterday.minute),
        outcome: yesterday.outcome,
        disposition: yesterday.disposition,
        talkMinutes: yesterday.talk,
      );
    }

    DateTime daysAgoAt(int days, int hour, int minute) {
      final day = DateTime(
        clock.year,
        clock.month,
        clock.day,
      ).subtract(Duration(days: days));
      return DateTime(day.year, day.month, day.day, hour, minute);
    }

    addCall(
      id: 'call_priya_w1',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_anjali',
      jobId: DemoIds.bde,
      endedAt: daysAgoAt(2, 10, 20),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interested,
      talkMinutes: 8,
      note: 'Still considering the Northstar role.',
    );
    addCall(
      id: 'call_priya_w2',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_farhan',
      jobId: DemoIds.nurse,
      endedAt: daysAgoAt(2, 15, 45),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );
    addCall(
      id: 'call_priya_m1',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_shruti',
      jobId: DemoIds.bde,
      endedAt: daysAgoAt(6, 11, 10),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.joined,
      talkMinutes: 6,
      note: 'Confirmed she joined Northstar this week.',
    );
    addCall(
      id: 'call_priya_m2',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_farhan',
      jobId: DemoIds.nurse,
      endedAt: daysAgoAt(6, 16, 5),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interviewScheduled,
      talkMinutes: 5,
    );

    addCall(
      id: 'call_arjun_01',
      recruiterId: DemoIds.arjun,
      candidateId: 'cand_faizan',
      jobId: DemoIds.field,
      endedAt: todayPast(130),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );
    addCall(
      id: 'call_arjun_02',
      recruiterId: DemoIds.arjun,
      candidateId: 'cand_nithya',
      jobId: DemoIds.field,
      endedAt: todayPast(80, guardMinutes: 8),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interested,
      talkMinutes: 6,
    );
    addCall(
      id: 'call_arjun_03',
      recruiterId: DemoIds.arjun,
      candidateId: 'cand_rahul',
      jobId: DemoIds.field,
      endedAt: todayPast(55),
      outcome: CallOutcome.busy,
      disposition: CallDisposition.switchedOff,
    );
    addCall(
      id: 'call_arjun_04',
      recruiterId: DemoIds.arjun,
      candidateId: 'cand_faizan',
      jobId: DemoIds.field,
      endedAt: todayPast(25),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );

    addCall(
      id: 'call_kavya_01',
      recruiterId: DemoIds.kavya,
      candidateId: 'cand_neha',
      jobId: DemoIds.support,
      endedAt: todayPast(160),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );
    addCall(
      id: 'call_kavya_02',
      recruiterId: DemoIds.kavya,
      candidateId: 'cand_aisha',
      jobId: DemoIds.support,
      endedAt: todayPast(120, guardMinutes: 8),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interested,
      talkMinutes: 6,
    );
    addCall(
      id: 'call_kavya_03',
      recruiterId: DemoIds.kavya,
      candidateId: 'cand_imran',
      jobId: DemoIds.support,
      endedAt: todayPast(95, guardMinutes: 6),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.notInterested,
      talkMinutes: 4,
    );
    addCall(
      id: 'call_kavya_04',
      recruiterId: DemoIds.kavya,
      candidateId: 'cand_neha',
      jobId: DemoIds.support,
      endedAt: todayPast(40, guardMinutes: 10),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.callbackRequested,
      talkMinutes: 8,
      note: 'Wants the follow-up in Telugu.',
    );
    addCall(
      id: 'call_kavya_05',
      recruiterId: DemoIds.kavya,
      candidateId: 'cand_imran',
      jobId: DemoIds.support,
      endedAt: todayPast(22),
      outcome: CallOutcome.busy,
      disposition: CallDisposition.switchedOff,
    );
    addCall(
      id: 'call_kavya_06',
      recruiterId: DemoIds.kavya,
      candidateId: 'cand_aisha',
      jobId: DemoIds.support,
      endedAt: todayPast(12),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );

    addCall(
      id: 'call_rohan_01',
      recruiterId: DemoIds.rohan,
      candidateId: 'cand_sneha',
      jobId: DemoIds.inside,
      endedAt: todayPast(100, guardMinutes: 8),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.callbackRequested,
      talkMinutes: 5,
    );
    addCall(
      id: 'call_rohan_02',
      recruiterId: DemoIds.rohan,
      candidateId: 'cand_pooja',
      jobId: DemoIds.inside,
      endedAt: todayPast(75),
      outcome: CallOutcome.noAnswer,
      disposition: CallDisposition.notReachable,
    );
    addCall(
      id: 'call_rohan_03',
      recruiterId: DemoIds.rohan,
      candidateId: 'cand_amit',
      jobId: DemoIds.inside,
      endedAt: todayPast(48),
      outcome: CallOutcome.busy,
      disposition: CallDisposition.switchedOff,
    );
    addCall(
      id: 'call_priya_y6',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_anjali',
      jobId: DemoIds.bde,
      endedAt: yesterdayAt(14, 20),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interested,
      talkMinutes: 8,
      note: 'Wants the Northstar brief before she resigns.',
    );
    addCall(
      id: 'call_priya_y7',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_farhan',
      jobId: DemoIds.nurse,
      endedAt: yesterdayAt(17, 5),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interviewScheduled,
      talkMinutes: 6,
      note: 'Booked for this morning. He did not arrive.',
    );
    addCall(
      id: 'call_priya_y8',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_shruti',
      jobId: DemoIds.support,
      endedAt: yesterdayAt(18, 40),
      outcome: CallOutcome.connected,
      disposition: CallDisposition.interested,
      talkMinutes: 5,
      note: 'Offer accepted. Confirm the joining date.',
    );

    events.addAll([
      CommunicationEvent(
        id: 'evt_note_aditi',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_aditi',
        channel: CommunicationChannel.note,
        summary:
            'Aditi looks like a fit for the Northstar BDE role. College ended in May.',
        occurredAt: todayPast(30),
      ),
      CommunicationEvent(
        id: 'evt_note_meera',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_meera',
        channel: CommunicationChannel.note,
        summary:
            'Meera mentioned a GNM certificate. Confirm the original at interview.',
        occurredAt: todayPast(190, guardMinutes: 10),
      ),
      CommunicationEvent(
        id: 'evt_note_neha',
        recruiterId: DemoIds.kavya,
        candidateId: 'cand_neha',
        channel: CommunicationChannel.whatsApp,
        summary: 'Logged a field note for Neha: she prefers afternoon calls.',
        occurredAt: todayPast(38),
      ),
    ]);

    return DemoSnapshot(
      recruiters: _recruiters,
      candidates: _candidates,
      jobs: _jobs,
      calls: calls,
      callbacks: [
        Callback(
          id: 'cb_divya',
          recruiterId: DemoIds.priya,
          candidateId: 'cand_divya',
          jobId: DemoIds.support,
          dueAt: clock.subtract(const Duration(minutes: 35)),
          reason: 'Asked for a call after her shift handover.',
          status: CallbackStatus.open,
        ),
        Callback(
          id: 'cb_vignesh',
          recruiterId: DemoIds.priya,
          candidateId: 'cand_vignesh',
          jobId: DemoIds.bde,
          dueAt: clock.add(const Duration(minutes: 40)),
          reason: 'In class until then.',
          status: CallbackStatus.open,
        ),
        Callback(
          id: 'cb_arun',
          recruiterId: DemoIds.priya,
          candidateId: 'cand_arun',
          jobId: DemoIds.bde,
          dueAt: clock.add(const Duration(hours: 3)),
          reason: 'No answer on the first try.',
          status: CallbackStatus.open,
        ),
        Callback(
          id: 'cb_meera',
          recruiterId: DemoIds.priya,
          candidateId: 'cand_meera',
          jobId: DemoIds.nurse,
          dueAt: tomorrowAt(10, 0),
          reason: 'Confirm the Friday interview at Horizon Hospitals.',
          status: CallbackStatus.open,
        ),
        Callback(
          id: 'cb_neha',
          recruiterId: DemoIds.kavya,
          candidateId: 'cand_neha',
          jobId: DemoIds.support,
          dueAt: clock.subtract(const Duration(minutes: 20)),
          reason: 'Requested a Telugu follow-up.',
          status: CallbackStatus.open,
        ),
        Callback(
          id: 'cb_sneha',
          recruiterId: DemoIds.rohan,
          candidateId: 'cand_sneha',
          jobId: DemoIds.inside,
          dueAt: clock.add(const Duration(hours: 2)),
          reason: 'Free after a client visit.',
          status: CallbackStatus.open,
        ),
        Callback(
          id: 'cb_faizan',
          recruiterId: DemoIds.arjun,
          candidateId: 'cand_faizan',
          jobId: DemoIds.field,
          dueAt: tomorrowAt(16, 0),
          reason: 'Asked to be called after his current route.',
          status: CallbackStatus.open,
        ),
      ],
      sessions: [
        ActivitySession(
          id: 'ses_priya',
          recruiterId: DemoIds.priya,
          signedInAt: todayPast(240),
          lastActiveAt: clock.subtract(const Duration(minutes: 2)),
          presence: Presence.online,
        ),
        ActivitySession(
          id: 'ses_arjun',
          recruiterId: DemoIds.arjun,
          signedInAt: todayPast(210),
          lastActiveAt: clock.subtract(const Duration(minutes: 1)),
          presence: Presence.onCall,
        ),
        ActivitySession(
          id: 'ses_kavya',
          recruiterId: DemoIds.kavya,
          signedInAt: todayPast(180),
          lastActiveAt: clock.subtract(const Duration(minutes: 6)),
          presence: Presence.online,
        ),
        ActivitySession(
          id: 'ses_rohan',
          recruiterId: DemoIds.rohan,
          signedInAt: todayPast(300),
          lastActiveAt: clock.subtract(const Duration(minutes: 40)),
          presence: Presence.away,
        ),
        ActivitySession(
          id: 'ses_ananya',
          recruiterId: DemoIds.ananya,
          signedInAt: todayPast(260),
          lastActiveAt: clock.subtract(const Duration(minutes: 4)),
          presence: Presence.online,
        ),
        ActivitySession(
          id: 'ses_vikram',
          recruiterId: DemoIds.vikram,
          signedInAt: todayPast(90),
          lastActiveAt: clock.subtract(const Duration(minutes: 12)),
          presence: Presence.online,
        ),
      ],
      communications: events,
      rules: _rules,
      activities: _activities(clock),
      queues: _queues(clock),
      targets: const [
        DailyTarget(
          recruiterId: DemoIds.priya,
          calls: 40,
          talkMinutes: 90,
          interviews: 4,
        ),
        DailyTarget(
          recruiterId: DemoIds.arjun,
          calls: 30,
          talkMinutes: 60,
          interviews: 3,
        ),
        DailyTarget(
          recruiterId: DemoIds.kavya,
          calls: 30,
          talkMinutes: 60,
          interviews: 3,
        ),
        DailyTarget(
          recruiterId: DemoIds.rohan,
          calls: 25,
          talkMinutes: 45,
          interviews: 2,
        ),
      ],
    );
  }
}

class CallRecordSpec {
  const CallRecordSpec(
    this.id,
    this.candidateId,
    this.jobId,
    this.hour,
    this.minute,
    this.outcome,
    this.disposition, {
    this.talk = 0,
  });

  final String id;
  final String candidateId;
  final String jobId;
  final int hour;
  final int minute;
  final CallOutcome outcome;
  final CallDisposition disposition;
  final int talk;
}

String _summary(
  CallOutcome outcome,
  CallDisposition? disposition,
  String candidateId,
) {
  final name = _candidateNames[candidateId] ?? 'Candidate';
  final base = switch (outcome) {
    CallOutcome.connected => 'Spoke with $name',
    CallOutcome.busy => '$name was busy',
    CallOutcome.noAnswer => 'No answer from $name',
    CallOutcome.failed => 'Call to $name failed',
    CallOutcome.unreachable => 'Could not reach $name',
    CallOutcome.cancelled => 'Cancelled the call to $name',
  };
  if (disposition == null) return base;
  return '$base · ${disposition.label}';
}

const _candidateNames = {
  'cand_aditi': 'Aditi Krishnan',
  'cand_karthik': 'Karthik Subramanian',
  'cand_harish': 'Harish Babu',
  'cand_lakshmi': 'Lakshmi Narayan',
  'cand_arun': 'Arun Prakash',
  'cand_vignesh': 'Vignesh Kumar',
  'cand_revathi': 'Revathi Sundaram',
  'cand_joseph': 'Joseph Fernandes',
  'cand_divya': 'Divya Menon',
  'cand_meera': 'Meera Iyer',
  'cand_faizan': 'Mohammed Faizan',
  'cand_nithya': 'Nithya Rao',
  'cand_rahul': 'Rahul Verma',
  'cand_neha': 'Neha Gupta',
  'cand_aisha': 'Aisha Khan',
  'cand_imran': 'Imran Qureshi',
  'cand_sneha': 'Sneha Patil',
  'cand_pooja': 'Pooja Joshi',
  'cand_amit': 'Amit Kulkarni',
  'cand_deepa': 'Deepa Natarajan',
  'cand_salim': 'Salim Ahmed',
  'cand_kiran': 'Kiran Deshmukh',
  'cand_anjali': 'Anjali Menon',
  'cand_farhan': 'Farhan Sheikh',
  'cand_shruti': 'Shruti Pillai',
};

const _recruiters = [
  Recruiter(
    id: DemoIds.priya,
    name: 'Priya Nair',
    email: 'priya.nair@earlyjobs.demo',
    city: 'Chennai',
    title: 'Senior Recruiter',
    role: RecruiterRole.recruiter,
    orgLevel: OrgLevel.hr,
    teamName: 'South Pod',
    managerId: DemoIds.ananya,
    desk: HiringDesk.hm,
    isSignedInPersona: true,
  ),
  Recruiter(
    id: DemoIds.arjun,
    name: 'Arjun Mehta',
    email: 'arjun.mehta@earlyjobs.demo',
    city: 'Bengaluru',
    title: 'Recruiter',
    role: RecruiterRole.recruiter,
    orgLevel: OrgLevel.hr,
    teamName: 'South Pod',
    managerId: DemoIds.ananya,
    desk: HiringDesk.shm,
    isSignedInPersona: false,
  ),
  Recruiter(
    id: DemoIds.kavya,
    name: 'Kavya Reddy',
    email: 'kavya.reddy@earlyjobs.demo',
    city: 'Hyderabad',
    title: 'Recruiter',
    role: RecruiterRole.recruiter,
    orgLevel: OrgLevel.hr,
    teamName: 'South Pod',
    managerId: DemoIds.ananya,
    desk: HiringDesk.hm,
    isSignedInPersona: false,
  ),
  Recruiter(
    id: DemoIds.rohan,
    name: 'Rohan Iyer',
    email: 'rohan.iyer@earlyjobs.demo',
    city: 'Pune',
    title: 'Recruiter',
    role: RecruiterRole.recruiter,
    orgLevel: OrgLevel.hr,
    teamName: 'South Pod',
    managerId: DemoIds.ananya,
    desk: HiringDesk.shm,
    isSignedInPersona: false,
  ),
  Recruiter(
    id: DemoIds.ananya,
    name: 'Ananya Sharma',
    email: 'ananya.sharma@earlyjobs.demo',
    city: 'Chennai',
    title: 'Talent Manager',
    role: RecruiterRole.manager,
    orgLevel: OrgLevel.shm,
    teamName: 'South Pod',
    managerId: DemoIds.vikram,
    isSignedInPersona: true,
  ),
  Recruiter(
    id: DemoIds.vikram,
    name: 'Vikram Desai',
    email: 'vikram.desai@earlyjobs.demo',
    city: 'Mumbai',
    title: 'Talent Lead',
    role: RecruiterRole.manager,
    orgLevel: OrgLevel.branch,
    teamName: 'GigKaro',
    isSignedInPersona: false,
  ),
];

const _jobs = [
  Job(
    id: DemoIds.bde,
    title: 'Business Development Executive',
    company: 'Northstar Logistics',
    city: 'Chennai',
    employmentType: 'Full-time',
    openings: 12,
    shift: 'Day shift',
    experienceLabel: '0–2 years',
    salaryBand: '₹3.0–4.2 LPA',
  ),
  Job(
    id: DemoIds.field,
    title: 'Field Sales Executive',
    company: 'Veda Insurance',
    city: 'Bengaluru',
    employmentType: 'Full-time',
    openings: 8,
    shift: 'Field',
    experienceLabel: '1–3 years',
    salaryBand: '₹3.2–4.8 LPA + incentives',
  ),
  Job(
    id: DemoIds.support,
    title: 'Customer Support Associate',
    company: 'Coastline BPO',
    city: 'Hyderabad',
    employmentType: 'Full-time',
    openings: 20,
    shift: 'Rotational',
    experienceLabel: '0–2 years',
    salaryBand: '₹2.4–3.1 LPA',
  ),
  Job(
    id: DemoIds.inside,
    title: 'Inside Sales Associate',
    company: 'Saffron EdTech',
    city: 'Pune',
    employmentType: 'Full-time',
    openings: 6,
    shift: 'Day shift',
    experienceLabel: '0–2 years',
    salaryBand: '₹3.0–4.0 LPA',
  ),
  Job(
    id: DemoIds.nurse,
    title: 'Staff Nurse',
    company: 'Horizon Hospitals',
    city: 'Chennai',
    employmentType: 'Full-time',
    openings: 5,
    shift: 'Rotational',
    experienceLabel: '1–4 years',
    salaryBand: '₹2.8–3.6 LPA',
  ),
];

const _candidates = [
  Candidate(
    id: 'cand_aditi',
    name: 'Aditi Krishnan',
    phone: '+91 98450 22118',
    city: 'Chennai',
    email: 'aditi.krishnan@mail.demo',
    experienceMonths: 14,
    currentTitle: 'Campus hire, B.Com',
    noticePeriod: 'Immediate',
    skills: ['Communication', 'Excel', 'Tamil', 'English'],
    source: 'Naukri',
  ),
  Candidate(
    id: 'cand_karthik',
    name: 'Karthik Subramanian',
    phone: '+91 94440 88211',
    city: 'Chennai',
    email: 'karthik.subramanian@mail.demo',
    experienceMonths: 28,
    currentTitle: 'Store supervisor',
    noticePeriod: '30 days',
    skills: ['Retail', 'Team handling', 'Tamil'],
    source: 'Referral',
  ),
  Candidate(
    id: 'cand_harish',
    name: 'Harish Babu',
    phone: '+91 98840 11927',
    city: 'Chennai',
    email: 'harish.babu@mail.demo',
    experienceMonths: 36,
    currentTitle: 'Field collection executive',
    noticePeriod: '15 days',
    skills: ['Field sales', 'Two-wheeler', 'Tamil'],
    source: 'Apna',
  ),
  Candidate(
    id: 'cand_lakshmi',
    name: 'Lakshmi Narayan',
    phone: '+91 94431 22870',
    city: 'Chennai',
    email: 'lakshmi.narayan@mail.demo',
    experienceMonths: 18,
    currentTitle: 'Telecaller',
    noticePeriod: 'Immediate',
    skills: ['Hindi', 'English', 'Calling'],
    source: 'Walk-in',
  ),
  Candidate(
    id: 'cand_arun',
    name: 'Arun Prakash',
    phone: '+91 98940 66112',
    city: 'Coimbatore',
    email: 'arun.prakash@mail.demo',
    experienceMonths: 11,
    currentTitle: 'Sales intern',
    noticePeriod: 'Immediate',
    skills: ['English', 'Tamil'],
    source: 'Campus',
  ),
  Candidate(
    id: 'cand_vignesh',
    name: 'Vignesh Kumar',
    phone: '+91 99522 44190',
    city: 'Madurai',
    email: 'vignesh.kumar@mail.demo',
    experienceMonths: 6,
    currentTitle: 'Part-time retail associate',
    noticePeriod: 'Immediate',
    skills: ['Tamil', 'English'],
    source: 'Campus',
  ),
  Candidate(
    id: 'cand_revathi',
    name: 'Revathi Sundaram',
    phone: '+91 98416 55320',
    city: 'Chennai',
    email: 'revathi.sundaram@mail.demo',
    experienceMonths: 40,
    currentTitle: 'Insurance advisor',
    noticePeriod: '30 days',
    skills: ['Insurance', 'Tamil', 'Hindi'],
    source: 'Naukri',
  ),
  Candidate(
    id: 'cand_joseph',
    name: 'Joseph Fernandes',
    phone: '+91 98841 22076',
    city: 'Chennai',
    email: 'joseph.fernandes@mail.demo',
    experienceMonths: 52,
    currentTitle: 'Senior sales executive',
    noticePeriod: 'Serving notice',
    skills: ['B2B sales', 'English'],
    source: 'Referral',
  ),
  Candidate(
    id: 'cand_divya',
    name: 'Divya Menon',
    phone: '+91 97444 22018',
    city: 'Chennai',
    email: 'divya.menon@mail.demo',
    experienceMonths: 20,
    currentTitle: 'Customer support associate',
    noticePeriod: '15 days',
    skills: ['Malayalam', 'English', 'Voice process'],
    source: 'WhatsApp lead',
  ),
  Candidate(
    id: 'cand_meera',
    name: 'Meera Iyer',
    phone: '+91 98401 77820',
    city: 'Chennai',
    email: 'meera.iyer@mail.demo',
    experienceMonths: 24,
    currentTitle: 'Staff nurse',
    noticePeriod: '30 days',
    skills: ['GNM', 'English', 'Tamil'],
    source: 'Referral',
  ),
  Candidate(
    id: 'cand_faizan',
    name: 'Mohammed Faizan',
    phone: '+91 99001 44820',
    city: 'Bengaluru',
    email: 'mohammed.faizan@mail.demo',
    experienceMonths: 30,
    currentTitle: 'Field sales executive',
    noticePeriod: '15 days',
    skills: ['Kannada', 'Hindi', 'Field sales'],
    source: 'Apna',
  ),
  Candidate(
    id: 'cand_nithya',
    name: 'Nithya Rao',
    phone: '+91 97410 22865',
    city: 'Bengaluru',
    email: 'nithya.rao@mail.demo',
    experienceMonths: 16,
    currentTitle: 'Retail promoter',
    noticePeriod: 'Immediate',
    skills: ['Kannada', 'English'],
    source: 'Walk-in',
  ),
  Candidate(
    id: 'cand_rahul',
    name: 'Rahul Verma',
    phone: '+91 98733 45019',
    city: 'Bengaluru',
    email: 'rahul.verma@mail.demo',
    experienceMonths: 22,
    currentTitle: 'Inside sales executive',
    noticePeriod: '30 days',
    skills: ['Hindi', 'English', 'CRM'],
    source: 'Naukri',
  ),
  Candidate(
    id: 'cand_neha',
    name: 'Neha Gupta',
    phone: '+91 98111 67024',
    city: 'Hyderabad',
    email: 'neha.gupta@mail.demo',
    experienceMonths: 12,
    currentTitle: 'Support associate',
    noticePeriod: 'Immediate',
    skills: ['Hindi', 'English', 'Telugu'],
    source: 'Naukri',
  ),
  Candidate(
    id: 'cand_aisha',
    name: 'Aisha Khan',
    phone: '+91 97654 33120',
    city: 'Hyderabad',
    email: 'aisha.khan@mail.demo',
    experienceMonths: 27,
    currentTitle: 'BPO executive',
    noticePeriod: '30 days',
    skills: ['Voice', 'Hindi', 'English'],
    source: 'Apna',
  ),
  Candidate(
    id: 'cand_imran',
    name: 'Imran Qureshi',
    phone: '+91 98490 55231',
    city: 'Hyderabad',
    email: 'imran.qureshi@mail.demo',
    experienceMonths: 33,
    currentTitle: 'Voice process team lead',
    noticePeriod: '45 days',
    skills: ['People management', 'Hindi'],
    source: 'Referral',
  ),
  Candidate(
    id: 'cand_sneha',
    name: 'Sneha Patil',
    phone: '+91 98220 11843',
    city: 'Pune',
    email: 'sneha.patil@mail.demo',
    experienceMonths: 19,
    currentTitle: 'Inside sales associate',
    noticePeriod: '15 days',
    skills: ['Marathi', 'Hindi', 'Calling'],
    source: 'Naukri',
  ),
  Candidate(
    id: 'cand_pooja',
    name: 'Pooja Joshi',
    phone: '+91 99201 77463',
    city: 'Pune',
    email: 'pooja.joshi@mail.demo',
    experienceMonths: 8,
    currentTitle: 'Fresher, BBA',
    noticePeriod: 'Immediate',
    skills: ['English', 'Excel'],
    source: 'Campus',
  ),
  Candidate(
    id: 'cand_amit',
    name: 'Amit Kulkarni',
    phone: '+91 98811 20457',
    city: 'Pune',
    email: 'amit.kulkarni@mail.demo',
    experienceMonths: 44,
    currentTitle: 'Senior caller',
    noticePeriod: 'Serving notice',
    skills: ['Inside sales', 'Marathi', 'Hindi'],
    source: 'Referral',
  ),
  Candidate(
    id: 'cand_deepa',
    name: 'Deepa Natarajan',
    phone: '+91 99440 11823',
    city: 'Tiruchirappalli',
    email: 'deepa.natarajan@mail.demo',
    experienceMonths: 15,
    currentTitle: 'Sales associate',
    noticePeriod: 'Immediate',
    skills: ['Tamil', 'Retail'],
    source: 'Walk-in',
  ),
  Candidate(
    id: 'cand_salim',
    name: 'Salim Ahmed',
    phone: '+91 98941 66220',
    city: 'Vellore',
    email: 'salim.ahmed@mail.demo',
    experienceMonths: 21,
    currentTitle: 'Field executive',
    noticePeriod: '15 days',
    skills: ['Tamil', 'Field sales'],
    source: 'Apna',
  ),
  Candidate(
    id: 'cand_kiran',
    name: 'Kiran Deshmukh',
    phone: '+91 97631 44028',
    city: 'Nagpur',
    email: 'kiran.deshmukh@mail.demo',
    experienceMonths: 17,
    currentTitle: 'Support fresher',
    noticePeriod: 'Immediate',
    skills: ['Hindi', 'Marathi'],
    source: 'Campus',
  ),
  Candidate(
    id: 'cand_anjali',
    name: 'Anjali Menon',
    phone: '+91 98402 11876',
    city: 'Chennai',
    email: 'anjali.menon@mail.demo',
    experienceMonths: 18,
    currentTitle: 'Sales coordinator',
    noticePeriod: '30 days',
    skills: ['English', 'Tamil', 'Excel'],
    source: 'Naukri',
  ),
  Candidate(
    id: 'cand_farhan',
    name: 'Farhan Sheikh',
    phone: '+91 98840 77215',
    city: 'Chennai',
    email: 'farhan.sheikh@mail.demo',
    experienceMonths: 26,
    currentTitle: 'Ward assistant',
    noticePeriod: '15 days',
    skills: ['Patient care', 'Tamil', 'English'],
    source: 'Walk-in',
  ),
  Candidate(
    id: 'cand_shruti',
    name: 'Shruti Pillai',
    phone: '+91 97444 90312',
    city: 'Chennai',
    email: 'shruti.pillai@mail.demo',
    experienceMonths: 22,
    currentTitle: 'Customer support associate',
    noticePeriod: 'Serving notice',
    skills: ['Malayalam', 'English', 'Voice process'],
    source: 'Referral',
  ),
];

const _rules = [
  FollowUpRule(
    id: 'rule_interested',
    name: 'Interested → JD and interview reminder',
    trigger: CallDisposition.interested,
    maxAttempts: 2,
    steps: [
      FollowUpStep(
        id: 'step_interested_wa',
        action: FollowUpAction.whatsAppJd,
        delay: Duration(minutes: 15),
      ),
      FollowUpStep(
        id: 'step_interested_reminder',
        action: FollowUpAction.interviewReminder,
        delay: Duration(hours: 20),
      ),
    ],
  ),
  FollowUpRule(
    id: 'rule_no_answer',
    name: 'Not reachable retry',
    trigger: CallDisposition.notReachable,
    maxAttempts: 3,
    steps: [
      FollowUpStep(
        id: 'step_nr_retry',
        action: FollowUpAction.scheduleCall,
        delay: Duration(hours: 2),
      ),
      FollowUpStep(
        id: 'step_nr_wa',
        action: FollowUpAction.whatsAppJd,
        delay: Duration(hours: 1),
      ),
      FollowUpStep(
        id: 'step_nr_next_day',
        action: FollowUpAction.scheduleCall,
        delay: Duration(hours: 20),
      ),
    ],
  ),
  FollowUpRule(
    id: 'rule_busy',
    name: 'Switched off retry',
    trigger: CallDisposition.switchedOff,
    maxAttempts: 3,
    steps: [
      FollowUpStep(
        id: 'step_off_retry',
        action: FollowUpAction.scheduleCall,
        delay: Duration(hours: 2),
      ),
    ],
  ),
  FollowUpRule(
    id: 'rule_callback',
    name: 'Requested callback',
    trigger: CallDisposition.callbackRequested,
    maxAttempts: 2,
    steps: [
      FollowUpStep(
        id: 'step_callback',
        action: FollowUpAction.createCallback,
        delay: Duration(hours: 4),
      ),
    ],
  ),
  FollowUpRule(
    id: 'rule_interview',
    name: 'Interview reminder',
    trigger: CallDisposition.interviewScheduled,
    maxAttempts: 2,
    steps: [
      FollowUpStep(
        id: 'step_interview',
        action: FollowUpAction.interviewReminder,
        delay: Duration(hours: 20),
      ),
    ],
  ),
];

List<FollowUpActivity> _activities(DateTime clock) {
  final window = const CallingWindow();
  return [
    FollowUpActivity(
      id: 'fua_lakshmi_wa',
      ruleId: 'rule_interested',
      stepId: 'step_interested_wa',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_lakshmi',
      jobId: DemoIds.bde,
      action: FollowUpAction.whatsAppJd,
      dueAt: window.place(clock.add(const Duration(minutes: 30))),
      status: FollowUpActivityStatus.pending,
      detail: whatsAppJdPreview(
        candidateName: 'Lakshmi Narayan',
        recruiterName: 'Priya Nair',
        jobTitle: 'Business Development Executive',
        company: 'Northstar Logistics',
        city: 'Chennai',
        salary: '₹3.0–4.2 LPA',
      ),
    ),
    FollowUpActivity(
      id: 'fua_karthik_retry',
      ruleId: 'rule_no_answer',
      stepId: 'step_nr_retry',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_karthik',
      jobId: DemoIds.bde,
      action: FollowUpAction.scheduleCall,
      dueAt: window.place(clock.add(const Duration(hours: 2))),
      status: FollowUpActivityStatus.pending,
      detail:
          'Another call will be offered in the queue when this step is simulated. Nothing is dialed automatically.',
    ),
    FollowUpActivity(
      id: 'fua_meera_reminder',
      ruleId: 'rule_interested',
      stepId: 'step_interested_reminder',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_meera',
      jobId: DemoIds.nurse,
      action: FollowUpAction.interviewReminder,
      dueAt: clock.subtract(const Duration(hours: 3)),
      status: FollowUpActivityStatus.simulated,
      detail:
          'Interview reminder preview for Meera Iyer. Not sent to the candidate.',
    ),
    FollowUpActivity(
      id: 'fua_revathi_cancel',
      ruleId: 'rule_interested',
      stepId: 'step_interested_wa',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_revathi',
      jobId: DemoIds.bde,
      action: FollowUpAction.whatsAppJd,
      dueAt: clock.subtract(const Duration(hours: 5)),
      status: FollowUpActivityStatus.cancelled,
      detail: 'Preview only. This message was not sent.',
    ),
    FollowUpActivity(
      id: 'fua_arun_failed',
      ruleId: 'rule_no_answer',
      stepId: 'step_nr_wa',
      recruiterId: DemoIds.priya,
      candidateId: 'cand_arun',
      jobId: DemoIds.bde,
      action: FollowUpAction.whatsAppJd,
      dueAt: clock.subtract(const Duration(days: 1)),
      status: FollowUpActivityStatus.failedPreview,
      detail: whatsAppJdPreview(
        candidateName: 'Arun Prakash',
        recruiterName: 'Priya Nair',
        jobTitle: 'Business Development Executive',
        company: 'Northstar Logistics',
        city: 'Chennai',
        salary: '₹3.0–4.2 LPA',
      ),
      failureReason: 'Outside the calling window. Nothing was sent or dialed.',
    ),
  ];
}

List<CallingQueue> _queues(DateTime clock) {
  final tomorrowMorning = DateTime(
    clock.year,
    clock.month,
    clock.day,
  ).add(const Duration(days: 1, hours: 10));

  QueueEntry entry(
    String id,
    String candidateId,
    int priority,
    QueueEntryStatus status,
    int attempts,
    QueueCategory category, {
    Duration? nextIn,
    DateTime? nextAt,
    Duration appliedAgo = const Duration(days: 3),
  }) {
    return QueueEntry(
      id: id,
      candidateId: candidateId,
      priority: priority,
      status: status,
      attemptCount: attempts,
      category: category,
      appliedAt: clock.subtract(appliedAgo),
      nextAttemptAt: nextAt ?? (nextIn == null ? null : clock.add(nextIn)),
    );
  }

  return [
    CallingQueue(
      id: 'queue_priya_bde',
      name: 'Chennai BDE',
      recruiterId: DemoIds.priya,
      jobId: DemoIds.bde,
      entries: [
        entry(
          'qe_aditi',
          'cand_aditi',
          1,
          QueueEntryStatus.waiting,
          0,
          QueueCategory.newApplications,
          appliedAgo: const Duration(days: 1),
        ),
        entry(
          'qe_karthik',
          'cand_karthik',
          2,
          QueueEntryStatus.waiting,
          1,
          QueueCategory.notReachable,
          nextIn: const Duration(hours: 4),
          appliedAgo: const Duration(days: 8),
        ),
        entry(
          'qe_arun',
          'cand_arun',
          3,
          QueueEntryStatus.waiting,
          1,
          QueueCategory.aiQualified,
          appliedAgo: const Duration(days: 2),
        ),
        entry(
          'qe_vignesh',
          'cand_vignesh',
          4,
          QueueEntryStatus.callbackScheduled,
          1,
          QueueCategory.callbacks,
          nextIn: const Duration(minutes: 40),
          appliedAgo: const Duration(days: 4),
        ),
        entry(
          'qe_anjali',
          'cand_anjali',
          5,
          QueueEntryStatus.waiting,
          1,
          QueueCategory.interested,
          appliedAgo: const Duration(days: 7),
        ),
        entry(
          'qe_lakshmi',
          'cand_lakshmi',
          6,
          QueueEntryStatus.completed,
          1,
          QueueCategory.interested,
          appliedAgo: const Duration(days: 6),
        ),
        entry(
          'qe_revathi',
          'cand_revathi',
          7,
          QueueEntryStatus.completed,
          1,
          QueueCategory.newApplications,
          appliedAgo: const Duration(days: 5),
        ),
        entry(
          'qe_joseph',
          'cand_joseph',
          8,
          QueueEntryStatus.completed,
          1,
          QueueCategory.newApplications,
          appliedAgo: const Duration(days: 9),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_priya_field',
      name: 'Chennai field',
      recruiterId: DemoIds.priya,
      jobId: DemoIds.field,
      entries: [
        entry(
          'qe_harish',
          'cand_harish',
          1,
          QueueEntryStatus.waiting,
          1,
          QueueCategory.hotLeads,
          appliedAgo: const Duration(days: 5),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_priya_support',
      name: 'Chennai support',
      recruiterId: DemoIds.priya,
      jobId: DemoIds.support,
      entries: [
        entry(
          'qe_divya',
          'cand_divya',
          1,
          QueueEntryStatus.callbackScheduled,
          1,
          QueueCategory.callbacks,
          nextIn: const Duration(minutes: -35),
          appliedAgo: const Duration(days: 3),
        ),
        entry(
          'qe_shruti',
          'cand_shruti',
          2,
          QueueEntryStatus.callbackScheduled,
          1,
          QueueCategory.joiningFollowUps,
          nextAt: tomorrowMorning,
          appliedAgo: const Duration(days: 12),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_priya_nurse',
      name: 'Chennai nursing',
      recruiterId: DemoIds.priya,
      jobId: DemoIds.nurse,
      entries: [
        entry(
          'qe_meera',
          'cand_meera',
          1,
          QueueEntryStatus.callbackScheduled,
          1,
          QueueCategory.interviewFollowUps,
          nextAt: tomorrowMorning,
          appliedAgo: const Duration(days: 10),
        ),
        entry(
          'qe_farhan',
          'cand_farhan',
          2,
          QueueEntryStatus.waiting,
          2,
          QueueCategory.interviewNoShows,
          appliedAgo: const Duration(days: 9),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_arjun_field',
      name: 'Bengaluru field',
      recruiterId: DemoIds.arjun,
      jobId: DemoIds.field,
      entries: [
        entry(
          'qe_faizan',
          'cand_faizan',
          1,
          QueueEntryStatus.waiting,
          2,
          QueueCategory.notReachable,
          appliedAgo: const Duration(days: 6),
        ),
        entry(
          'qe_nithya',
          'cand_nithya',
          2,
          QueueEntryStatus.completed,
          1,
          QueueCategory.interested,
          appliedAgo: const Duration(days: 4),
        ),
        entry(
          'qe_rahul',
          'cand_rahul',
          3,
          QueueEntryStatus.waiting,
          1,
          QueueCategory.hotLeads,
          appliedAgo: const Duration(days: 2),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_kavya_support',
      name: 'Hyderabad support',
      recruiterId: DemoIds.kavya,
      jobId: DemoIds.support,
      entries: [
        entry(
          'qe_neha',
          'cand_neha',
          1,
          QueueEntryStatus.callbackScheduled,
          2,
          QueueCategory.callbacks,
          appliedAgo: const Duration(days: 5),
        ),
        entry(
          'qe_aisha',
          'cand_aisha',
          2,
          QueueEntryStatus.waiting,
          2,
          QueueCategory.interested,
          appliedAgo: const Duration(days: 3),
        ),
        entry(
          'qe_imran',
          'cand_imran',
          3,
          QueueEntryStatus.completed,
          2,
          QueueCategory.newApplications,
          appliedAgo: const Duration(days: 8),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_rohan_inside',
      name: 'Pune inside sales',
      recruiterId: DemoIds.rohan,
      jobId: DemoIds.inside,
      entries: [
        entry(
          'qe_sneha',
          'cand_sneha',
          1,
          QueueEntryStatus.callbackScheduled,
          1,
          QueueCategory.callbacks,
          appliedAgo: const Duration(days: 4),
        ),
        entry(
          'qe_pooja',
          'cand_pooja',
          2,
          QueueEntryStatus.waiting,
          1,
          QueueCategory.newApplications,
          appliedAgo: const Duration(days: 1),
        ),
        entry(
          'qe_amit',
          'cand_amit',
          3,
          QueueEntryStatus.waiting,
          1,
          QueueCategory.hotLeads,
          appliedAgo: const Duration(days: 11),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_pool_bde',
      name: 'Unassigned BDE',
      jobId: DemoIds.bde,
      entries: [
        entry(
          'qe_deepa',
          'cand_deepa',
          1,
          QueueEntryStatus.waiting,
          0,
          QueueCategory.newApplications,
          appliedAgo: const Duration(days: 2),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_pool_field',
      name: 'Unassigned field',
      jobId: DemoIds.field,
      entries: [
        entry(
          'qe_salim',
          'cand_salim',
          1,
          QueueEntryStatus.waiting,
          0,
          QueueCategory.aiQualified,
          appliedAgo: const Duration(days: 1),
        ),
      ],
    ),
    CallingQueue(
      id: 'queue_pool_support',
      name: 'Unassigned support',
      jobId: DemoIds.support,
      entries: [
        entry(
          'qe_kiran',
          'cand_kiran',
          1,
          QueueEntryStatus.waiting,
          0,
          QueueCategory.newApplications,
          appliedAgo: const Duration(hours: 6),
        ),
      ],
    ),
  ];
}
