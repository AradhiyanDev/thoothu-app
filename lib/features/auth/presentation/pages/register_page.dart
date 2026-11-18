import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/features/auth/presentation/cubit/register_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_components.dart';

// ─────────────────────────────────────────────
// Register Page  (Screen 3 from spec)
// ─────────────────────────────────────────────

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RegisterCubit>(),
      child: const _RegisterForm(),
    );
  }
}

class _RegisterForm extends StatefulWidget {
  const _RegisterForm();

  @override
  State<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<_RegisterForm> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _acceptTerms = true;
  bool _acceptPrivacy = true;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptTerms || !_acceptPrivacy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please accept the Terms & Conditions and Privacy Policy.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<RegisterCubit>().register(
      fullName: _fullNameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterCubit, RegisterState>(
      listener: (context, state) {
        if (state.status.isSuccess && state.requiresEmailVerification) {
          context.go(
            '/verify-email?email=${Uri.encodeQueryComponent(state.email)}',
          );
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
        final isSubmitting = state.isSubmitting;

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
                        // ── Back button ──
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
                          'Create your account',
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
                          'A little romance, delivered with care.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            color: AppColors.muted,
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ── Form card ──
                        AuthFormCard(
                          child: Form(
                            key: _formKey,
                            child: AutofillGroup(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Full name
                                  AuthTextField(
                                    controller: _fullNameCtrl,
                                    hint: 'Full name',
                                    icon: Icons.person_outline_rounded,
                                    keyboardType: TextInputType.name,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.name],
                                    validator: Validators.fullName,
                                  ),
                                  const SizedBox(height: 14),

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
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    validator: Validators.password,
                                  ),
                                  const SizedBox(height: 14),

                                  // Confirm password
                                  AuthTextField(
                                    controller: _confirmCtrl,
                                    hint: 'Confirm password',
                                    icon: Icons.lock_outline_rounded,
                                    obscureText: true,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    validator: (v) =>
                                        Validators.confirmPassword(
                                          v,
                                          _passCtrl.text,
                                        ),
                                    onFieldSubmitted: (_) => _submit(),
                                  ),

                                  const SizedBox(height: 14),

                                  // Terms & Conditions Checkbox
                                  InkWell(
                                    onTap: () => setState(
                                      () => _acceptTerms = !_acceptTerms,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: Checkbox(
                                              value: _acceptTerms,
                                              activeColor:
                                                  const Color(0xFF801D36),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              onChanged: (v) => setState(
                                                () =>
                                                    _acceptTerms = v ?? false,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: GestureDetector(
                                              onTap: () => context.push(
                                                AppRoutes.termsAndConditions,
                                              ),
                                              child: Text(
                                                'I accept the Terms & Conditions',
                                                style: TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 12.5,
                                                  color: const Color(0xFF2A1216),
                                                  decoration:
                                                      TextDecoration.underline,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Privacy Policy Checkbox
                                  InkWell(
                                    onTap: () => setState(
                                      () => _acceptPrivacy = !_acceptPrivacy,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: Checkbox(
                                              value: _acceptPrivacy,
                                              activeColor:
                                                  const Color(0xFF801D36),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              onChanged: (v) => setState(
                                                () => _acceptPrivacy =
                                                    v ?? false,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: GestureDetector(
                                              onTap: () => context.push(
                                                AppRoutes.privacyPolicy,
                                              ),
                                              child: Text(
                                                'I accept the Privacy Policy',
                                                style: TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 12.5,
                                                  color: const Color(0xFF2A1216),
                                                  decoration:
                                                      TextDecoration.underline,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  // Create account button ❤
                                  AuthPrimaryButton(
                                    label: 'Create account',
                                    icon: Icons.favorite_outline_rounded,
                                    isLoading: isSubmitting,
                                    onPressed: _submit,
                                  ),

                                  const SizedBox(height: 20),

                                  // "or" divider
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          height: 1,
                                          color: const Color(0xFFEDD5D9),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text(
                                          'or',
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 13,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          height: 1,
                                          color: const Color(0xFFEDD5D9),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 16),

                                  // Continue with Google (outlined)
                                  _GoogleOutlinedButton(
                                    isLoading: isSubmitting,
                                    onPressed: () => context
                                        .read<RegisterCubit>()
                                        .signInWithGoogle(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Already have an account?
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Already have an account?  ',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => context.go(AppRoutes.signIn),
                              child: const Text(
                                'Sign in',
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

// ─────────────────────────────────────────────
// Google outlined button
// ─────────────────────────────────────────────

class _GoogleOutlinedButton extends StatelessWidget {
  const _GoogleOutlinedButton({
    required this.isLoading,
    required this.onPressed,
  });

  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF801D36),
          side: const BorderSide(color: Color(0xFFEDD5D9), width: 1.5),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    'assets/images/logo/google-icon-logo-svgrepo-com.svg',
                    width: 22,
                    height: 22,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Continue with Google',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      color: Color(0xFF801D36),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
