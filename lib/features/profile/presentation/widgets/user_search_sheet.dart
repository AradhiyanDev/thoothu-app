import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/presentation/cubit/user_search_cubit.dart';
import 'package:thoothu/features/profile/presentation/widgets/user_search_view.dart';

abstract final class UserSearchSheet {
  static Future<UserProfile?> show(BuildContext context) {
    return showModalBottomSheet<UserProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider(
        create: (_) => getIt<UserSearchCubit>(),
        child: const _SheetBody(),
      ),
    );
  }
}

Future<UserProfile?> showUserSearchSheet(BuildContext context) {
  return UserSearchSheet.show(context);
}

class _SheetBody extends StatelessWidget {
  const _SheetBody();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Who is this letter for?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 3),
                Text(
                  'Search for them by username.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Expanded(
            child: UserSearchView(
              autofocus: true,
              emptyTitle: 'Choose your recipient',
              emptyMessage:
                  'Type at least two characters of their username to begin.',
              onSelected: (profile) => Navigator.of(context).pop(profile),
            ),
          ),
        ],
      ),
    );
  }
}
