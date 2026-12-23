import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/call_disposition.dart';
import '../../data/models/call_record.dart';
import '../call/call_session.dart';
import '../auth/portal_auth.dart';
import '../dialer/hotline_call_controller.dart';
import '../queue/hotline_queue_api.dart';
import 'home_view.dart';
import 'productivity.dart';

class HomeCallStats {
  const HomeCallStats({
    required this.attempts,
    required this.connected,
    required this.talkTime,
    required this.sessionTime,
    required this.firstCallAt,
    required this.lastCallAt,
    required this.firstCallName,
    required this.lastCallName,
    required this.interestedNames,
    required this.interviewNames,
    required this.joiningNames,
    required this.hours,
    required this.outcomes,
    required this.statuses,
  });

  final int attempts;
  final int connected;
  final Duration talkTime;
  final Duration sessionTime;
  final DateTime? firstCallAt;
  final DateTime? lastCallAt;
  final String? firstCallName;
  final String? lastCallName;
  final List<String> interestedNames;
  final List<String> interviewNames;
  final List<String> joiningNames;
  final List<HourCount> hours;
  final List<OutcomeCount> outcomes;
  final List<StatusCount> statuses;

  ProductivityReport toReport(DashboardPeriod period) {
    final hoursWorked = sessionTime.inSeconds / 3600;
    return ProductivityReport(
      period: period,
      attempts: attempts,
      connected: connected,
      talkTime: talkTime,
      firstCallAt: firstCallAt,
      lastCallAt: lastCallAt,
      firstCallName: firstCallName,
      lastCallName: lastCallName,
      sessionTime: sessionTime,
      callsPerHour: sessionTime < const Duration(minutes: 1)
          ? null
          : attempts / hoursWorked,
      connectionRate: attempts == 0 ? null : connected / attempts,
      interestedCandidates: interestedNames.length,
      interviewsScheduled: interviewNames.length,
      joinings: joiningNames.length,
      interestedNames: interestedNames,
      interviewNames: interviewNames,
      joiningNames: joiningNames,
      hours: hours,
      outcomes: outcomes,
      statuses: statuses,
    );
  }
}

final homeStatsProvider = FutureProvider<HomeCallStats>((ref) async {
  final account = ref.watch(portalAccountProvider);
  if (account == null) {
    throw StateError('Home stats are only loaded while signed in.');
  }
  ref.watch(hotlineCallsProvider);
  final period = ref.watch(dashboardSelectionProvider).resolve(DateTime.now());
  final body = await ref.read(hotlineQueueApiProvider).stats(
    token: account.accessToken,
    from: period.start,
    to: period.end,
  );
  return homeCallStatsFromJson(body);
});

HomeCallStats homeCallStatsFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) {
    throw HotlineQueueException('Home stats could not be read.');
  }
  final raw = Map<String, Object?>.from(data);
  final hours = <HourCount>[];
  final hourRows = raw['hours'];
  if (hourRows is List) {
    for (final row in hourRows) {
      if (row is! Map) continue;
      final item = Map<String, Object?>.from(row);
      hours.add(
        HourCount(
          hour: item['hour'] is num ? (item['hour'] as num).round() : 0,
          attempts: item['attempts'] is num
              ? (item['attempts'] as num).round()
              : 0,
          connected: item['connected'] is num
              ? (item['connected'] as num).round()
              : 0,
        ),
      );
    }
  }
  final counts = <CallOutcome, int>{
    for (final outcome in CallOutcome.values) outcome: 0,
  };
  final outcomeRows = raw['outcomes'];
  if (outcomeRows is List) {
    for (final row in outcomeRows) {
      if (row is! Map) continue;
      final item = Map<String, Object?>.from(row);
      final name = item['outcome']?.toString();
      final count = item['count'] is num ? (item['count'] as num).round() : 0;
      for (final outcome in CallOutcome.values) {
        if (outcome.name == name) counts[outcome] = count;
      }
    }
  }
  final statusCounts = <CallDisposition, int>{
    for (final status in callStatuses) status: 0,
  };
  final statusRows = raw['statuses'];
  if (statusRows is List) {
    for (final row in statusRows) {
      if (row is! Map) continue;
      final item = Map<String, Object?>.from(row);
      final name = item['status']?.toString();
      final count = item['count'] is num ? (item['count'] as num).round() : 0;
      for (final status in callStatuses) {
        if (status.name == name) statusCounts[status] = count;
      }
    }
  }
  return HomeCallStats(
    attempts: raw['attempts'] is num ? (raw['attempts'] as num).round() : 0,
    connected: raw['connected'] is num ? (raw['connected'] as num).round() : 0,
    talkTime: Duration(
      seconds: raw['talkSeconds'] is num
          ? (raw['talkSeconds'] as num).round()
          : 0,
    ),
    sessionTime: Duration(
      seconds: raw['sessionSeconds'] is num
          ? (raw['sessionSeconds'] as num).round()
          : 0,
    ),
    firstCallAt: _time(raw['firstCallAt']),
    lastCallAt: _time(raw['lastCallAt']),
    firstCallName: _name(raw['firstCallName']),
    lastCallName: _name(raw['lastCallName']),
    interestedNames: _names(raw['interestedNames']),
    interviewNames: _names(raw['interviewNames']),
    joiningNames: _names(raw['joiningNames']),
    hours: hours.isEmpty ? hourCountsFor(const <CallRecord>[]) : hours,
    outcomes: [
      for (final outcome in CallOutcome.values)
        OutcomeCount(outcome: outcome, count: counts[outcome] ?? 0),
    ],
    statuses: [
      for (final status in callStatuses)
        StatusCount(status: status, count: statusCounts[status] ?? 0),
    ],
  );
}

List<String> _names(Object? value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item != null && item.toString().trim().isNotEmpty) item.toString(),
  ];
}

String? _name(Object? value) {
  final text = value?.toString().trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

DateTime? _time(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}
