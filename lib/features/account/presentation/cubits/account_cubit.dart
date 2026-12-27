import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/account_failure.dart';
import '../../domain/entities/transaction_page_entity.dart';
import '../../domain/repositories/account_repository.dart';
import 'account_state.dart';

/// Saldo e extrato da conta, mostrados na Home. É criado pela
/// `MainNavigationPage` (acima das abas) para que a Home e a aba Pix
/// atualizem o mesmo saldo depois de um depósito ou Pix.
class AccountCubit extends Cubit<AccountState> {
  /// Transações por página do extrato.
  static const pageSize = 20;

  final AccountRepository repository;

  Future<void>? _refreshing;

  AccountCubit({required this.repository}) : super(const AccountInitialState());

  /// Carrega saldo e extrato mostrando o carregamento.
  Future<void> load() async {
    _emit(const AccountLoadingState());
    try {
      _emit(await _fetch());
    } catch (e) {
      _emit(_error(e));
    }
  }

  /// Atualiza sem carregamento (depois de um depósito/Pix ou ao voltar para
  /// o app). Com dados na tela, uma falha os mantém, a não ser que a sessão
  /// tenha expirado. Chamadas ao mesmo tempo compartilham a mesma busca.
  Future<void> refresh() {
    if (state is! AccountSuccessState) return load();
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<void> _refresh() async {
    try {
      _emit(await _fetch());
    } on AccountFailure catch (e) {
      if (e.type == AccountFailureType.unauthorized) _emit(_error(e));
    } catch (_) {
      // Mantém o que está na tela.
    }
  }

  /// Busca a próxima página do extrato e junta às que já estão na tela.
  Future<void> loadMore() async {
    final current = state;
    if (current is! AccountSuccessState ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }
    _emit(current.copyWith(isLoadingMore: true));
    try {
      final page = await repository.fetchTransactions(
        limit: pageSize,
        before: current.nextBefore,
      );
      final latest = state;
      if (latest is! AccountSuccessState) return;
      _emit(
        latest.copyWith(
          transactions: [...latest.transactions, ...page.items],
          nextBefore: () => page.nextBefore,
          isLoadingMore: false,
        ),
      );
    } on AccountFailure catch (e) {
      if (e.type == AccountFailureType.unauthorized) return _emit(_error(e));
      _stopLoadingMore();
    } catch (_) {
      _stopLoadingMore();
    }
  }

  void _stopLoadingMore() {
    final latest = state;
    if (latest is AccountSuccessState) {
      _emit(latest.copyWith(isLoadingMore: false));
    }
  }

  /// Saldo e primeira página do extrato, em paralelo.
  Future<AccountSuccessState> _fetch() async {
    try {
      final (balance, page) = await (
        repository.fetchBalance(),
        repository.fetchTransactions(limit: pageSize),
      ).wait;
      return AccountSuccessState(
        balanceCents: balance,
        transactions: page.items,
        nextBefore: page.nextBefore,
      );
    } on ParallelWaitError<
      (int?, TransactionPageEntity?),
      (AsyncError?, AsyncError?)
    > catch (e) {
      // Sobe a falha original (a primeira), e não o erro que a embrulha.
      throw (e.errors.$1 ?? e.errors.$2)!.error;
    }
  }

  static AccountErrorState _error(Object e) => switch (e) {
    AccountFailure(type: AccountFailureType.unauthorized) => AccountErrorState(
      e.message,
      sessionExpired: true,
    ),
    AccountFailure(:final message) => AccountErrorState(message),
    _ => const AccountErrorState('Não foi possível carregar sua conta'),
  };

  void _emit(AccountState state) {
    if (!isClosed) emit(state);
  }
}
