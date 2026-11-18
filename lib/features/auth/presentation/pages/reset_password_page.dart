import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/core/widgets/app_text_field.dart';
import 'package:thoothu/features/auth/presentation/cubit/reset_password_cubit.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_scaffold.dart';

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ResetPasswordCubit>(),
      child: const _ResetPasswordForm(),
    );
  }
}

class _ResetPasswordForm extends StatefulWidget {
  const _ResetPasswordForm();

  @override
  State<_ResetPasswordForm> createState() => _ResetPasswordFormState();
}

class _ResetPasswordFormState extends State<_ResetPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<ResetPasswordCubit>().update(_passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;

    // Only a session created by a recovery link may change the password.
    if (!session.isPasswordRecovery) {
      return AuthScaffold(
        title: 'Open your reset link',
        subtitle:
            'For your security, choose a new password from the link we sent '
            'to your email.',
        children: [
          AppButton(
            label: 'Send a reset link',
            icon: Icons.mail_outline_rounded,
            onPressed: () => context.push(AppRoutes.forgotPassword),
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Back to sign in',
            variant: AppButtonVariant.text,
            onPressed: () => context.go(AppRoutes.login),
          ),
        ],
      );
    }

    return BlocConsumer<ResetPasswordCubit, ResetPasswordState>(
      listener: (context, state) async {
        if (state.status.isSuccess) {
          context.showSuccessSnack('Your password has been updated.');
          // The router listens to the session and moves the user on once the
          // recovery flag has been cleared.
          await context.read<SessionCubit>().completePasswordRecovery();
        }
      },
      builder: (context, state) {
        return AuthScaffold(
          title: 'Choose a new password',
          subtitle: 'Make it memorable, and keep it yours.',
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: _passwordController,
                    label: 'New password',
                    hint: 'At least 8 characters',
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icons.lock_outline_rounded,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: _confirmController,
                    label: 'Confirm new password',
                    hint: 'Repeat your new password',
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.lock_reset_rounded,
                    validator: (value) => Validators.confirmPassword(
                      value,
                      _passwordController.text,
                    ),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 18),
                  if (state.errorMessage != null) ...[
                    AppInlineError(message: state.errorMessage!),
                    const SizedBox(height: 14),
                  ],
                  AppButton(
                    label: 'Update password',
                    icon: Icons.check_rounded,
                    onPressed: _submit,
                    isLoading: state.isSubmitting,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
