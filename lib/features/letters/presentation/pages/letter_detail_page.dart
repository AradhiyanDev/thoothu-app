import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/presentation/cubit/letter_detail_cubit.dart';

class LetterDetailPage extends StatelessWidget {
  const LetterDetailPage({super.key, required this.letterId});

  final String letterId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LetterDetailCubit>(),
      child: _LetterDetailView(letterId: letterId),
    );
  }
}

class _LetterDetailView extends StatefulWidget {
  const _LetterDetailView({required this.letterId});

  final String letterId;

  @override
  State<_LetterDetailView> createState() => _LetterDetailViewState();
}

class _LetterDetailViewState extends State<_LetterDetailView> {
  @override
  void initState() {
    super.initState();
    final userId = context.read<SessionCubit>().state.user?.id ?? '';
    context.read<LetterDetailCubit>().load(widget.letterId, userId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.parchment,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.ink),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sharing your letter...')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_horiz_rounded, color: AppColors.ink),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<LetterDetailCubit, LetterDetailState>(
          builder: (context, state) {
            if (state.isLoading && state.thread == null) {
              return const Center(
                child: AppLoader(label: 'Unfolding your letter…'),
              );
            }

            final letter = state.thread?.root;
            if (state.isLoading && letter == null) {
              return const Center(
                child: AppLoader(label: 'Unfolding your letter…'),
              );
            }
            if (letter == null) {
              return Center(
                child: Text(
                  'Letter not found.',
                  style: GoogleFonts.poppins(color: AppColors.muted),
                ),
              );
            }
            final title = letter.title;
            final senderName = letter.sender?.displayName ?? 'Someone special';
            final dateStr = DateFormatter.relative(letter.createdAt);
            final content = letter.content;

            final currentUserId =
                context.read<SessionCubit>().state.user?.id ?? '';
            final isRecipient = letter.recipientId == currentUserId;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title: "Just Because... ❤️"
                  Text(
                    title,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Sender badge: Avatar + "From Kaviya, Today, 7:20 PM"
                  Row(
                    children: [
                      AppAvatar(
                        imageUrl: letter.sender?.avatarUrl,
                        initials: senderName.isNotEmpty ? senderName[0] : 'K',
                        size: 28,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'From $senderName, $dateStr',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Parchment scroll sheet with wax seal and ribbon at the bottom
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF8),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFEFE4D6)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x105E2A34),
                          blurRadius: 22,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Letter body in romantic font
                        Text(
                          content,
                          style: GoogleFonts.caveat(
                            fontSize: 22,
                            height: 1.6,
                            color: const Color(0xFF3B2A2A),
                          ),
                        ),
                        const SizedBox(height: 36),

                        if (isRecipient)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => context.push(
                                  AppRoutes.reply(letter.id),
                                  extra: letter,
                                ),
                                icon: const Icon(Icons.reply_rounded, size: 18),
                                label: const Text('Reply'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.burgundy,
                                  foregroundColor: AppColors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Realistic Wax Seal with Ribbon & Floral corner at bottom
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Spacer(),
                            // Wax Seal with Heart impression
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.burgundy,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.burgundy.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Dried Floral decoration
                            const Opacity(
                              opacity: 0.8,
                              child: Text('🌸', style: TextStyle(fontSize: 26)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
