import '../api/api_exception.dart';
import '../api/gigkaro_api.dart';

/// Result of requesting an OTP.
class OtpRequestResult {
  const OtpRequestResult({
    required this.delivered,
    required this.message,
  });

  final bool delivered;
  final String message;
}

/// OTP flow used by login / signup.
///
/// Calls backend `POST /auth/check-mobile`, `POST /auth/request-otp`,
/// and `POST /auth/verify-otp` (SMS delivered via Gupshup on the server).
class OtpService {
  OtpService(this._api);

  final GigKaroApi _api;

  /// Server lookup: account exists + whether OTP login is allowed.
  ///
  /// If the API doesn't expose `/auth/check-mobile` yet (HTTP 404), treat as
  /// "unknown — try OTP" so login still works against older QA/prod deploys.
  Future<({bool exists, bool canOtpLogin})> checkMobile({
    required String mobile,
  }) async {
    try {
      return await _api.checkMobile(mobile: mobile);
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return (exists: true, canOtpLogin: true);
      }
      rethrow;
    }
  }

  Future<OtpRequestResult> requestOtp({
    required String mobile,
    String role = 'candidate',
    String intent = 'signup',
  }) async {
    try {
      await _api.requestOtp(mobile: mobile, role: role, intent: intent);
      return const OtpRequestResult(
        delivered: true,
        message: 'OTP sent. Enter the 6-digit code to continue.',
      );
    } on ApiException catch (e) {
      if (e.isNetwork) {
        return const OtpRequestResult(
          delivered: false,
          message: 'Can’t reach the server. Check your connection and try again.',
        );
      }
      rethrow;
    }
  }

  Future<({String token, Map<String, dynamic> user})> verifyOtp({
    required String mobile,
    required String otp,
    String role = 'candidate',
    String? name,
    String? city,
    String? pincode,
  }) {
    return _api.verifyOtp(
      mobile: mobile,
      otp: otp,
      role: role,
      name: name,
      city: city,
      pincode: pincode,
    );
  }
}
