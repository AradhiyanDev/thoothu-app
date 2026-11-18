import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_avatar.dart';
import 'package:thoothu/core/widgets/app_empty_state.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/core/widgets/app_text_field.dart';
import 'package:thoothu/features/profile/domain/entities/user_profile.dart';
import 'package:thoothu/features/profile/presentation/cubit/user_search_cubit.dart';

class UserSearchView extends StatefulWidget {
  const UserSearchView({
    super.key,
    required this.onSelected,
    this.autofocus = false,
    this.emptyTitle = 'Find a kindred soul',
    this.emptyMessage =
        'Search by username to discover the people you write to.',
  });

  final ValueChanged<UserProfile> onSelected;
  final bool autofocus;
  final String emptyTitle;
  final String emptyMessage;

  @override
  State<UserSearchView> createState() => _UserSearchViewState();
}

class _UserSearchViewState extends State<UserSearchView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserSearchCubit, UserSearchState>(
      builder: (context, state) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: AppSearchField(
                controller: _controller,
                hint: 'Search by username',
                autofocus: widget.autofocus,
                onChanged: (value) {
                  setState(() {});
                  context.read<UserSearchCubit>().search(value);
                },
                onClear: () {
                  _controller.clear();
                  setState(() {});
                  context.read<UserSearchCubit>().clear();
                },
              ),
            ),
            Expanded(child: _buildBody(context, state)),
          ],
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, UserSearchState state) {
    if (state.query.trim().length < 2) {
      return AppEmptyState(
        icon: Icons.person_search_outlined,
        title: widget.emptyTitle,
        message: widget.emptyMessage,
        compact: true,
      );
    }

    if (state.isLoading && state.results.isEmpty) {
      return const AppLoader(label: 'Searching…');
    }

    if (state.errorMessage != null) {
      return AppErrorView(
        message: state.errorMessage!,
        compact: true,
        onRetry: () => context.read<UserSearchCubit>().search(state.query),
      );
    }

    if (state.hasSearched && state.results.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No one by that name',
        message: 'Try another username, or invite them to join Thoothu.',
        compact: true,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: state.results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final profile = state.results[index];
        return _UserTile(
          profile: profile,
          onTap: () => widget.onSelected(profile),
        );
      },
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.profile, required this.onTap});

  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              AppAvatar(
                imageUrl: profile.avatarUrl,
                initials: profile.initials,
                size: 46,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${profile.username}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
