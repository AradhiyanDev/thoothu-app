import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/verify_email_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_components.dart';

class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<VerifyEmailCubit>()..initWithEmail(email),
      child: _VerifyEmailView(email: email),
    );
  }
}

class _VerifyEmailView extends StatelessWidget {
  const _VerifyEmailView({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F1EA),
      body: Stack(
        children: [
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
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: BlocConsumer<VerifyEmailCubit, VerifyEmailState>(
                  listener: (context, state) {
                    if (state.errorMessage != null) {
                      context.showErrorSnack(state.errorMessage!);
                    }
                    if (state.infoMessage != null) {
                      context.showSuccessSnack(state.infoMessage!);
                    }
                  },
                  builder: (context, state) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Mail Envelope Icon Badge
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDE7E9),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF801D36)
                                  .withValues(alpha: 0.15),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF801D36)
                                    .withValues(alpha: 0.1),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.mark_email_unread_rounded,
                            size: 40,
                            color: Color(0xFF801D36),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Title
                        const Text(
                          'Check your email',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Playfair Display',
                            fontWeight: FontWeight.w700,
                            fontSize: 26,
                            color: Color(0xFF2A1216),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Subtitle
                        Text(
                          'We sent a confirmation link to your email. Tap the link to verify your account and begin your journey.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            color: AppColors.muted,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Display Registered Email Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFEDD5D9),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF801D36)
                                    .withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.mail_outline_rounded,
                                size: 18,
                                color: Color(0xFF801D36),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  email.isNotEmpty ? email : state.email,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2A1216),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (state.errorMessage != null) ...[
                          const SizedBox(height: 16),
                          AppInlineError(message: state.errorMessage!),
                        ],

                        const SizedBox(height: 28),

                        // Resend Confirmation Email Button
                        AppButton(
                          label: state.resendCooldown > 0
                              ? 'Resend in ${state.resendCooldown}s'
                              : 'Resend Confirmation Email',
                          icon: Icons.refresh_rounded,
                          isLoading: state.isResending,
                          onPressed: state.canResend
                              ? () => context.read<VerifyEmailCubit>().resend()
                              : null,
                        ),

                        const SizedBox(height: 14),

                        // Change Email Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton(
                            onPressed: () => context.go(AppRoutes.register),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFF801D36),
                                width: 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Change Email',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Color(0xFF801D36),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Back to Sign In Link
                        TextButton(
                          onPressed: () => context.go(AppRoutes.login),
                          child: const Text(
                            'Back to Login',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                              color: Color(0xFF801D36),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
