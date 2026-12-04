import '../../../../security/authorization/roles.dart';
import '../entities/login_challenge.dart';
import '../repositories/auth_repository.dart';

class Register {
  const Register(this.repository);
  final AuthRepository repository;

  Future<LoginChallenge> call({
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
  }) => repository.register(
    name: name,
    email: email,
    phone: phone,
    password: password,
    role: role,
    farmName: farmName,
    inviteCode: inviteCode,
    motherPigCount: motherPigCount,
    malePigCount: malePigCount,
    femalePigCount: femalePigCount,
    pigletGroups: pigletGroups,
    pregnantPigCount: pregnantPigCount,
  );
}
