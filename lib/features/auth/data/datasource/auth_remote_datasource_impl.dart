import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_handler.dart';
import '../models/login_challenge_response.dart';
import '../models/login_request.dart';
import '../models/login_response.dart';
import '../models/register_request.dart';
import 'auth_remote_datasource.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<LoginChallengeResponse> login(LoginRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: request.toJson(),
      );
      return LoginChallengeResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }

  @override
  Future<LoginResponse> verifyLoginOtp(String challengeId, String code) =>
      _postForSession('/auth/verify-otp', {
        'challenge_id': challengeId,
        'code': code,
      });

  @override
  Future<LoginResponse> loginWithGoogle(String idToken) =>
      _postForSession('/auth/google', {'id_token': idToken});

  @override
  Future<LoginResponse> register(RegisterRequest request) =>
      _postForSession('/auth/register', request.toJson());

  @override
  Future<LoginResponse> refresh(String refreshToken) =>
      _postForSession('/auth/refresh', {'refresh_token': refreshToken});

  @override
  Future<void> logout(String accessToken) async {
    try {
      String? deviceToken;
      if (Firebase.apps.isNotEmpty) {
        try {
          deviceToken = await FirebaseMessaging.instance.getToken();
        } on FirebaseException catch (error) {
          debugPrint(
            'Could not retrieve this device token during logout: $error',
          );
        }
      }
      await _dio.post<void>(
        '/auth/logout',
        data: deviceToken == null ? null : {'device_token': deviceToken},
      );
    } on DioException catch (error) {
      debugPrint(
        'Server-side logout failed; clearing the local session: '
        '${error.message}',
      );
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post<void>('/auth/forgot-password', data: {'email': email});
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }

  Future<LoginResponse> _postForSession(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(path, data: data);
      return LoginResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }
}
