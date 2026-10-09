import '../models/user.dart';
import '../utils/json_utils.dart';
import 'api_client.dart';

class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> login({
    required String phoneNumber,
    required String password,
  }) async {
    final data = parseMapOr(
      await _api.post(
        '/auth/login',
        auth: false,
        body: {
          'phoneNumber': phoneNumber.trim(),
          'password': password,
        },
      ),
    );

    final token = parseString(data['accessToken']);
    if (token.isEmpty) {
      throw ApiException('Login response missing access token');
    }
    final userJson = parseMap(data['user']);
    if (userJson == null) {
      throw ApiException('Login response missing user');
    }
    final user = AppUser.fromJson(userJson);
    _api.setToken(token);
    return {'accessToken': token, 'user': user};
  }

  /// Register then OTP is sent. Returns phoneNumber (and message).
  Future<Map<String, dynamic>> register({
    required String phoneNumber,
    required String password,
    required String role,
    String? fullName,
    String? nrcNumber,
    String? district,
  }) async {
    final body = <String, dynamic>{
      'phoneNumber': phoneNumber.trim(),
      'password': password,
      'role': role,
    };
    if (fullName != null && fullName.isNotEmpty) body['fullName'] = fullName;
    if (nrcNumber != null && nrcNumber.isNotEmpty) body['nrcNumber'] = nrcNumber;
    if (district != null && district.isNotEmpty) body['district'] = district;

    return parseMapOr(
      await _api.post('/auth/register', auth: false, body: body),
    );
  }

  Future<Map<String, dynamic>> sendOtp(String phoneNumber) async {
    return parseMapOr(
      await _api.post(
        '/auth/otp/send',
        auth: false,
        body: {'phoneNumber': phoneNumber.trim()},
      ),
    );
  }

  Future<Map<String, dynamic>> resendOtp(String phoneNumber) async {
    return parseMapOr(
      await _api.post(
        '/auth/otp/resend',
        auth: false,
        body: {'phoneNumber': phoneNumber.trim()},
      ),
    );
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String phoneNumber,
    required String code,
  }) async {
    final data = parseMapOr(
      await _api.post(
        '/auth/otp/verify',
        auth: false,
        body: {
          'phoneNumber': phoneNumber.trim(),
          'code': code.trim(),
        },
      ),
    );

    final token = parseString(data['accessToken']);
    if (token.isEmpty) {
      throw ApiException('Verify response missing access token');
    }
    _api.setToken(token);

    AppUser? user;
    final userJson = parseMap(data['user']);
    if (userJson != null) {
      user = AppUser.fromJson(userJson);
    }

    return {
      'verified': parseBool(data['verified']),
      'accessToken': token,
      'user': user,
    };
  }
}
