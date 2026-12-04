import '../entities/login_challenge.dart';
import '../repositories/auth_repository.dart';

class LoginWithApple {
  const LoginWithApple(this.repository);

  final AuthRepository repository;

  Future<LoginChallenge> call(String idToken) =>
      repository.loginWithApple(idToken);
}
