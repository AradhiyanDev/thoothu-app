import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/compose_letter_cubit.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class WriteLetterPage extends StatefulWidget {
  const WriteLetterPage({super.key, this.initialRecipient});

  final UserProfile? initialRecipient;

  @override
  State<WriteLetterPage> createState() => _WriteLetterPageState();
}

class _WriteLetterPageState extends State<WriteLetterPage> {
  late final ComposeLetterCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = getIt<ComposeLetterCubit>();
    if (widget.initialRecipient != null) {
      _cubit.setRecipient(widget.initialRecipient!);
    } else {
      _loadPartnerIfNeeded();
    }
  }

  Future<void> _loadPartnerIfNeeded() async {
    final result = await getIt<GetMyPartner>()();
    if (!mounted) return;
    result.fold(
      onSuccess: (partner) {
        if (mounted && partner != null) {
          _cubit.setRecipient(partner);
        }
      },
      onFailure: (_) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => _cubit, child: const _WriteLetterView());
  }
}

class _WriteLetterView extends StatefulWidget {
  const _WriteLetterView();

  @override
  State<_WriteLetterView> createState() => _WriteLetterViewState();
}

class _WriteLetterViewState extends State<_WriteLetterView> {
  final _titleController = TextEditingController(text: 'Just Because... ❤️');
  final _contentController = TextEditingController();

  double _fontSize = 17.0;
  Color _selectedInk = const Color(0xFF3B2A2A);
  final List<Color> _inkColors = const [
    Color(0xFF3B2A2A), // Dark sepia
    Color(0xFFC73652), // Romantic heart red
    Color(0xFF7A2032), // Vintage burgundy
    Color(0xFFB86B4D), // Terracotta
    Color(0xFF1F1F1F), // Classic black
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _sendLetter() {
    FocusScope.of(context).unfocus();
    final cubit = context.read<ComposeLetterCubit>();
    final content = _contentController.text.trim();

    if (content.isEmpty) {
      context.showErrorSnack('Please write your thoughts before sending.');
      return;
    }

    final recipient = cubit.state.recipient;
    if (recipient == null) {
      context.showErrorSnack('Your partner is not connected.');
      return;
    }

    final title = _titleController.text.trim().isEmpty
        ? 'Just Because... ❤️'
        : _titleController.text.trim();
    cubit.setTitle(title);
    cubit.setContent(content);

    final draft = LetterDraft(
      recipientId: recipient.id,
      recipientUsername: recipient.username,
      recipientDisplayName: recipient.displayName,
      recipientAvatarUrl: recipient.avatarUrl,
      title: title,
      content: content,
      themeId: 'classic',
    );

    context.push(AppRoutes.writePreview, extra: draft);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.parchment,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
        ),
        title: const Text(
          'Write a Letter',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Attach photo to your letter.')),
              );
            },
            icon: const Icon(Icons.image_outlined, color: AppColors.ink),
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Formatting Toolbar: Font sizes & Ink colors matching UX design
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    // Font sizes: Aa, Aa, A
                    _FontSizeButton(
                      label: 'Aa',
                      size: 14,
                      isSelected: _fontSize == 15,
                      onTap: () => setState(() => _fontSize = 15),
                    ),
                    const SizedBox(width: 6),
                    _FontSizeButton(
                      label: 'Aa',
                      size: 17,
                      isSelected: _fontSize == 17,
                      onTap: () => setState(() => _fontSize = 17),
                    ),
                    const SizedBox(width: 6),
                    _FontSizeButton(
                      label: 'A',
                      size: 20,
                      isSelected: _fontSize == 21,
                      onTap: () => setState(() => _fontSize = 21),
                    ),
                    const Spacer(),
                    // Ink color options
                    for (final color in _inkColors) ...[
                      GestureDetector(
                        onTap: () => setState(() => _selectedInk = color),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: _selectedInk == color
                                ? Border.all(color: AppColors.white, width: 2)
                                : null,
                            boxShadow: _selectedInk == color
                                ? [
                                    BoxShadow(
                                      color: color.withValues(alpha: 0.5),
                                      blurRadius: 4,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Send Letter Pill Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _sendLetter,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text(
                    'Send Letter',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.burgundy,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
          child: BlocBuilder<ComposeLetterCubit, ComposeLetterState>(
            builder: (context, state) {
              final recipient = state.recipient;

              return Container(
                constraints: const BoxConstraints(minHeight: 460),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEFE4D6)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0E5E2A34),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
                child: Stack(
                  children: [
                    // Top-right corner floral decoration
                    Positioned(
                      top: -6,
                      right: -6,
                      child: Opacity(
                        opacity: 0.75,
                        child: Text('🌸', style: TextStyle(fontSize: 26)),
                      ),
                    ),
                    // Bottom-right corner floral decoration
                    Positioned(
                      bottom: -6,
                      right: -6,
                      child: Opacity(
                        opacity: 0.75,
                        child: Text('🌺', style: TextStyle(fontSize: 24)),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Salutation: "Dear [Partner Name], ❤️" with partner avatar
                        if (recipient != null) ...[
                          Row(
                            children: [
                              AppAvatar(
                                imageUrl: recipient.avatarUrl,
                                initials: recipient.initials,
                                size: 32,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Dear ${recipient.displayName}, ❤️',
                                style: GoogleFonts.caveat(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.burgundy,
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          const Text(
                            'Loading your partner...',
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        // Multiline Letter Content TextField
                        TextField(
                          controller: _contentController,
                          maxLines: null,
                          minLines: 12,
                          style: GoogleFonts.caveat(
                            fontSize: _fontSize + 4,
                            color: _selectedInk,
                            height: 1.5,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Pour your heart out here...',
                            hintStyle: TextStyle(
                              color: Color(0xFFB5A69B),
                              fontStyle: FontStyle.italic,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FontSizeButton extends StatelessWidget {
  const _FontSizeButton({
    required this.label,
    required this.size,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final double size;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.blush : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: size,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.burgundy : AppColors.muted,
          ),
        ),
      ),
    );
  }
}
