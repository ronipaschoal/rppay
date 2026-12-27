import 'package:equatable/equatable.dart';
import '../../../account/domain/entities/pix_key_type.dart';

/// Pix preenchido no formulário, esperando a confirmação com a senha.
class PixPaymentDraftEntity extends Equatable {
  final int amountCents;

  /// Chave já normalizada (ver `PixKeyValidator.normalize`).
  final String key;
  final PixKeyType keyType;
  final String? description;

  const PixPaymentDraftEntity({
    required this.amountCents,
    required this.key,
    required this.keyType,
    this.description,
  });

  @override
  List<Object?> get props => [amountCents, key, keyType, description];
}
