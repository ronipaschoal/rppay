import 'package:equatable/equatable.dart';

abstract class DeleteAccountState extends Equatable {
  const DeleteAccountState();

  @override
  List<Object?> get props => [];
}

class DeleteAccountInitialState extends DeleteAccountState {
  const DeleteAccountInitialState();
}

class DeleteAccountLoadingState extends DeleteAccountState {
  const DeleteAccountLoadingState();
}

/// A conta foi excluída e a sessão apagada do aparelho.
class DeleteAccountSuccessState extends DeleteAccountState {
  const DeleteAccountSuccessState();
}

class DeleteAccountErrorState extends DeleteAccountState {
  final String message;

  /// Senha errada (403): o erro vai no campo da senha.
  final bool wrongPassword;

  /// A API recusou o token (401): a sessão já foi apagada.
  final bool sessionExpired;

  const DeleteAccountErrorState(
    this.message, {
    this.wrongPassword = false,
    this.sessionExpired = false,
  });

  @override
  List<Object?> get props => [message, wrongPassword, sessionExpired];
}
