import '../entities/login_challenge.dart';
import '../repositories/auth_repository.dart';

class LoginWithGoogle {
  const LoginWithGoogle(this.repository);

  final AuthRepository repository;

  Future<LoginChallenge> call(String idToken) =>
      repository.loginWithGoogle(idToken);
}
