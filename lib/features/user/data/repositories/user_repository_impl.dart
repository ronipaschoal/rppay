import '../../../auth/domain/entities/auth_user_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';
import '../models/user_model.dart';

class UserRepositoryImpl implements UserRepository {
  /// Conta logada: o nome vem dela.
  final AuthUserEntity account;

  UserRepositoryImpl({required this.account});

  @override
  Future<UserEntity> getUser() async {
    // A API ainda não tem conta bancária: agência e conta são simuladas, com
    // o número da conta derivado do id do usuário (cada um tem o seu).
    await Future.delayed(const Duration(milliseconds: 300));
    final number = account.id.toString().padLeft(6, '0');
    final response = {
      'name': account.name,
      'agency': '0001',
      'account': '$number-${account.id % 10}',
    };
    return UserModel.fromJson(response);
  }
}
