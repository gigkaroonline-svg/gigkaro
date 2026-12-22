import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/recruiter.dart';
import 'package:gigkaro_hotline/features/home/home_view.dart';

void main() {
  final now = DateTime(2026, 10, 7, 11, 30);
  final snapshot = DemoSeed.build(now: now);
  final priya = snapshot.personaFor(RecruiterRole.recruiter);
  final ananya = snapshot.personaFor(RecruiterRole.manager);

  test('recruiter home uses Priya’s queue and today’s calls', () {
    final view = buildHomeView(
      snapshot: snapshot,
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: now,
    );
    expect(view, isA<RecruiterHomeView>());
    final home = view as RecruiterHomeView;
    expect(home.recruiter.name, 'Priya Nair');
    expect(home.upNext.first.name, 'Aditi Krishnan');
    expect(int.parse(home.metrics.first.value), greaterThanOrEqualTo(8));
    expect(home.callbacks.first.toneLabel, 'Overdue');
    expect(home.activity, isNotEmpty);
  });

  test('manager home summarizes the South Pod', () {
    final view = buildHomeView(
      snapshot: snapshot,
      recruiter: ananya,
      role: RecruiterRole.manager,
      now: now,
    );
    expect(view, isA<ManagerHomeView>());
    final home = view as ManagerHomeView;
    expect(home.team.map((member) => member.name), contains('Arjun Mehta'));
    expect(home.team.first.presence.name, 'onCall');
    expect(home.attention, isNotEmpty);
  });
}
