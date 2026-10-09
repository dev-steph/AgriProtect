import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../services/agri_api.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

const _kToken = 'agriprotect_token';
const _kUser = 'agriprotect_user';

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _api = ApiClient();
    _auth = AuthService(_api);
    agriApi = AgriApi(_api);
  }

  late final ApiClient _api;
  late final AuthService _auth;
  late final AgriApi agriApi;

  AppUser? user;
  String? token;
  bool bootstrapping = true;
  bool busy = false;
  String? error;

  bool get isLoggedIn => token != null && token!.isNotEmpty && user != null;

  Future<void> bootstrap() async {
    bootstrapping = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 3),
      );
      final savedToken = prefs.getString(_kToken);
      final savedUser = prefs.getString(_kUser);
      if (savedToken != null &&
          savedToken.isNotEmpty &&
          savedUser != null &&
          savedUser.isNotEmpty) {
        token = savedToken;
        user = AppUser.fromJson(jsonDecode(savedUser) as Map<String, dynamic>);
        _api.setToken(savedToken);
      }
    } catch (_) {
      token = null;
      user = null;
      _api.setToken(null);
    } finally {
      bootstrapping = false;
      notifyListeners();
    }
  }

  Future<void> _persist(String accessToken, AppUser appUser) async {
    token = accessToken;
    user = appUser;
    _api.setToken(accessToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, accessToken);
    await prefs.setString(_kUser, jsonEncode(appUser.toJson()));
    notifyListeners();
  }

  Future<bool> login(String phone, String password) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await _auth.login(phoneNumber: phone, password: password);
      final token = result['accessToken']?.toString() ?? '';
      final user = result['user'];
      if (token.isEmpty || user is! AppUser) {
        error = 'Invalid login response from server';
        return false;
      }
      await _persist(token, user);
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } catch (e) {
      error = 'Could not reach the server. Is the backend running?\n$e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Returns phoneNumber on success; OTP code is included while SMS is stubbed.
  Future<({String phone, String? devCode})?> registerFarmer({
    required String phone,
    required String password,
    required String fullName,
    required String nrc,
    required String district,
  }) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final data = await _auth.register(
        phoneNumber: phone,
        password: password,
        role: 'FARMER',
        fullName: fullName,
        nrcNumber: nrc,
        district: district,
      );
      return (
        phone: phone.trim(),
        devCode: data['code']?.toString(),
      );
    } on ApiException catch (e) {
      error = e.message;
      return null;
    } catch (e) {
      error = 'Registration failed. Is the backend running?\n$e';
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<({String? devCode})?> resendOtp(String phone) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final data = await _auth.resendOtp(phone);
      return (devCode: data['code']?.toString());
    } on ApiException catch (e) {
      error = e.message;
      return null;
    } catch (e) {
      error = e.toString();
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> verifyOtp(String phone, String code) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await _auth.verifyOtp(phoneNumber: phone, code: code);
      final appUser = result['user'] as AppUser? ??
          AppUser(
            id: 'unknown',
            phoneNumber: phone,
            role: 'FARMER',
          );
      final token = result['accessToken']?.toString() ?? '';
      if (token.isEmpty) {
        error = 'Invalid verify response from server';
        return false;
      }
      await _persist(token, appUser);
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout({bool silent = false}) async {
    token = null;
    user = null;
    _api.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
    if (!silent) notifyListeners();
  }
}
