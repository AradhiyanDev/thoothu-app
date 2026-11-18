import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/constants/app_assets.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/home/domain/entities/home_summary.dart';
import 'package:thoothu/features/home/presentation/cubit/home_cubit.dart';
import 'package:thoothu/features/profile/domain/entities/partner_request.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.requestId});

  final String? requestId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<HomeCubit>()..load(),
      child: _HomeView(requestId: requestId),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView({this.requestId});

  final String? requestId;

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  UserProfile? _partner;

  @override
  void initState() {
    super.initState();
    _fetchPartner();
    if (widget.requestId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showPendingRequestDialog(widget.requestId!);
      });
    }
  }

  Future<void> _showPendingRequestDialog(String requestId) async {
    final result = await getIt<GetPendingPartnerRequests>()();
    if (!mounted) return;
    final requests = result.dataOrNull ?? [];
    PartnerRequest? req;
    for (final r in requests) {
      if (r.id == requestId) {
        req = r;
        break;
      }
    }
    if (req == null) return;
    final request = req;
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                _AvatarCircle(
                  imageUrl: request.fromUser.avatarUrl,
                  initials: request.fromUser.initials,
                  size: 72,
                ),
                const SizedBox(height: 12),
                Text(
                  request.fromUser.displayName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '@${request.fromUser.username}',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 8),
                const Text(
                  'wants to connect with you',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.of(dialogContext).pop();
                          final r = await getIt<RespondPartnerRequest>()(
                            request.id,
                            false,
                          );
                          if (!mounted) return;
                          r.fold(
                            onSuccess: (_) =>
                                context.showSuccessSnack('Request declined.'),
                            onFailure: (f) =>
                                context.showErrorSnack(f.message),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: BorderSide(color: AppColors.error),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(dialogContext).pop();
                          final r = await getIt<RespondPartnerRequest>()(
                            request.id,
                            true,
                          );
                          if (!mounted) return;
                          r.fold(
                            onSuccess: (_) {
                              context.showSuccessSnack('Partner connected! 💕');
                              _fetchPartner();
                            },
                            onFailure: (f) =>
                                context.showErrorSnack(f.message),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.burgundy,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _fetchPartner() async {
    final result = await getIt<GetMyPartner>()();
    if (!mounted) return;
    setState(() => _partner = result.dataOrNull);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final profile = session.profile;
    final displayName = profile?.displayName ?? '';
    final firstName = displayName.isNotEmpty
        ? displayName.split(RegExp(r'\s+')).first
        : 'there';
    final initials = profile?.initials ?? '?';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F1EA),
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<HomeCubit, HomeState>(
          listenWhen: (prev, curr) =>
              curr.errorMessage != null &&
              prev.errorMessage != curr.errorMessage,
          listener: (context, state) {
            context.showErrorSnack(state.errorMessage!);
            context.read<HomeCubit>().clearError();
          },
          builder: (context, state) {
            if (state.status == FormStatus.submitting &&
                state.summary.recentReceived.isEmpty &&
                state.summary.recentSent.isEmpty) {
              return const _HomeSkeleton();
            }

            if (state.status == FormStatus.failure &&
                state.summary.recentReceived.isEmpty &&
                state.summary.recentSent.isEmpty) {
              return RefreshIndicator(
                color: AppColors.burgundy,
                onRefresh: () async {
                  await context.read<HomeCubit>().refresh();
                  await _fetchPartner();
                },
                child: ListView(
                  children: [
                    const SizedBox(height: 100),
                    AppErrorView(
                      title: 'Could not load your letters',
                      message: state.errorMessage ?? 'Please try again.',
                      onRetry: () => context.read<HomeCubit>().load(),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              color: AppColors.burgundy,
              onRefresh: () async {
                await context.read<HomeCubit>().refresh();
                await _fetchPartner();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                children: [
                  // ── Top Header Row ──
                  _HomeHeader(
                    initials: initials,
                    avatarUrl: profile?.avatarUrl,
                  ),

                  const SizedBox(height: 20),

                  // ── Hero Greeting & Mailbox Banner ──
                  _GreetingMailboxBanner(firstName: firstName),

                  const SizedBox(height: 16),

                  // ── Partner Connection Status Card ──
                  _PartnerStatusCard(
                    myName: firstName,
                    myInitials: initials,
                    myAvatarUrl: profile?.avatarUrl,
                    partner: _partner,
                    onConnectPressed: () async {
                      await context.push(AppRoutes.connectPartner);
                      _fetchPartner();
                    },
                  ),

                  const SizedBox(height: 16),


                  // ── Recent Letters Section ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Letters',
                        style: TextStyle(
                          fontFamily: 'Playfair Display',
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: Color(0xFF2A1216),
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            context.push(AppRoutes.lettersTab('received')),
                        child: const Text(
                          'See All',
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

                  const SizedBox(height: 12),

                  // ── Recent Letters List ──
                  _buildRecentLetters(context, state),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRecentLetters(BuildContext context, HomeState state) {
    final recent = state.summary.recentActivity.take(4).toList();
    if (recent.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1E4E6)),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.mail_outline_rounded,
              size: 32,
              color: AppColors.muted,
            ),
            const SizedBox(height: 10),
            const Text(
              'No letters yet',
              style: TextStyle(
                fontFamily: 'Playfair Display',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Write the first one and it will appear here.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppColors.muted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.write),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Write a letter'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.burgundy,
                side: const BorderSide(color: Color(0xFF801D36)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: recent.map((letter) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _RecentLetterCard(
            letter: letter,
            onTap: () {
              if (letter.isReceived) {
                context.push(AppRoutes.letter(letter.id));
              } else {
                context.push(AppRoutes.sentLetter(letter.id));
              }
            },
          ),
        );
      }).toList(),
    );
  }
}

// ─────────────────────────────────────────────
// Header Row
// ─────────────────────────────────────────────

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.initials, this.avatarUrl});
  final String initials;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'THOODHU',
          style: TextStyle(
            fontFamily: 'Playfair Display',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: Color(0xFF801D36),
            letterSpacing: 2.0,
          ),
        ),
        Row(
          children: [
            // Notification bell
            _IconCircleButton(
              icon: Icons.notifications_none_rounded,
              onTap: () => context.push(AppRoutes.notifications),
            ),
            const SizedBox(width: 10),
            // User avatar
            GestureDetector(
              onTap: () => context.push(AppRoutes.profile),
              child: _AvatarCircle(
                imageUrl: avatarUrl,
                initials: initials,
                size: 38,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _IconCircleButton extends StatelessWidget {
  const _IconCircleButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFEDD5D9), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 19, color: const Color(0xFF801D36)),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Greeting + Mailbox Banner
// ─────────────────────────────────────────────

class _GreetingMailboxBanner extends StatelessWidget {
  const _GreetingMailboxBanner({required this.firstName});
  final String firstName;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 118,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 10,
            bottom: 0,
            right: 128,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Hi $firstName',
                        style: const TextStyle(
                          fontFamily: 'Playfair Display',
                          fontWeight: FontWeight.w700,
                          fontSize: 26,
                          color: Color(0xFF2A1216),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('❤️', style: TextStyle(fontSize: 20)),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Share a letter, a thought, or\na little piece of your heart.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    color: Color(0xFF6E565B),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -8,
            top: -6,
            bottom: -8,
            width: 130,
            child: Image.asset(
              AppAssets.mailbox,
              fit: BoxFit.contain,
              alignment: Alignment.centerRight,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Partner Connection Status Card
// ─────────────────────────────────────────────

class _PartnerStatusCard extends StatelessWidget {
  const _PartnerStatusCard({
    required this.myName,
    required this.myInitials,
    required this.myAvatarUrl,
    required this.partner,
    required this.onConnectPressed,
  });

  final String myName;
  final String myInitials;
  final String? myAvatarUrl;
  final UserProfile? partner;
  final VoidCallback onConnectPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1E4E6), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF801D36).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // My avatar + name
          _ProfilePip(
            name: myName,
            initials: myInitials,
            avatarUrl: myAvatarUrl,
          ),

          // Heart separator
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Icon(
              Icons.favorite_rounded,
              size: 20,
              color: Color(0xFFC73652),
            ),
          ),

          // Partner avatar / placeholder
          partner != null
              ? _ProfilePip(
                  name: partner!.displayName,
                  initials: partner!.initials,
                  avatarUrl: partner!.avatarUrl,
                )
              : _NoPartnerPip(),

          const Spacer(),

          // Connect button (only shown when no partner)
          if (partner == null)
            GestureDetector(
              onTap: onConnectPressed,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8E8EB),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF801D36).withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.link_rounded,
                      size: 14,
                      color: Color(0xFF801D36),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Connect\nPartner',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF801D36),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfilePip extends StatelessWidget {
  const _ProfilePip({
    required this.name,
    required this.initials,
    this.avatarUrl,
  });
  final String name;
  final String initials;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AvatarCircle(imageUrl: avatarUrl, initials: initials, size: 44),
        const SizedBox(height: 4),
        Text(
          name,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2A1216),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _NoPartnerPip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF801D36).withValues(alpha: 0.3),
              width: 1.5,
              // dashed look via strokeDashPattern isn't supported in Border directly
              // so we use a DashedCircle or just a dotted border style
            ),
            color: const Color(0xFFFDE7E9).withValues(alpha: 0.4),
          ),
          child: const Icon(
            Icons.person_add_outlined,
            size: 20,
            color: Color(0xFF801D36),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'No partner yet',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

// Recent Letter Card
// ─────────────────────────────────────────────

class _RecentLetterCard extends StatelessWidget {
  const _RecentLetterCard({required this.letter, required this.onTap});

  final HomeLetterPreview letter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUnread = letter.isUnread;
    final isReceived = letter.isReceived;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isUnread
              ? const Color(0xFFFFF5F7)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUnread
                ? const Color(0xFFEFC5CC)
                : const Color(0xFFF1E4E6),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Sender / recipient avatar
            Stack(
              clipBehavior: Clip.none,
              children: [
                _AvatarCircle(
                  imageUrl: letter.personAvatarUrl,
                  initials: letter.personName.isNotEmpty
                      ? letter.personName[0].toUpperCase()
                      : '?',
                  size: 44,
                ),
                if (isUnread)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: const BoxDecoration(
                        color: Color(0xFFC73652),
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: Colors.white, width: 1.8),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          letter.title.isNotEmpty
                              ? letter.title
                              : 'Heartfelt Note',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2A1216),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusChip(
                        label: letter.statusLabel,
                        isUnread: isUnread,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        isReceived
                            ? Icons.call_received_rounded
                            : Icons.call_made_rounded,
                        size: 11,
                        color: const Color(0xFF8C7B80),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          isReceived
                              ? '${letter.personName} · ${DateFormatter.relative(letter.createdAt)}'
                              : 'To ${letter.personName} · ${DateFormatter.relative(letter.createdAt)}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11.5,
                            color: Color(0xFF8C7B80),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: Color(0xFFB5A4A7),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.isUnread});
  final String label;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isUnread
            ? const Color(0xFFFDECEF)
            : const Color(0xFFF4F0EC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: isUnread
              ? const Color(0xFFC73652)
              : const Color(0xFF7D6E70),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Shared Avatar Circle Widget
// ─────────────────────────────────────────────

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({
    required this.initials,
    required this.size,
    this.imageUrl,
  });

  final String? imageUrl;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFDE7E9),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF801D36).withValues(alpha: 0.2),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: imageUrl != null && imageUrl!.isNotEmpty
          ? ClipOval(
              child: Image.network(
                imageUrl!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _Initials(
                  text: initials,
                  size: size,
                ),
              ),
            )
          : _Initials(text: initials, size: size),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.text, required this.size});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Playfair Display',
        fontSize: size * 0.38,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF801D36),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Home loading skeleton (shimmer)
// ─────────────────────────────────────────────
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: const [
        AppShimmerBox(height: 24, width: 160, radius: 8),
        SizedBox(height: 8),
        AppShimmerBox(height: 14, width: 220, radius: 6),
        SizedBox(height: 20),
        AppShimmerBox(height: 120, radius: 24),
        SizedBox(height: 20),
        AppShimmerBox(height: 80, radius: 20),
        SizedBox(height: 12),
        AppShimmerBox(height: 80, radius: 20),
        SizedBox(height: 12),
        AppShimmerBox(height: 80, radius: 20),
        SizedBox(height: 20),
        AppShimmerBox(height: 16, width: 120, radius: 6),
        SizedBox(height: 12),
        AppShimmerBox(height: 60, radius: 16),
        SizedBox(height: 8),
        AppShimmerBox(height: 60, radius: 16),
      ],
    );
  }
}
