import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_text_field.dart';
import 'package:thoothu/features/auth/presentation/cubit/forgot_password_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_scaffold.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ForgotPasswordCubit>(),
      child: const _ForgotPasswordForm(),
    );
  }
}

class _ForgotPasswordForm extends StatefulWidget {
  const _ForgotPasswordForm();

  @override
  State<_ForgotPasswordForm> createState() => _ForgotPasswordFormState();
}

class _ForgotPasswordFormState extends State<_ForgotPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<ForgotPasswordCubit>().send(_emailController.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ForgotPasswordCubit, ForgotPasswordState>(
      builder: (context, state) {
        if (state.isSent) {
          return AuthScaffold(
            showBack: true,
            title: 'Check your inbox',
            subtitle: 'A gentle nudge is on its way.',
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.blush,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_read_outlined,
                  color: AppColors.rose,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'If an account exists for ${state.email}, we sent a password reset link. Open it on this device to choose a new password.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 22),
              AppButton(
                label: 'Back to sign in',
                onPressed: () => context.go('/login'),
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Send again',
                variant: AppButtonVariant.text,
                onPressed: () =>
                    context.read<ForgotPasswordCubit>().send(state.email),
              ),
            ],
          );
        }

        return AuthScaffold(
          showBack: true,
          title: 'Forgot your password?',
          subtitle: 'Enter your email and we will help you find your way back.',
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: _emailController,
                    label: 'Email',
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.alternate_email_rounded,
                    validator: Validators.email,
                    onFieldSubmitted: (_) => _submit(),
                    onChanged: (_) =>
                        context.read<ForgotPasswordCubit>().clearError(),
                  ),
                  const SizedBox(height: 18),
                  if (state.errorMessage != null) ...[
                    AppInlineError(message: state.errorMessage!),
                    const SizedBox(height: 14),
                  ],
                  AppButton(
                    label: 'Send reset link',
                    icon: Icons.send_outlined,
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
