import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_handler.dart';
import '../../../../core/network/api_config.dart';
import '../models/login_request.dart';
import '../models/login_challenge_response.dart';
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
        options: Options(receiveTimeout: ApiConfig.authChallengeReceiveTimeout),
      );
      return LoginChallengeResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }

  @override
  Future<LoginChallengeResponse> resendLoginOtp(String challengeId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/resend-otp',
        data: {'challenge_id': challengeId},
        options: Options(receiveTimeout: ApiConfig.authChallengeReceiveTimeout),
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
  Future<LoginChallengeResponse> loginWithGoogle(String idToken) =>
      _postForChallenge('/auth/google', {'id_token': idToken});

  @override
  Future<LoginChallengeResponse> loginWithApple(String idToken) =>
      _postForChallenge('/auth/firebase', {'id_token': idToken});

  @override
  Future<LoginChallengeResponse> register(RegisterRequest request) =>
      _postForChallenge(
        '/auth/register',
        request.toJson(),
        receiveTimeout: ApiConfig.registrationReceiveTimeout,
      );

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
      await _dio.post<void>(
        '/auth/forgot-password',
        data: {'email': email},
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }

  @override
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  }) async {
    try {
      await _dio.post<void>(
        '/auth/verify-password-reset-code',
        data: {'email': email, 'code': code},
      );
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String email,
    required String password,
  }) async {
    try {
      await _dio.post<void>(
        '/auth/reset-password',
        data: {
          'token': token,
          'email': email,
          'password': password,
          'password_confirmation': password,
        },
      );
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }

  Future<LoginResponse> _postForSession(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(receiveTimeout: ApiConfig.authChallengeReceiveTimeout),
      );
      return LoginResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }

  Future<LoginChallengeResponse> _postForChallenge(
    String path,
    Map<String, dynamic> data, {
    Duration receiveTimeout = ApiConfig.authChallengeReceiveTimeout,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(receiveTimeout: receiveTimeout),
      );
      return LoginChallengeResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ErrorHandler.from(error);
    }
  }
}
