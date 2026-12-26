import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../domain/repositories/auth_repository.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/register_cubit.dart';
import '../cubits/register_state.dart';
import 'widgets/auth_layout.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          RegisterCubit(repository: context.read<AuthRepository>()),
      child: const RegisterView(),
    );
  }
}

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<RegisterCubit>().register(
      name: _name.text,
      email: _email.text,
      password: _password.text,
    );
  }

  String? _confirm(String? value) {
    if ((value ?? '').isEmpty) return 'Confirme a senha';
    if (value != _password.text) return 'As senhas não conferem';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterCubit, RegisterState>(
      listener: (context, state) {
        if (state is RegisterSuccessState) {
          TextInput.finishAutofillContext();
          context.read<AuthCubit>().signedIn(state.user);
        }
      },
      builder: (context, state) {
        final isLoading = state is RegisterLoadingState;
        final error = state is RegisterErrorState ? state : null;
        final cubit = context.read<RegisterCubit>();
        return AuthLayout(
          title: 'Criar conta',
          subtitle: 'Leva menos de um minuto',
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error?.message case final message?)
                    AuthErrorBanner(message: message),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: AuthValidators.name,
                    forceErrorText: error?.fieldErrors['name'],
                    onChanged: (_) => cubit.clearFieldError('name'),
                    decoration: authInputDecoration(
                      label: 'Nome',
                      icon: Icons.person_outline,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.email,
                      AutofillHints.username,
                    ],
                    validator: AuthValidators.email,
                    forceErrorText: error?.fieldErrors['email'],
                    onChanged: (_) => cubit.clearFieldError('email'),
                    decoration: authInputDecoration(
                      label: 'E-mail',
                      icon: Icons.email_outlined,
                    ),
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _password,
                    label: 'Senha',
                    autofillHints: const [AutofillHints.newPassword],
                    validator: AuthValidators.newPassword,
                    forceErrorText: error?.fieldErrors['password'],
                    onChanged: (_) => cubit.clearFieldError('password'),
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _confirmation,
                    label: 'Confirmar senha',
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    validator: _confirm,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    label: 'Criar conta',
                    isLoading: isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Já tem conta? Entrar'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
