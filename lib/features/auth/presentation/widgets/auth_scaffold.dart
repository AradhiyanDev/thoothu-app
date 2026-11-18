import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_logo.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = false,
    this.footer,
    this.header,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;
  final Widget? footer;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Stack(
        children: [
          const Positioned.fill(child: _RomanticBackdrop()),
          SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.translucent,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 48,
                          child: showBack
                              ? Align(
                                  alignment: Alignment.centerLeft,
                                  child: IconButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 21,
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppColors.white,
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: 8),
                        if (header != null)
                          header!
                        else
                          const Center(child: AppLogo(size: 68)),
                        const SizedBox(height: 22),
                        Center(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: Theme.of(
                              context,
                            ).textTheme.displaySmall?.copyWith(fontSize: 30),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.muted),
                          ),
                        ),
                        const SizedBox(height: 26),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: AppColors.border),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.shadow,
                                blurRadius: 30,
                                offset: Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children,
                          ),
                        ),
                        if (footer != null) ...[
                          const SizedBox(height: 20),
                          Center(child: footer!),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RomanticBackdrop extends StatelessWidget {
  const _RomanticBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.roseGradient),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -60,
            child: _Glow(
              size: 240,
              color: AppColors.petal.withValues(alpha: 0.55),
            ),
          ),
          Positioned(
            bottom: 80,
            left: -100,
            child: _Glow(
              size: 260,
              color: AppColors.blush.withValues(alpha: 0.75),
            ),
          ),
          Positioned(
            top: 130,
            left: 28,
            child: Icon(
              Icons.favorite_rounded,
              size: 16,
              color: AppColors.rose.withValues(alpha: 0.18),
            ),
          ),
          Positioned(
            top: 240,
            right: 36,
            child: Icon(
              Icons.favorite_rounded,
              size: 22,
              color: AppColors.rose.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key, this.label = 'or'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
