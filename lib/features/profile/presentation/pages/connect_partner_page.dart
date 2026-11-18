import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_components.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class ConnectPartnerPage extends StatefulWidget {
  const ConnectPartnerPage({super.key});

  @override
  State<ConnectPartnerPage> createState() => _ConnectPartnerPageState();
}

class _ConnectPartnerPageState extends State<ConnectPartnerPage> {
  final _codeController = TextEditingController();
  bool _isLoading = false;
  bool _isCreating = false;
  UserProfile? _partner;
  bool _loadingPartner = true;
  String? _myCode;
  bool _loadingCode = true;
  UserProfile? _verifiedProfile;
  bool _verifying = false;
  bool _sendingRequest = false;

  @override
  void initState() {
    super.initState();
    _loadPartner();
    _loadMyCode();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _loadPartner() async {
    setState(() => _loadingPartner = true);
    final result = await getIt<GetMyPartner>()();
    if (!mounted) return;
    setState(() {
      _partner = result.dataOrNull;
      _loadingPartner = false;
    });
  }

  Future<void> _loadMyCode() async {
    setState(() => _loadingCode = true);
    final result = await getIt<CreateInviteCode>()();
    if (!mounted) return;
    setState(() {
      _myCode = result.dataOrNull;
      _loadingCode = false;
    });
  }

  Future<void> _onVerifyCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      context.showErrorSnack('Please enter an invite code.');
      return;
    }
    setState(() {
      _verifying = true;
      _verifiedProfile = null;
    });
    final result = await getIt<GetInviteCreatorProfile>()(code);
    if (!mounted) return;
    setState(() => _verifying = false);
    result.fold(
      onSuccess: (profile) {
        if (profile == null) {
          context.showErrorSnack('Invalid invite code.');
        } else {
          setState(() => _verifiedProfile = profile);
        }
      },
      onFailure: (failure) => context.showErrorSnack(failure.message),
    );
  }

  Future<void> _onSendRequest() async {
    if (_verifiedProfile == null) return;
    setState(() => _sendingRequest = true);
    final result = await getIt<SendPartnerRequest>()(
      _codeController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _sendingRequest = false);
    result.fold(
      onSuccess: (_) {
        context.showSuccessSnack('Partner request sent!');
        _codeController.clear();
        setState(() => _verifiedProfile = null);
      },
      onFailure: (failure) => context.showErrorSnack(failure.message),
    );
  }

  Future<void> _onUnlink() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Disconnect partner?',
      message:
          'This will unlink you from your partner. You can connect again later with a new invite code.',
      confirmLabel: 'Disconnect',
      destructive: true,
      icon: Icons.link_off_rounded,
    );
    if (!confirmed || !mounted) return;
    setState(() => _isLoading = true);
    final result = await getIt<UnlinkPartner>()();
    if (!mounted) return;
    setState(() => _isLoading = false);
    result.fold(
      onSuccess: (_) async {
        await _loadPartner();
        await _loadMyCode();
        if (!mounted) return;
        await context.read<SessionCubit>().refreshProfile();
        if (!mounted) return;
        context.showSuccessSnack('Partner disconnected.');
      },
      onFailure: (failure) => context.showErrorSnack(failure.message),
    );
  }

  Future<void> _onCreateCode() async {
    setState(() => _isCreating = true);
    final result = await getIt<CreateInviteCode>()();
    if (!mounted) return;
    setState(() => _isCreating = false);
    result.fold(
      onSuccess: (code) => _showCodeSheet(code),
      onFailure: (failure) => context.showErrorSnack(failure.message),
    );
  }

  void _showCodeSheet(String code) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                const Icon(
                  Icons.favorite_rounded,
                  color: Color(0xFF801D36),
                  size: 38,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your Invite Code',
                  style: TextStyle(
                    fontFamily: 'Playfair Display',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A1216),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Share this code with your partner so they can connect with you on Thoodhu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE7E9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF801D36).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    code,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 4,
                      color: Color(0xFF801D36),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Copy Code',
                  icon: Icons.copy_rounded,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    Navigator.of(sheetContext).pop();
                    context.showSuccessSnack('Code copied to clipboard!');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final profile = session.profile;
    final displayName = profile?.displayName ?? 'Ashwini';
    final firstName = displayName.split(RegExp(r'\s+')).first;
    final initials = profile?.initials ?? 'A';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F1EA),
      body: Stack(
        children: [
          // ── Bottom floral / leaf decorations matching UX mockup ──
          Positioned(
            bottom: -10,
            left: -10,
            child: CustomPaint(
              size: const Size(110, 110),
              painter: _CornerBotanicalPainter(isLeft: true),
            ),
          ),
          Positioned(
            bottom: -10,
            right: -10,
            child: CustomPaint(
              size: const Size(110, 110),
              painter: _CornerBotanicalPainter(isLeft: false),
            ),
          ),

          SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.translucent,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── App Bar Row ──
                    Row(
                      children: [
                        AuthBackButton(
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Connect Partner',
                              style: const TextStyle(
                                fontFamily: 'Playfair Display',
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                                color: Color(0xFF2A1216),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 40), // Balance back button
                      ],
                    ),

                    const SizedBox(height: 18),

                    // ── Header Illustration: Two Envelopes with Hearts & Leaves ──
                    const _TwoEnvelopesIllustration(),

                    const SizedBox(height: 20),

                    // ── Title & Subtitle ──
                    const Text(
                      'Connect with your partner',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        color: Color(0xFF2A1216),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Join your hearts on Thoodhu and\nstart sharing letters, memories and more.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: AppColors.muted,
                          height: 1.45,
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Connection Status Row ──
                    _PartnerConnectionVisual(
                      myName: firstName,
                      myInitials: initials,
                      myAvatarUrl: profile?.avatarUrl,
                      partner: _partner,
                      loading: _loadingPartner,
                    ),

                    const SizedBox(height: 32),

                    if (_partner == null) ...[
                      // ── My Invite Code Card ──
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFEDD5D9),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Your invite code',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _loadingCode
                                        ? 'Generating...'
                                        : (_myCode ?? '—'),
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 3,
                                      color: Color(0xFF801D36),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _myCode == null
                                  ? null
                                  : () {
                                      Clipboard.setData(
                                        ClipboardData(text: _myCode!),
                                      );
                                      context.showSuccessSnack(
                                        'Code copied to clipboard!',
                                      );
                                    },
                              icon: const Icon(
                                Icons.copy_rounded,
                                color: Color(0xFF801D36),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // ── Enter Invite Code Text Field ──
                      Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFEDD5D9),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF801D36,
                              ).withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.confirmation_number_outlined,
                              size: 20,
                              color: Color(0xFF801D36),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _codeController,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14.5,
                                  color: Color(0xFF2A1216),
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'Enter invite code',
                                  hintStyle: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14,
                                    color: Color(0xFF9E8A8F),
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ── Connect Partner Button (Burgundy gradient pill) ──
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF9E2C44), Color(0xFF6B1729)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF801D36,
                                ).withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _verifying ? null : _onVerifyCode,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.link_rounded,
                                        size: 20,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Verify Code',
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: Colors.white,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),

                      if (_verifiedProfile != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFEDD5D9)),
                          ),
                          child: Row(
                            children: [
                              AppAvatar(
                                imageUrl: _verifiedProfile!.avatarUrl,
                                initials: _verifiedProfile!.initials,
                                size: 52,
                                showBorder: true,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _verifiedProfile!.displayName,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF2A1216),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '@${_verifiedProfile!.username}',
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 13,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _sendingRequest ? null : _onSendRequest,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF801D36),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: _sendingRequest
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'Send Request',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      // ── "or" Divider ──
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 1,
                              color: const Color(0xFFEDD5D9),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14),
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

                      const SizedBox(height: 24),

                      // ── Bottom Action Card: Create Invite Code ──
                      GestureDetector(
                        onTap: _isCreating ? null : _onCreateCode,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFF1E4E6),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF801D36,
                                ).withValues(alpha: 0.05),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDE7E9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.group_add_outlined,
                                  size: 22,
                                  color: Color(0xFF801D36),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "Don't have a code?",
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _isCreating
                                          ? 'Generating code...'
                                          : 'Create Invite Code',
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF801D36),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 22,
                                color: Color(0xFF801D36),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      // Already connected celebration banner
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF1E4E6)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF801D36,
                              ).withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.favorite_rounded,
                              color: Color(0xFF801D36),
                              size: 34,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Connected with ${_partner?.displayName ?? "Your Partner"} ❤️',
                              style: const TextStyle(
                                fontFamily: 'Playfair Display',
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2A1216),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'You can now write and exchange letters privately.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            AppButton(
                              label: 'Write a Letter',
                              icon: Icons.edit_note_rounded,
                              onPressed: () => context.push(AppRoutes.write),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: _onUnlink,
                              child: const Text(
                                'Disconnect partner',
                                style: TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Connection visual with glowing heart & dotted circle
// ─────────────────────────────────────────────

class _PartnerConnectionVisual extends StatelessWidget {
  const _PartnerConnectionVisual({
    required this.myName,
    required this.myInitials,
    required this.myAvatarUrl,
    required this.partner,
    required this.loading,
  });

  final String myName;
  final String myInitials;
  final String? myAvatarUrl;
  final UserProfile? partner;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // My Avatar
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFFDE7E9),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF801D36).withValues(alpha: 0.2),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF801D36).withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: myAvatarUrl != null
                  ? ClipOval(
                      child: Image.network(
                        myAvatarUrl!,
                        fit: BoxFit.cover,
                        width: 58,
                        height: 58,
                      ),
                    )
                  : Text(
                      myInitials,
                      style: const TextStyle(
                        fontFamily: 'Playfair Display',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF801D36),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              myName,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2A1216),
              ),
            ),
          ],
        ),

        // Glowing Heart Connector
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: Container(height: 1.5, color: const Color(0xFFEDD5D9)),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE7E9).withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF801D36).withValues(alpha: 0.12),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.favorite_border_rounded,
                    size: 20,
                    color: Color(0xFF801D36),
                  ),
                ),
                Expanded(
                  child: Container(height: 1.5, color: const Color(0xFFEDD5D9)),
                ),
              ],
            ),
          ),
        ),

        // Partner Avatar or Dotted Placeholder
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            loading
                ? const SizedBox(
                    width: 58,
                    height: 58,
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : partner != null
                ? Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE7E9),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF801D36).withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      partner!.initials,
                      style: const TextStyle(
                        fontFamily: 'Playfair Display',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF801D36),
                      ),
                    ),
                  )
                : CustomPaint(
                    size: const Size(58, 58),
                    painter: _DottedCirclePainter(),
                    child: const SizedBox(
                      width: 58,
                      height: 58,
                      child: Icon(
                        Icons.person_add_outlined,
                        size: 22,
                        color: Color(0xFF801D36),
                      ),
                    ),
                  ),
            const SizedBox(height: 8),
            Text(
              partner?.displayName ?? 'Your partner',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: partner != null
                    ? const Color(0xFF2A1216)
                    : AppColors.muted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Two Envelopes Illustration (Top of connect partner)
// ─────────────────────────────────────────────

class _TwoEnvelopesIllustration extends StatelessWidget {
  const _TwoEnvelopesIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      width: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Botanical leaves background
          CustomPaint(
            size: const Size(220, 110),
            painter: _EnvelopeLeavesPainter(),
          ),

          // Left Envelope (Cream / Ivory tilted)
          Positioned(
            left: 30,
            top: 24,
            child: Transform.rotate(
              angle: -0.16,
              child: _EnvelopeWidget(
                color: const Color(0xFFFFF7ED),
                borderColor: const Color(0xFFE8D5C8),
                heartColor: const Color(0xFF801D36),
                width: 78,
                height: 52,
              ),
            ),
          ),

          // Right Envelope (Blush Pink tilted)
          Positioned(
            right: 32,
            top: 32,
            child: Transform.rotate(
              angle: 0.14,
              child: _EnvelopeWidget(
                color: const Color(0xFFFDE2E4),
                borderColor: const Color(0xFFE8BFC4),
                heartColor: const Color(0xFFC73652),
                width: 78,
                height: 52,
              ),
            ),
          ),

          // Dashed floating heart on top
          Positioned(
            top: 6,
            child: CustomPaint(
              size: const Size(28, 26),
              painter: _DashedHeartPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnvelopeWidget extends StatelessWidget {
  const _EnvelopeWidget({
    required this.color,
    required this.borderColor,
    required this.heartColor,
    required this.width,
    required this.height,
  });

  final Color color;
  final Color borderColor;
  final Color heartColor;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF801D36).withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Envelope flap lines
          CustomPaint(
            size: Size(width, height),
            painter: _EnvelopeLinesPainter(color: borderColor),
          ),
          // Heart seal
          Icon(Icons.favorite_rounded, size: 14, color: heartColor),
        ],
      ),
    );
  }
}

class _EnvelopeLinesPainter extends CustomPainter {
  const _EnvelopeLinesPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Top flap triangle
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height * 0.55)
      ..lineTo(size.width, 0);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_EnvelopeLinesPainter old) => false;
}

class _EnvelopeLeavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final leafFill = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;

    // Left leaves
    _drawLeafBranch(canvas, paint, leafFill, 30, 70, -0.6);
    // Right leaves
    _drawLeafBranch(canvas, paint, leafFill, 190, 70, 0.6);
  }

  void _drawLeafBranch(
    Canvas canvas,
    Paint stem,
    Paint fill,
    double x,
    double y,
    double angle,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    canvas.drawLine(const Offset(0, 0), const Offset(0, -32), stem);

    for (int i = 0; i < 3; i++) {
      final ly = -8.0 - i * 8.0;
      final path = Path()
        ..moveTo(0, ly)
        ..quadraticBezierTo(8, ly - 4, 12, ly - 2)
        ..quadraticBezierTo(6, ly + 4, 0, ly);
      canvas.drawPath(path, fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EnvelopeLeavesPainter old) => false;
}

class _DashedHeartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.45)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final w = size.width;
    final h = size.height;

    path.moveTo(w / 2, h * 0.85);
    path.cubicTo(w * 0.1, h * 0.55, 0, h * 0.25, w * 0.25, h * 0.1);
    path.cubicTo(w * 0.45, 0, w / 2, h * 0.2, w / 2, h * 0.3);
    path.cubicTo(w / 2, h * 0.2, w * 0.55, 0, w * 0.75, h * 0.1);
    path.cubicTo(w, h * 0.25, w * 0.9, h * 0.55, w / 2, h * 0.85);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_DashedHeartPainter old) => false;
}

class _DottedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.4)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    const dashCount = 20;
    const dashLength = (2 * math.pi) / (dashCount * 2);

    for (var i = 0; i < dashCount; i++) {
      final startAngle = i * 2 * dashLength;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        dashLength,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DottedCirclePainter old) => false;
}

class _CornerBotanicalPainter extends CustomPainter {
  const _CornerBotanicalPainter({required this.isLeft});
  final bool isLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final stem = Paint()
      ..color = const Color(0xFF801D36).withValues(alpha: 0.18)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.save();
    if (!isLeft) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    // Gentle cloud wash at base
    final cloudPaint = Paint()
      ..color = const Color(0xFFFDE7E9).withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(30, 90), 40, cloudPaint);
    canvas.drawCircle(const Offset(70, 90), 30, cloudPaint);

    // Leaves
    for (int i = 0; i < 4; i++) {
      final angle = -0.3 - i * 0.25;
      canvas.save();
      canvas.translate(20, 80);
      canvas.rotate(angle);
      canvas.drawLine(Offset.zero, const Offset(0, -38), stem);
      final leaf = Path()
        ..moveTo(0, -20)
        ..quadraticBezierTo(10, -28, 14, -24)
        ..quadraticBezierTo(8, -14, 0, -20);
      canvas.drawPath(leaf, fill);
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CornerBotanicalPainter old) => false;
}
