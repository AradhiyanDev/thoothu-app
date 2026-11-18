import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/profile/presentation/cubit/public_profile_cubit.dart';

class PublicProfilePage extends StatelessWidget {
  const PublicProfilePage({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PublicProfileCubit>()..load(userId),
      child: BlocBuilder<PublicProfileCubit, PublicProfileState>(
        builder: (context, state) {
          final profile = state.profile;
          final isSelf =
              context.read<SessionCubit>().state.user?.id == profile?.id;

          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: SafeArea(
              child: state.status.isSubmitting && profile == null
                  ? const AppLoader(label: 'Opening profile…')
                  : state.errorMessage != null && profile == null
                  ? AppErrorView(
                      message: state.errorMessage!,
                      onRetry: () =>
                          context.read<PublicProfileCubit>().load(userId),
                    )
                  : profile == null
                  ? const SizedBox.shrink()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      child: Column(
                        children: [
                          AppAvatar(
                            imageUrl: profile.avatarUrl,
                            initials: profile.initials,
                            size: 108,
                            showBorder: true,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            profile.displayName,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '@${profile.username}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.muted),
                          ),
                          const SizedBox(height: 26),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                _InfoRow(
                                  icon: Icons.calendar_today_outlined,
                                  label: 'On Thoothu since',
                                  value: profile.createdAt == null
                                      ? 'Recently'
                                      : DateFormatter.monthYear(
                                          profile.createdAt!,
                                        ),
                                ),
                                const SizedBox(height: 14),
                                _InfoRow(
                                  icon: Icons.alternate_email_rounded,
                                  label: 'Username',
                                  value: '@${profile.username}',
                                ),
                              ],
                            ),
                          ),
                          if (!isSelf) ...[
                            const SizedBox(height: 22),
                            AppButton(
                              label: 'Write them a letter',
                              icon: Icons.mail_outline_rounded,
                              onPressed: () =>
                                  context.push('/write', extra: profile),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Text(
                            'Letters are private between the two of you.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.rose),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}
