import '../../../../core/network/api_client.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../domain/entities/account_failure.dart';
import '../../domain/entities/account_transaction_entity.dart';
import '../../domain/entities/pix_key_type.dart';
import '../../domain/entities/transaction_page_entity.dart';
import '../../domain/repositories/account_repository.dart';
import '../models/account_transaction_model.dart';
import '../models/transaction_page_model.dart';

/// Rotas `/account` e `/pix` da `rppay_api`, com o token da sessão salva.
/// Erros viram [AccountFailure].
class AccountRepositoryImpl implements AccountRepository {
  final AuthRepository _auth;
  final ApiClient _api;

  AccountRepositoryImpl({required this._auth, ApiClient? api})
    : _api = api ?? ApiClient();

  @override
  Future<int> fetchBalance() async {
    final response = await _call((token) => _api.get('/account', token: token));
    return _parse(response, 200, (body) {
      final balance = body['balanceCents'];
      if (balance is! int) throw const FormatException('Saldo inválido');
      return balance;
    });
  }

  @override
  Future<TransactionPageEntity> fetchTransactions({
    int? limit,
    int? before,
  }) async {
    final query = [
      if (limit != null) 'limit=$limit',
      if (before != null) 'before=$before',
    ].join('&');
    final response = await _call(
      (token) => _api.get(
        '/account/transactions${query.isEmpty ? '' : '?$query'}',
        token: token,
      ),
    );
    return _parse(response, 200, TransactionPageModel.fromJson);
  }

  @override
  Future<AccountTransactionEntity> deposit({
    required int amountCents,
    required String idempotencyKey,
  }) async {
    final response = await _call(
      (token) => _api.post(
        '/account/deposits',
        body: {'amountCents': amountCents},
        token: token,
        headers: {'Idempotency-Key': idempotencyKey},
      ),
    );
    return _parse(response, 201, AccountTransactionModel.fromJson);
  }

  @override
  Future<AccountTransactionEntity> sendPix({
    required int amountCents,
    required String key,
    required PixKeyType keyType,
    String? description,
    required String password,
    required String idempotencyKey,
  }) async {
    final response = await _call(
      (token) => _api.post(
        '/pix/payments',
        body: {
          'amountCents': amountCents,
          'key': key,
          'keyType': keyType.apiValue,
          if (description != null && description.isNotEmpty)
            'description': description,
          'password': password,
        },
        token: token,
        headers: {'Idempotency-Key': idempotencyKey},
      ),
    );
    return _parse(response, 201, AccountTransactionModel.fromJson);
  }

  /// Chama a API com o token da sessão; sem sessão, já é 401.
  Future<ApiResponse> _call(
    Future<ApiResponse> Function(String token) request,
  ) async {
    final session = await _auth.getStoredSession();
    if (session == null) {
      throw const AccountFailure(
        AccountFailureType.unauthorized,
        'Sessão expirada. Entre novamente.',
      );
    }
    try {
      return await request(session.token);
    } on ApiException catch (e) {
      throw AccountFailure(AccountFailureType.network, e.message);
    }
  }

  /// Converte o corpo com [fromJson] se o status for [expected]; senão lança
  /// a falha correspondente ao status.
  T _parse<T>(
    ApiResponse response,
    int expected,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (response.statusCode == expected) {
      try {
        return fromJson(response.body);
      } on FormatException {
        throw const AccountFailure(
          AccountFailureType.server,
          'Resposta inesperada do servidor',
        );
      }
    }
    throw _failure(response);
  }

  static AccountFailure _failure(ApiResponse response) {
    final type = switch (response.statusCode) {
      401 => AccountFailureType.unauthorized,
      403 => AccountFailureType.wrongPassword,
      404 => AccountFailureType.notFound,
      422 => AccountFailureType.invalidInput,
      429 => AccountFailureType.tooManyRequests,
      _ => AccountFailureType.server,
    };
    final error = response.body['error'];
    final fields = response.body['fields'];
    return AccountFailure(
      type,
      error is String && error.isNotEmpty
          ? error
          : 'Erro ${response.statusCode} no servidor',
      fields: {
        if (fields is Map)
          for (final MapEntry(:key, :value) in fields.entries)
            if (key is String && value is String) key: value,
      },
    );
  }
}
