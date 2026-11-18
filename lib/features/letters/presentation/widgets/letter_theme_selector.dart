import 'package:flutter/material.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/theme/letter_themes.dart';

class LetterThemeSelector extends StatelessWidget {
  const LetterThemeSelector({
    super.key,
    required this.selectedId,
    required this.onSelected,
  });

  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        itemCount: LetterThemes.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final theme = LetterThemes.all[index];
          final selected = theme.id == selectedId;
          return GestureDetector(
            onTap: () => onSelected(theme.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 110,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? AppColors.rose : AppColors.border,
                  width: selected ? 1.6 : 1,
                ),
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 12,
                          offset: Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: theme.previewGradient,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: theme.borderColor ?? AppColors.border,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.favorite_border_rounded,
                          size: 17,
                          color: selected
                              ? theme.accentColor
                              : theme.accentColor.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    theme.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: selected ? AppColors.deepRose : AppColors.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
