import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/features/auth/presentation/cubit/login_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_components.dart';

// ─────────────────────────────────────────────
// Sign In Page  (Screen 2 from spec)
// ─────────────────────────────────────────────

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LoginCubit>(),
      child: const _SignInForm(),
    );
  }
}

class _SignInForm extends StatefulWidget {
  const _SignInForm();

  @override
  State<_SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<_SignInForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().signIn(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state.requiresEmailVerification) {
          context.go(
            '/verify-email?email=${Uri.encodeQueryComponent(state.unverifiedEmail ?? _emailCtrl.text.trim())}',
          );
          return;
        }
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: const Color(0xFFF8F1EA),
          body: Stack(
            children: [
              // ── Background leaf decorations ──
              const Positioned(
                top: 60,
                right: 0,
                child: LeafDecoration(position: LeafPosition.topRight),
              ),
              const Positioned(
                bottom: 0,
                left: 0,
                child: LeafDecoration(position: LeafPosition.bottomLeft),
              ),

              // ── Main content ──
              SafeArea(
                child: GestureDetector(
                  onTap: () => FocusScope.of(context).unfocus(),
                  behavior: HitTestBehavior.translucent,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ── Back button row ──
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: AuthBackButton(
                              onTap: () => Navigator.of(context).pop(),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ── Logo ──
                        const AuthLogo(),

                        const SizedBox(height: 20),

                        // ── Title ──
                        const Text(
                          'Sign in to Thoodhu',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Playfair Display',
                            fontWeight: FontWeight.w700,
                            fontSize: 26,
                            color: Color(0xFF2A1216),
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // ── Subtitle ──
                        Text(
                          'Continue your heartfelt journey.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            color: AppColors.muted,
                          ),
                        ),

                        const SizedBox(height: 28),

                        if (state.unverifiedEmail != null) ...[
                          _UnverifiedEmailNotice(
                            email: state.unverifiedEmail!,
                            onVerify: () => context.push(
                              '${AppRoutes.verifyEmail}?email='
                              '${Uri.encodeQueryComponent(state.unverifiedEmail!)}',
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // ── Form card ──
                        AuthFormCard(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Email
                                AuthTextField(
                                  controller: _emailCtrl,
                                  hint: 'Email',
                                  icon: Icons.mail_outline_rounded,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  validator: Validators.email,
                                ),
                                const SizedBox(height: 14),

                                // Password
                                AuthTextField(
                                  controller: _passCtrl,
                                  hint: 'Password',
                                  icon: Icons.lock_outline_rounded,
                                  obscureText: true,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  validator: Validators.password,
                                  onFieldSubmitted: (_) => _submit(),
                                ),

                                // Forgot password
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () =>
                                        context.push(AppRoutes.forgotPassword),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      'Forgot password?',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12.5,
                                        color: Color(0xFF801D36),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),

                                const AuthHeartDivider(),

                                // Sign In button
                                AuthPrimaryButton(
                                  label: 'Sign in',
                                  isLoading: state.isSubmitting,
                                  onPressed: _submit,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Don't have account?
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account?  ",
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => context.push(AppRoutes.register),
                              child: const Text(
                                'Register',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF801D36),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UnverifiedEmailNotice extends StatelessWidget {
  const _UnverifiedEmailNotice({required this.email, required this.onVerify});

  final String email;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF801D36);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF3F4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEDD5D9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.mark_email_unread_outlined,
                size: 18,
                color: primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Please confirm $email before signing in.',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    color: primary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onVerify,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Verify your email',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
