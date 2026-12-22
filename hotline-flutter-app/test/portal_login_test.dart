import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:gigkaro_hotline/data/models/recruiter.dart';
import 'package:gigkaro_hotline/features/auth/portal_auth.dart';

void main() {
  test('gigkaro login posts email and password and reads the account', () async {
    late http.Request sent;
    final auth = HttpPortalAuth(
      baseUrl: 'http://localhost:5001/api',
      client: MockClient((request) async {
        sent = request;
        return http.Response(
          jsonEncode({
            'token': 'access-token',
            'user': {
              'id': 'user_1',
              'name': 'Priya Nair',
              'email': 'priya@gigkaro.in',
              'mobile': '9876543210',
              'role': 'recruiter',
            },
          }),
          200,
        );
      }),
    );

    final account = await auth.login(
      email: 'priya@gigkaro.in',
      password: 'secret',
    );

    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://localhost:5001/api/auth/login');
    expect(jsonDecode(sent.body), {
      'email': 'priya@gigkaro.in',
      'password': 'secret',
    });
    expect(account.accessToken, 'access-token');
    expect(account.alternateUi, isFalse);
    expect(apiBaseUrlFor(alternateUi: false), portalApiBaseUrl);
    expect(portalApiBaseUrl, 'https://api.gigkaro.in/api');
    expect(account.displayName, 'Priya Nair');
    expect(account.hotlineRole, RecruiterRole.recruiter);
    expect(hotlineRoleForPortal('hiring_manager'), RecruiterRole.manager);
    expect(hotlineRoleForPortal('admin'), RecruiterRole.manager);
    expect(hotlineRoleForPortal('HM'), RecruiterRole.manager);
    expect(orgLevelForPortal('recruiter'), OrgLevel.hr);
    expect(orgLevelForPortal('hiring_manager'), OrgLevel.hm);
    expect(orgLevelForPortal('admin'), OrgLevel.branch);
    expect(orgLevelForPortal('HR'), OrgLevel.hr);
    expect(orgLevelForPortal('HM'), OrgLevel.hm);
    expect(orgLevelForPortal('SHM'), OrgLevel.shm);
    expect(orgLevelForPortal('SHM_ADMIN'), OrgLevel.branch);
    expect(orgLevelForPortal('FBDE_ADMIN'), OrgLevel.branch);
    expect(hotlineRoleForPortal('recruiter'), RecruiterRole.recruiter);
    expect(hotlineRoleForPortal('SHM_ADMIN'), RecruiterRole.manager);
    expect(hotlineRoleForPortal('FBDE_ADMIN'), RecruiterRole.manager);
  });

  test(
    'otp login sends the code then signs in with the same account',
    () async {
      final requests = <http.Request>[];
      final auth = HttpPortalAuth(
        baseUrl: 'http://localhost:5001/api/',
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/auth/request-otp')) {
            return http.Response(
              jsonEncode({
                'ok': true,
                'message': 'Enter the 6-digit code to continue.',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'token': 'otp-token',
              'user': {
                'id': 'user_2',
                'name': 'Ananya Sharma',
                'email': 'ananya@gigkaro.in',
                'mobile': '9876543210',
                'role': 'hiring_manager',
              },
            }),
            200,
          );
        }),
      );

      await auth.sendLoginOtp(phone: '+91 98765 43210');
      final account = await auth.loginWithOtp(
        phone: '9876543210',
        otp: ' 123456 ',
      );

      expect(requests, hasLength(2));
      expect(
        requests[0].url.toString(),
        'http://localhost:5001/api/auth/request-otp',
      );
      expect(jsonDecode(requests[0].body), {
        'mobile': '9876543210',
        'intent': 'login',
      });
      expect(
        requests[1].url.toString(),
        'http://localhost:5001/api/auth/verify-otp',
      );
      expect(jsonDecode(requests[1].body), {
        'mobile': '9876543210',
        'otp': '123456',
      });
      expect(account.accessToken, 'otp-token');
      expect(account.email, 'ananya@gigkaro.in');
      expect(account.hotlineRole, RecruiterRole.manager);
    },
  );

  test('an expired otp uses the server message', () async {
    final auth = HttpPortalAuth(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'Invalid OTP.'}),
          400,
        );
      }),
    );

    expect(
      () => auth.loginWithOtp(phone: '9876543210', otp: '000000'),
      throwsA(
        isA<PortalAuthException>().having(
          (error) => error.message,
          'message',
          'Invalid OTP.',
        ),
      ),
    );
  });

  test('a short mobile number is rejected before a request', () async {
    var called = false;
    final auth = HttpPortalAuth(
      client: MockClient((request) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );

    expect(
      () => auth.sendLoginOtp(phone: '12345'),
      throwsA(
        isA<PortalAuthException>().having(
          (error) => error.message,
          'message',
          'Enter a valid 10-digit mobile number.',
        ),
      ),
    );
    expect(called, isFalse);
  });

  test('a portal rejection uses the server message', () async {
    final auth = HttpPortalAuth(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'Invalid email or password.'}),
          401,
        );
      }),
    );

    expect(
      () => auth.login(email: 'priya@gigkaro.in', password: 'nope'),
      throwsA(
        isA<PortalAuthException>().having(
          (error) => error.message,
          'message',
          'Invalid email or password.',
        ),
      ),
    );
  });

  test('password reset asks the administrator because GigKaro has no reset API',
      () async {
    final auth = HttpPortalAuth(
      client: MockClient((request) async {
        fail('password reset should not call the GigKaro API');
      }),
    );

    expect(
      () => auth.sendPasswordResetOtp(emailOrPhone: 'priya@gigkaro.in'),
      throwsA(
        isA<PortalAuthException>().having(
          (error) => error.message,
          'message',
          'Ask your administrator to reset your password.',
        ),
      ),
    );
  });

  test('each rank sees only the people below it', () {
    final people = [
      _person('hr', 'hm', OrgLevel.hr),
      _person('hm', 'shm', OrgLevel.hm),
      _person('shm', 'lead', OrgLevel.shm),
      _person('lead', null, OrgLevel.branch),
    ];

    expect(
      subordinateIds(people: people, managerId: 'hm', depth: OrgLevel.hm.oversightDepth),
      {'hr'},
    );
    expect(
      subordinateIds(people: people, managerId: 'shm', depth: OrgLevel.shm.oversightDepth),
      {'hm', 'hr'},
    );
    expect(
      subordinateIds(
        people: people,
        managerId: 'lead',
        depth: OrgLevel.branch.oversightDepth,
      ),
      {'shm', 'hm', 'hr'},
    );
    expect(OrgLevel.hr.seesTeam, isFalse);
  });
}

Recruiter _person(String id, String? managerId, OrgLevel level) {
  return Recruiter(
    id: id,
    name: id,
    email: '$id@gigkaro.in',
    city: 'GigKaro',
    title: level.label,
    role: level.seesTeam ? RecruiterRole.manager : RecruiterRole.recruiter,
    orgLevel: level,
    teamName: 'Portal',
    managerId: managerId,
    isSignedInPersona: false,
  );
}
