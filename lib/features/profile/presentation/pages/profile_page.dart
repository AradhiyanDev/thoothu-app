import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/delete_account_cubit.dart';
import 'package:thoothu/features/auth/presentation/cubit/logout_cubit.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';
import 'package:thoothu/features/profile/presentation/cubit/profile_stats_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ProfileStatsCubit>()..refresh()),
        BlocProvider(create: (_) => getIt<LogoutCubit>()),
        BlocProvider(create: (_) => getIt<DeleteAccountCubit>()),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<LogoutCubit, LogoutState>(
            listener: (context, state) {
              if (state.status.isSuccess) {
                context.go(AppRoutes.login);
              } else if (state.status.isFailure && state.errorMessage != null) {
                context.showErrorSnack(state.errorMessage!);
              }
            },
          ),
          BlocListener<DeleteAccountCubit, DeleteAccountState>(
            listener: (context, state) {
              if (state.status.isSuccess) {
                context.showSuccessSnack('Your account has been deleted.');
                context.go(AppRoutes.login);
              } else if (state.status.isFailure && state.errorMessage != null) {
                context.showErrorSnack(state.errorMessage!);
              }
            },
          ),
        ],
        child: const _MoreView(),
      ),
    );
  }
}

class _MoreView extends StatefulWidget {
  const _MoreView();

  @override
  State<_MoreView> createState() => _MoreViewState();
}

class _MoreViewState extends State<_MoreView> {
  UserProfile? _partner;

  @override
  void initState() {
    super.initState();
    _fetchPartner();
  }

  Future<void> _fetchPartner() async {
    final result = await getIt<GetMyPartner>()();
    if (!mounted) return;
    setState(() => _partner = result.dataOrNull);
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('About Thoothu'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Version 1.0.0 (1)'),
              SizedBox(height: 8),
              Text(
                'Thoothu is a private letter-writing app for two people in love. '
                'Write, send, and follow the journey of every letter you share.',
              ),
              SizedBox(height: 8),
              Text('© 2026 Thara Tech. All rights reserved.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _writeLetter() async {
    final session = context.read<SessionCubit>().state;
    if (session.profile?.partnerId == null) {
      context.showErrorSnack(
        'Connect with your partner before writing a letter.',
      );
      return;
    }
    context.push(AppRoutes.write);
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete your account?',
      message:
          'This permanently deletes your profile, letters, devices, notifications, and avatar. This cannot be undone.',
      confirmLabel: 'Delete account',
      cancelLabel: 'Cancel',
      destructive: true,
      icon: Icons.delete_forever_outlined,
    );
    if (!confirmed || !mounted) return;
    context.read<DeleteAccountCubit>().deleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final profile = session.profile;
    final displayName = profile?.displayName ?? 'Arun';

    return Scaffold(
      backgroundColor: AppColors.parchment,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            // Couple Profile Header matching UX design
            InkWell(
              onTap: () => context.push('/connect-partner'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    // Combined Couple Avatars
                    SizedBox(
                      width: 52,
                      height: 38,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            child: AppAvatar(
                              imageUrl: profile?.avatarUrl,
                              initials: displayName.isNotEmpty
                                  ? displayName[0]
                                  : 'A',
                              size: 34,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            child: AppAvatar(
                              imageUrl: _partner?.avatarUrl,
                              initials:
                                  _partner?.initials ??
                                  (session.profile?.partnerId != null
                                      ? 'P'
                                      : '?'),
                              size: 34,
                              backgroundColor: AppColors.muted,
                              foregroundColor: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text('❤️', style: TextStyle(fontSize: 14)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: session.profile?.partnerId != null
                                  ? AppColors.success.withValues(alpha: 0.1)
                                  : AppColors.muted.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: session.profile?.partnerId != null
                                    ? AppColors.success.withValues(alpha: 0.3)
                                    : AppColors.muted.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  session.profile?.partnerId != null
                                      ? Icons.check_circle_rounded
                                      : Icons.link_outlined,
                                  size: 10,
                                  color: session.profile?.partnerId != null
                                      ? AppColors.success
                                      : AppColors.muted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  session.profile?.partnerId != null
                                      ? 'Connected with your partner'
                                      : 'Tap to connect with your partner',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: session.profile?.partnerId != null
                                        ? AppColors.success
                                        : AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.muted,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Settings Menu List matching Phone mockup 13
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _MenuItem(
                    icon: Icons.person_rounded,
                    title: 'Profile',
                    onTap: () => context.push(AppRoutes.editProfile),
                  ),
                  const _MenuDivider(),
                  _MenuItem(
                    icon: Icons.edit_note_rounded,
                    title: 'Write Letter',
                    onTap: _writeLetter,
                  ),
                  const _MenuDivider(),
                  BlocBuilder<DeleteAccountCubit, DeleteAccountState>(
                    builder: (context, state) => _MenuItem(
                      icon: Icons.delete_outline_rounded,
                      title: 'Delete your account',
                      isDestructive: true,
                      isLoading: state.isSubmitting,
                      onTap: state.isSubmitting ? null : _confirmDeleteAccount,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── App information (Play Store requirements) ──
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _InfoTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy & Policy',
                    onTap: () => context.push(AppRoutes.privacyPolicy),
                  ),
                  const _MenuDivider(),
                  _InfoTile(
                    icon: Icons.description_outlined,
                    title: 'Terms & Conditions',
                    onTap: () => context.push(AppRoutes.termsAndConditions),
                  ),
                  const _MenuDivider(),
                  _InfoTile(
                    icon: Icons.info_outline_rounded,
                    title: 'About the app',
                    onTap: () => _showAbout(context),
                  ),
                  const _MenuDivider(),
                  _InfoTile(
                    icon: Icons.tag_rounded,
                    title: 'App version',
                    value: '1.0.0',
                  ),
                
                 
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Logout action
            Center(
              child: TextButton.icon(
                onPressed: () => context.read<LogoutCubit>().logout(),
                icon: const Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
                label: const Text(
                  'Sign Out',
                  style: TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.isDestructive = false,
    this.isLoading = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final bool isDestructive;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.error : AppColors.burgundy;
    final textColor = isDestructive ? AppColors.error : AppColors.ink;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
            if (isLoading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              )
            else
              Icon(
                Icons.chevron_right_rounded,
                color: isDestructive ? AppColors.error : AppColors.muted,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    this.value,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.burgundy, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 50,
      color: AppColors.border,
    );
  }
}
