import '../models/login_request.dart';
import '../models/login_challenge_response.dart';
import '../models/login_response.dart';
import '../models/register_request.dart';

abstract interface class AuthRemoteDataSource {
  Future<LoginChallengeResponse> login(LoginRequest request);
  Future<LoginChallengeResponse> resendLoginOtp(String challengeId);
  Future<LoginResponse> verifyLoginOtp(String challengeId, String code);
  Future<LoginChallengeResponse> loginWithGoogle(String idToken);
  Future<LoginChallengeResponse> loginWithApple(String idToken);
  Future<LoginChallengeResponse> register(RegisterRequest request);
  Future<LoginResponse> refresh(String refreshToken);
  Future<void> logout(String accessToken);
  Future<void> forgotPassword(String email);
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  });
  Future<void> resetPassword({
    required String token,
    required String email,
    required String password,
  });
}
