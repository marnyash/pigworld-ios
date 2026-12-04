import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proj/core/network/api_config.dart';
import 'package:proj/features/auth/data/datasource/auth_remote_datasource_impl.dart';
import 'package:proj/features/auth/data/models/login_request.dart';
import 'package:proj/features/auth/data/models/register_request.dart';
import 'package:proj/security/authorization/roles.dart';

void main() {
  test(
    'login succeeds when OTP response takes longer than 15 seconds',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final responseSent = Completer<void>();
      server.listen((request) async {
        await Future<void>.delayed(const Duration(seconds: 16));
        request.response
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'otp_required': true,
              'challenge_id': 'delayed-challenge',
              'destination': 'f***@example.test',
            }),
          );
        await request.response.close();
        responseSent.complete();
      });

      final dio = Dio(
        BaseOptions(
          baseUrl: 'http://${server.address.address}:${server.port}/api/v1',
          connectTimeout: ApiConfig.connectTimeout,
          receiveTimeout: ApiConfig.receiveTimeout,
        ),
      );

      try {
        final result = await AuthRemoteDataSourceImpl(dio).login(
          const LoginRequest(
            identifier: 'farmer@example.test',
            password: 'test-password',
          ),
        );

        expect(result.challengeId, 'delayed-challenge');
        await responseSent.future;
      } finally {
        dio.close(force: true);
        await server.close(force: true);
      }
    },
  );

  test('login allows time for the server to send the OTP email', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://api.example.test/api/v1',
        receiveTimeout: ApiConfig.receiveTimeout,
      ),
    )..httpClientAdapter = adapter;

    final result = await AuthRemoteDataSourceImpl(dio).login(
      const LoginRequest(
        identifier: 'farmer@example.test',
        password: 'test-password',
      ),
    );
    expect(result.challengeId, 'test-challenge');
    expect(adapter.receiveTimeout, ApiConfig.authChallengeReceiveTimeout);
    dio.close(force: true);
  });

  test(
    'registration allows time for the server to send the OTP email',
    () async {
      final adapter = _RecordingAdapter();
      final dio = Dio(
        BaseOptions(
          baseUrl: 'https://api.example.test/api/v1',
          receiveTimeout: ApiConfig.receiveTimeout,
        ),
      )..httpClientAdapter = adapter;

      final result = await AuthRemoteDataSourceImpl(dio).register(
        const RegisterRequest(
          name: 'Owner',
          email: 'owner@example.test',
          phone: '+15551234567',
          password: 'test-password',
          role: UserRole.farmOwner,
          farmName: 'Test Farm',
        ),
      );

      expect(result.challengeId, 'test-challenge');
      expect(adapter.receiveTimeout, ApiConfig.registrationReceiveTimeout);
      dio.close(force: true);
    },
  );
}

class _RecordingAdapter implements HttpClientAdapter {
  Duration? receiveTimeout;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    receiveTimeout = options.receiveTimeout;
    return ResponseBody.fromString(
      '{"otp_required":true,"challenge_id":"test-challenge","destination":"f***@example.test"}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
