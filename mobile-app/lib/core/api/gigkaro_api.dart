import 'package:dio/dio.dart';

import '../models/application.dart';
import '../models/job.dart';
import '../models/job_notification.dart';
import '../models/location_hit.dart';
import 'api_exception.dart';

/// One page of `/jobs` results (client-side slice of a cached catalog).
class JobsPageResult {
  const JobsPageResult({
    required this.jobs,
    required this.total,
    required this.page,
    required this.pages,
    required this.limit,
  });

  final List<Job> jobs;
  final int total;
  final int page;
  final int pages;
  final int limit;

  Map<String, dynamic> toCacheJson() => {
        'jobs': jobs.map((j) => j.toCacheJson()).toList(),
        'total': total,
        'page': page,
        'pages': pages,
        'limit': limit,
      };

  factory JobsPageResult.fromCacheJson(Map<String, dynamic> json) {
    final rows = json['jobs'];
    final jobs = <Job>[];
    if (rows is List) {
      for (final row in rows) {
        if (row is! Map) continue;
        try {
          jobs.add(Job.fromJson(Map<String, dynamic>.from(row)));
        } catch (_) {
          // Skip malformed cached rows.
        }
      }
    }
    int asInt(dynamic value, int fallback) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? fallback;
      return fallback;
    }

    return JobsPageResult(
      jobs: jobs,
      total: asInt(json['total'], jobs.length),
      page: asInt(json['page'], 1),
      pages: asInt(json['pages'], 1),
      limit: asInt(json['limit'], jobs.length),
    );
  }
}

/// Typed GigKaro Express API (QA) over Dio.
class GigKaroApi {
  GigKaroApi(this._dio);

  final Dio _dio;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } catch (e) {
      throw ApiException(e.toString());
    }
  }

  Map<String, dynamic> _map(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _list(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> ping() => _guard(() async {
        final response = await _dio.get<dynamic>('/jobs');
        if ((response.statusCode ?? 500) >= 500) {
          throw ApiException(
            'GigKaro is temporarily unavailable. Please try again shortly.',
            statusCode: response.statusCode,
            isNetwork: true,
          );
        }
      });

  Future<Map<String, dynamic>> fetchMe() => _guard(() async {
        final response = await _dio.get<dynamic>('/auth/me');
        final user = _map(response.data)['user'];
        if (user is! Map) {
          throw ApiException('Session expired. Please sign in again.');
        }
        return Map<String, dynamic>.from(user);
      });

  /// Authenticated candidate profile (same payload as `/auth/me` user).
  Future<Map<String, dynamic>> fetchMyProfile() => _guard(() async {
        final response = await _dio.get<dynamic>('/candidates/me/profile');
        final user = _map(response.data)['user'];
        if (user is! Map) {
          throw ApiException('Couldn’t load profile.');
        }
        return Map<String, dynamic>.from(user);
      });

  Future<Map<String, dynamic>> updateMyProfile(
    Map<String, dynamic> profile,
  ) =>
      _guard(() async {
        final response = await _dio.patch<dynamic>(
          '/candidates/me/profile',
          data: profile,
        );
        final user = _map(response.data)['user'];
        if (user is! Map) {
          throw ApiException('Couldn’t update profile.');
        }
        return Map<String, dynamic>.from(user);
      });

  /// Whether [mobile] already has an account that can OTP-login.
  Future<({bool exists, bool canOtpLogin})> checkMobile({
    required String mobile,
  }) =>
      _guard(() async {
        final response = await _dio.post<dynamic>(
          '/auth/check-mobile',
          data: {'mobile': mobile.trim()},
        );
        final map = _map(response.data);
        return (
          exists: map['exists'] == true,
          canOtpLogin: map['canOtpLogin'] == true,
        );
      });

  Future<void> requestOtp({
    required String mobile,
    String role = 'candidate',
    String intent = 'signup',
  }) =>
      _guard(() async {
        await _dio.post<dynamic>(
          '/auth/request-otp',
          data: {
            'mobile': mobile.trim(),
            'role': role,
            'intent': intent,
          },
        );
      });

  Future<({String token, Map<String, dynamic> user})> verifyOtp({
    required String mobile,
    required String otp,
    String role = 'candidate',
    String? name,
    String? city,
    String? pincode,
  }) =>
      _guard(() async {
        final response = await _dio.post<dynamic>(
          '/auth/verify-otp',
          data: {
            'mobile': mobile.trim(),
            'otp': otp.trim(),
            'role': role,
            if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
            if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
            if (pincode != null && pincode.trim().isNotEmpty)
              'pincode': pincode.trim(),
          },
        );
        final map = _map(response.data);
        final token = map['token'];
        final user = map['user'];
        if (token is! String || token.isEmpty) {
          throw ApiException('Sign-in failed. Missing token.');
        }
        if (user is! Map) {
          throw ApiException('Sign-in failed. Missing user.');
        }
        return (token: token, user: Map<String, dynamic>.from(user));
      });

  /// Fetches one page of jobs. Pass `page` + `limit` in [query] for server paging.
  Future<JobsPageResult> fetchJobs({
    Map<String, String>? query,
    CancelToken? cancelToken,
  }) =>
      _guard(() async {
        // Jobs can be slower than a tiny fail-fast window; keep this above
        // typical QA latency so timeouts aren't mistaken for offline.
        final response = await _dio.get<dynamic>(
          '/jobs',
          queryParameters: query,
          cancelToken: cancelToken,
          options: Options(
            receiveTimeout: const Duration(seconds: 8),
            sendTimeout: const Duration(seconds: 8),
          ),
        );
        final data = response.data;
        final map = data is Map ? _map(data) : <String, dynamic>{};
        final rows = data is Map
            ? _list(map['jobs'])
            : data is List
                ? _list(data)
                : const <Map<String, dynamic>>[];
        final jobs = <Job>[];
        for (final row in rows) {
          try {
            jobs.add(Job.fromJson(row));
          } catch (_) {
            // Skip malformed rows so one bad job cannot blank the list.
          }
        }
        final total = _asInt(map['total'], jobs.length);
        final limit = _asInt(map['limit'], jobs.length);
        final page = _asInt(map['page'], 1);
        final pages = _asInt(
          map['pages'],
          limit > 0 ? ((total + limit - 1) ~/ limit).clamp(1, 9999) : 1,
        );
        return JobsPageResult(
          jobs: jobs,
          total: total,
          page: page,
          pages: pages,
          limit: limit,
        );
      });

  int _asInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  Future<Job> fetchJobBySlug(String slug) => _guard(() async {
        final response = await _dio.get<dynamic>(
          '/jobs/${Uri.encodeComponent(slug)}',
        );
        final job = _map(response.data)['job'];
        if (job is! Map) throw ApiException('Job not found.');
        return Job.fromJson(Map<String, dynamic>.from(job));
      });

  Future<List<LocationHit>> searchLocations({
    required String q,
    int limit = 8,
  }) =>
      _guard(() async {
        final response = await _dio.get<dynamic>(
          '/locations/search',
          queryParameters: {'q': q.trim(), 'limit': '$limit'},
        );
        return _list(_map(response.data)['locations'])
            .map(LocationHit.fromJson)
            .toList();
      });

  Future<LocationHit?> fetchLocationByPincode(String pincode) =>
      _guard(() async {
        try {
          final response = await _dio.get<dynamic>(
            '/locations/${Uri.encodeComponent(pincode)}',
          );
          final location = _map(response.data)['location'];
          if (location is! Map) return null;
          return LocationHit.fromJson(Map<String, dynamic>.from(location));
        } on DioException catch (e) {
          if (e.response?.statusCode == 404) return null;
          throw ApiException.fromDio(e);
        }
      });

  Future<({LocationHit location, double distanceKm})> fetchNearestLocation({
    required double lat,
    required double lng,
  }) =>
      _guard(() async {
        final response = await _dio.get<dynamic>(
          '/locations/nearest',
          queryParameters: {'lat': '$lat', 'lng': '$lng'},
        );
        final map = _map(response.data);
        final location = map['location'];
        if (location is! Map) {
          throw ApiException('Couldn’t find a nearby pincode.');
        }
        final distance = map['distanceKm'];
        final distanceKm = distance is num
            ? distance.toDouble()
            : double.tryParse('$distance') ?? 0;
        return (
          location: LocationHit.fromJson(Map<String, dynamic>.from(location)),
          distanceKm: distanceKm,
        );
      });

  Future<List<Application>> fetchApplications() => _guard(() async {
        final response = await _dio.get<dynamic>('/applications');
        return _list(_map(response.data)['applications'])
            .map(Application.fromJson)
            .toList();
      });

  Future<Application> submitApplication({
    required String jobId,
    required String name,
    required String mobile,
    required String pincode,
    required String bike,
    required String licence,
    required String pan,
    required String joining,
  }) =>
      _guard(() async {
        try {
          final response = await _dio.post<dynamic>(
            '/applications',
            data: {
              'jobId': jobId,
              'name': name,
              'mobile': mobile,
              'pincode': pincode,
              'bike': bike,
              'licence': licence,
              'pan': pan,
              'joining': joining,
            },
          );
          final application = _map(response.data)['application'];
          if (application is! Map) {
            throw ApiException(
              'Application submitted, but response was incomplete.',
            );
          }
          return Application.fromJson(Map<String, dynamic>.from(application));
        } on DioException catch (e) {
          if (e.response?.statusCode == 409) {
            return Application.fromJson({
              'id': 'existing',
              'jobId': jobId,
              'name': name,
              'mobile': mobile,
              'pincode': pincode,
              'status': 'Applied',
              'createdAt': DateTime.now().toIso8601String(),
              'job': {'id': jobId, 'title': 'Job', 'company': ''},
            });
          }
          throw ApiException.fromDio(e);
        }
      });

  Future<({List<String> jobIds, List<Job> jobs})> fetchSavedJobs() =>
      _guard(() async {
        final response = await _dio.get<dynamic>('/saved');
        final map = _map(response.data);
        final saved = _list(map['saved']);
        final jobs = _list(map['jobs']).map(Job.fromJson).toList();
        final jobIds = saved
            .map((row) => (row['jobId'] ?? '').toString())
            .where((id) => id.isNotEmpty)
            .toList();
        if (jobIds.isEmpty) {
          return (jobIds: jobs.map((j) => j.id).toList(), jobs: jobs);
        }
        return (jobIds: jobIds, jobs: jobs);
      });

  Future<void> saveJob(String jobId) => _guard(() async {
        await _dio.post<dynamic>('/saved/${Uri.encodeComponent(jobId)}');
      });

  Future<void> unsaveJob(String jobId) => _guard(() async {
        await _dio.delete<dynamic>('/saved/${Uri.encodeComponent(jobId)}');
      });

  Future<({List<JobNotification> notifications, int unread})>
      fetchNotifications({int limit = 30}) => _guard(() async {
            final response = await _dio.get<dynamic>(
              '/candidates/me/notifications',
              queryParameters: {'limit': '$limit'},
            );
            final map = _map(response.data);
            final unreadRaw = map['unread'];
            final unread = unreadRaw is num
                ? unreadRaw.toInt()
                : int.tryParse('$unreadRaw') ?? 0;
            return (
              notifications: _list(map['notifications'])
                  .map(JobNotification.fromJson)
                  .toList(),
              unread: unread,
            );
          });

  Future<void> markNotificationRead(String id) => _guard(() async {
        await _dio.post<dynamic>(
          '/candidates/me/notifications/${Uri.encodeComponent(id)}/read',
        );
      });

  Future<void> markAllNotificationsRead() => _guard(() async {
        await _dio.post<dynamic>('/candidates/me/notifications/read-all');
      });
}
