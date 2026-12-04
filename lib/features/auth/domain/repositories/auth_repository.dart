import '../../../../security/authorization/roles.dart';
import '../entities/farm.dart';
import '../entities/login_challenge.dart';
import '../entities/session.dart';

abstract interface class AuthRepository {
  Future<LoginChallenge> login(
    String email,
    String password, {
    bool rememberMe = false,
  });
  Future<LoginChallenge> resendLoginOtp(String challengeId);
  Future<Session> verifyLoginOtp(
    String challengeId,
    String code, {
    String? preferredFarmName,
  });
  Future<LoginChallenge> loginWithGoogle(String idToken);
  Future<LoginChallenge> loginWithApple(String idToken);
  Future<LoginChallenge> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? farmName,
    String? inviteCode,
    int motherPigCount = 0,
    int malePigCount = 0,
    int femalePigCount = 0,
    List<Map<String, dynamic>> pigletGroups = const [],
    int? pregnantPigCount,
  });
  Future<void> logout();
  Future<Session?> refreshSession();
  Future<Session> selectFarm(Farm farm);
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
