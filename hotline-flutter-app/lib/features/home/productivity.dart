import 'package:intl/intl.dart';

import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import '../call/call_session.dart';

const metricEmDash = '—';

enum DashboardPreset {
  today('Today'),
  yesterday('Yesterday'),
  week('This week'),
  month('This month'),
  custom('Custom');

  const DashboardPreset(this.label);

  final String label;
}

class DashboardSelection {
  const DashboardSelection({
    this.preset = DashboardPreset.today,
    this.customStart,
    this.customEnd,
  });

  final DashboardPreset preset;
  final DateTime? customStart;
  final DateTime? customEnd;

  DashboardPeriod resolve(DateTime now) {
    final today = startOfDay(now);
    return switch (preset) {
      DashboardPreset.today => DashboardPeriod(
        start: today,
        end: today.add(const Duration(days: 1)),
        label: 'Today · ${formatDay(now)}',
      ),
      DashboardPreset.yesterday => DashboardPeriod(
        start: today.subtract(const Duration(days: 1)),
        end: today,
        label:
            'Yesterday · ${formatDay(today.subtract(const Duration(days: 1)))}',
      ),
      DashboardPreset.week => DashboardPeriod(
        start: today.subtract(Duration(days: today.weekday - 1)),
        end: today
            .subtract(Duration(days: today.weekday - 1))
            .add(const Duration(days: 7)),
        label: 'This week',
      ),
      DashboardPreset.month => DashboardPeriod(
        start: DateTime(now.year, now.month),
        end: DateTime(now.year, now.month + 1),
        label: 'This month · ${DateFormat('MMMM y').format(now)}',
      ),
      DashboardPreset.custom => _customPeriod(today),
    };
  }

  DashboardPeriod _customPeriod(DateTime today) {
    final start = customStart;
    final end = customEnd;
    if (start == null || end == null) {
      return DashboardPeriod(
        start: today,
        end: today.add(const Duration(days: 1)),
        label: 'Today · ${formatDay(today)}',
      );
    }
    final from = startOfDay(start.isBefore(end) ? start : end);
    final to = startOfDay(start.isBefore(end) ? end : start);
    return DashboardPeriod(
      start: from,
      end: to.add(const Duration(days: 1)),
      label: isSameDay(from, to)
          ? formatDay(from)
          : '${DateFormat('d MMM').format(from)} – ${DateFormat('d MMM y').format(to)}',
    );
  }
}

class DashboardPeriod {
  const DashboardPeriod({
    required this.start,
    required this.end,
    required this.label,
  });

  final DateTime start;
  final DateTime end;
  final String label;

  bool contains(DateTime moment) {
    return !moment.isBefore(start) && moment.isBefore(end);
  }
}

class HourCount {
  const HourCount({
    required this.hour,
    required this.attempts,
    required this.connected,
  });

  final int hour;
  final int attempts;
  final int connected;
}

class OutcomeCount {
  const OutcomeCount({required this.outcome, required this.count});

  final CallOutcome outcome;
  final int count;
}

class StatusCount {
  const StatusCount({required this.status, required this.count});

  final CallDisposition status;
  final int count;
}

class ProductivityReport {
  const ProductivityReport({
    required this.period,
    required this.attempts,
    required this.connected,
    required this.talkTime,
    required this.firstCallAt,
    required this.lastCallAt,
    required this.firstCallName,
    required this.lastCallName,
    required this.sessionTime,
    required this.callsPerHour,
    required this.connectionRate,
    required this.interestedCandidates,
    required this.interviewsScheduled,
    required this.joinings,
    required this.interestedNames,
    required this.interviewNames,
    required this.joiningNames,
    required this.hours,
    required this.outcomes,
    required this.statuses,
  });

  final DashboardPeriod period;
  final int attempts;
  final int connected;
  final Duration talkTime;
  final DateTime? firstCallAt;
  final DateTime? lastCallAt;
  final String? firstCallName;
  final String? lastCallName;
  final Duration sessionTime;
  final double? callsPerHour;
  final double? connectionRate;
  final int interestedCandidates;
  final int interviewsScheduled;
  final int joinings;
  final List<String> interestedNames;
  final List<String> interviewNames;
  final List<String> joiningNames;
  final List<HourCount> hours;
  final List<OutcomeCount> outcomes;
  final List<StatusCount> statuses;
}

ProductivityReport buildProductivity({
  required DemoSnapshot snapshot,
  required String recruiterId,
  required DateTime now,
  DashboardSelection selection = const DashboardSelection(),
}) {
  final period = selection.resolve(now);
  final calls =
      snapshot.calls
          .where(
            (call) =>
                call.recruiterId == recruiterId &&
                period.contains(call.startedAt),
          )
          .toList()
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final connectedCalls = [
    for (final call in calls)
      if (call.outcome == CallOutcome.connected) call,
  ];
  final talk = calls.fold<Duration>(
    Duration.zero,
    (total, call) => total + call.talkTime,
  );
  final session = _sessionOverlap(snapshot, recruiterId, period, now);
  final hours = session.inSeconds / 3600;
  final callsPerHour = session < const Duration(minutes: 1)
      ? null
      : calls.length / hours;
  final connectionRate = calls.isEmpty
      ? null
      : connectedCalls.length / calls.length;
  final interested = uniqueCandidateNames(
    snapshot,
    calls,
    CallDisposition.interested,
  );
  final interviews = uniqueCandidateNames(
    snapshot,
    calls,
    CallDisposition.interviewScheduled,
  );
  final joinings = uniqueCandidateNames(
    snapshot,
    calls,
    CallDisposition.joined,
  );

  return ProductivityReport(
    period: period,
    attempts: calls.length,
    connected: connectedCalls.length,
    talkTime: talk,
    firstCallAt: calls.isEmpty ? null : calls.first.startedAt,
    lastCallAt: calls.isEmpty ? null : calls.last.startedAt,
    firstCallName: calls.isEmpty
        ? null
        : snapshot.candidateById(calls.first.candidateId)?.name,
    lastCallName: calls.isEmpty
        ? null
        : snapshot.candidateById(calls.last.candidateId)?.name,
    sessionTime: session,
    callsPerHour: callsPerHour,
    connectionRate: connectionRate,
    interestedCandidates: interested.length,
    interviewsScheduled: interviews.length,
    joinings: joinings.length,
    interestedNames: interested,
    interviewNames: interviews,
    joiningNames: joinings,
    hours: hourCountsFor(calls),
    statuses: statusCountsFor(calls),
    outcomes: [
      for (final outcome in CallOutcome.values)
        OutcomeCount(
          outcome: outcome,
          count: calls.where((call) => call.outcome == outcome).length,
        ),
    ],
  );
}

ProductivityReport emptyProductivity(DashboardPeriod period) {
  return ProductivityReport(
    period: period,
    attempts: 0,
    connected: 0,
    talkTime: Duration.zero,
    firstCallAt: null,
    lastCallAt: null,
    firstCallName: null,
    lastCallName: null,
    sessionTime: Duration.zero,
    callsPerHour: null,
    connectionRate: null,
    interestedCandidates: 0,
    interviewsScheduled: 0,
    joinings: 0,
    interestedNames: const [],
    interviewNames: const [],
    joiningNames: const [],
    hours: hourCountsFor(const <CallRecord>[]),
    statuses: statusCountsFor(const <CallRecord>[]),
    outcomes: [
      for (final outcome in CallOutcome.values)
        OutcomeCount(outcome: outcome, count: 0),
    ],
  );
}

String formatConnectionRate(double? rate) {
  if (rate == null) return metricEmDash;
  return '${(rate * 100).round()}%';
}

String formatCallsPerHour(double? value) {
  if (value == null) return metricEmDash;
  return value.toStringAsFixed(1);
}

String formatFirstCall(DateTime? first, DateTime? last) {
  if (first == null) return metricEmDash;
  if (last != null && !isSameDay(first, last)) {
    return DateFormat('d MMM').format(first);
  }
  return formatClock(first);
}

List<String> uniqueCandidateNames(
  DemoSnapshot snapshot,
  List<CallRecord> calls,
  CallDisposition disposition,
) {
  final names = <String>[];
  final seen = <String>{};
  for (final call in calls) {
    if (call.disposition != disposition || !seen.add(call.candidateId)) {
      continue;
    }
    names.add(snapshot.candidateById(call.candidateId)?.name ?? 'Candidate');
  }
  return names;
}

Duration _sessionOverlap(
  DemoSnapshot snapshot,
  String recruiterId,
  DashboardPeriod period,
  DateTime now,
) {
  final session = snapshot.sessionFor(recruiterId);
  if (session == null) return Duration.zero;
  final openUntil = session.presence == Presence.offline
      ? session.lastActiveAt
      : now;
  final from = session.signedInAt.isAfter(period.start)
      ? session.signedInAt
      : period.start;
  final to = openUntil.isBefore(period.end) ? openUntil : period.end;
  if (!to.isAfter(from)) return Duration.zero;
  return to.difference(from);
}

List<StatusCount> statusCountsFor(List<CallRecord> calls) {
  return [
    for (final status in callStatuses)
      StatusCount(
        status: status,
        count: calls.where((call) => call.disposition == status).length,
      ),
  ];
}

List<HourCount> hourCountsFor(List<CallRecord> calls) {
  var first = 8;
  var last = 19;
  for (final call in calls) {
    final hour = call.startedAt.hour;
    if (hour < first) first = hour;
    if (hour > last) last = hour;
  }
  return [
    for (var hour = first; hour <= last; hour++)
      HourCount(
        hour: hour,
        attempts: calls.where((call) => call.startedAt.hour == hour).length,
        connected: calls
            .where(
              (call) =>
                  call.startedAt.hour == hour &&
                  call.outcome == CallOutcome.connected,
            )
            .length,
      ),
  ];
}

String hourLabel(int hour) {
  final suffix = hour >= 12 ? 'PM' : 'AM';
  final shown = hour % 12 == 0 ? 12 : hour % 12;
  return '$shown $suffix';
}
