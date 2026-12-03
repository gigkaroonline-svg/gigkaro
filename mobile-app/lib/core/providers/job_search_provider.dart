import 'package:flutter_riverpod/flutter_riverpod.dart';

class JobSearchQuery {
  const JobSearchQuery({
    this.location = '',
    this.category = '',
    this.radius = '10',
  });

  final String location;
  final String category;
  final String radius;

  JobSearchQuery copyWith({
    String? location,
    String? category,
    String? radius,
  }) {
    return JobSearchQuery(
      location: location ?? this.location,
      category: category ?? this.category,
      radius: radius ?? this.radius,
    );
  }
}

class JobSearchNotifier extends Notifier<JobSearchQuery> {
  @override
  JobSearchQuery build() => const JobSearchQuery();

  void set({
    String? location,
    String? category,
    String? radius,
  }) {
    state = state.copyWith(
      location: location,
      category: category,
      radius: radius,
    );
  }

  void clear() => state = const JobSearchQuery();
}

final jobSearchProvider =
    NotifierProvider<JobSearchNotifier, JobSearchQuery>(JobSearchNotifier.new);
