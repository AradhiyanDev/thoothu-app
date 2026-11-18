import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/domain/entities/letter.dart';
import 'package:thoothu/features/letters/presentation/cubit/letter_list_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letter_list_view.dart';
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart';

class LettersScreen extends StatelessWidget {
  const LettersScreen({super.key, this.initialMode = LetterListMode.received});

  final LetterListMode initialMode;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LetterListCubit>()..load(mode: initialMode),
      child: _LettersView(initialMode: initialMode),
    );
  }
}

class _LettersView extends StatefulWidget {
  const _LettersView({required this.initialMode});

  final LetterListMode initialMode;

  @override
  State<_LettersView> createState() => _LettersViewState();
}

class _LettersViewState extends State<_LettersView> {
  final _searchController = TextEditingController();
  bool _searching = false;

  @override
  void didUpdateWidget(covariant _LettersView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode) {
      context.read<LetterListCubit>().setMode(widget.initialMode);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _userId => context.read<SessionCubit>().state.user?.id ?? '';

  Future<void> _writeLetter() async {
    // Determine partner state without mutating the session (which would
    // trigger a loading redirect to splash). Fetch the partner directly so a
    // just-connected partner is detected even if the cached session is stale.
    final session = context.read<SessionCubit>().state;
    bool hasPartner = session.profile?.partnerId != null;
    if (!hasPartner) {
      final result = await getIt<GetMyPartner>()();
      final partner = result.dataOrNull;
      if (partner != null) hasPartner = true;
    }
    if (!mounted) return;
    if (!hasPartner) {
      context.showErrorSnack(
        'Connect with your partner before writing a letter.',
      );
      return;
    }
    await context.push(AppRoutes.write);
  }

  void _openLetter(Letter letter, LetterListMode mode) {
    if (mode == LetterListMode.drafts || letter.isDraft) {
      context.push('${AppRoutes.write}?draftId=${letter.id}');
      return;
    }
    if (letter.senderId == _userId) {
      context.push(AppRoutes.sentLetter(letter.id));
    } else {
      context.push(AppRoutes.letter(letter.id));
    }
  }

  Future<void> _archive(Letter letter) async {
    final cubit = context.read<LetterListCubit>();
    final mode = cubit.state.mode;
    final success = await cubit.archive(
      letter,
      archived: mode != LetterListMode.archived,
    );
    if (!mounted) return;
    if (success) {
      context.showInfoSnack(
        mode == LetterListMode.archived
            ? 'Letter restored to your lists.'
            : 'Letter moved to your archive.',
      );
    }
  }

  Future<void> _deleteDraft(Letter letter) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this draft?',
      message:
          'This cannot be undone. Any unsaved words in this draft will be lost.',
      confirmLabel: 'Delete draft',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;

    final success = await context.read<LetterListCubit>().deleteDraft(
      letter.id,
    );
    if (!mounted) return;
    if (success) context.showSuccessSnack('Draft deleted.');
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<LetterListCubit>().search('');
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LetterListCubit, LetterListState>(
      listenWhen: (previous, current) =>
          current.errorMessage != null &&
          previous.errorMessage != current.errorMessage,
      listener: (context, state) {
        context.showErrorSnack(state.errorMessage!);
        context.read<LetterListCubit>().clearError();
      },
      builder: (context, state) {
        final isArchive = state.mode == LetterListMode.archived;
        return Scaffold(
          backgroundColor: AppColors.parchment,
          appBar: AppBar(
            titleSpacing: 20,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isArchive ? 'Archive' : 'Our Letters',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  _subtitle(state),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _searching ? 'Close search' : 'Search letters',
                onPressed: () {
                  if (_searching) {
                    _clearSearch();
                  } else {
                    setState(() => _searching = true);
                  }
                },
                icon: Icon(
                  _searching ? Icons.close_rounded : Icons.search_rounded,
                  color: AppColors.ink,
                ),
              ),
              IconButton(
                tooltip: isArchive ? 'Back to letters' : 'Archived letters',
                onPressed: () {
                  context.read<LetterListCubit>().setMode(
                    isArchive
                        ? LetterListMode.received
                        : LetterListMode.archived,
                  );
                },
                icon: Icon(
                  isArchive ? Icons.inbox_outlined : Icons.inventory_2_outlined,
                  color: AppColors.ink,
                ),
              ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => context.push(AppRoutes.notifications),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.ink,
                    ),
                    if (state.unreadCount > 0)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.heartRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _writeLetter,
            backgroundColor: AppColors.burgundy,
            foregroundColor: AppColors.white,
            child: const Icon(Icons.edit_outlined, size: 19),
            
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (!isArchive) _buildSegments(state),
                if (_searching) _buildSearch(state),
                if (isArchive) _buildArchiveBanner(),
                Expanded(
                  child: LetterListView(
                    state: state,
                    currentUserId: _userId,
                    onRefresh: () => context.read<LetterListCubit>().refresh(),
                    onLoadMore: () =>
                        context.read<LetterListCubit>().loadMore(),
                    onOpen: (letter) => _openLetter(letter, state.mode),
                    onWrite: _writeLetter,
                    onArchive: _archive,
                    onRestore: _archive,
                    onDelete: _deleteDraft,
                    onClearSearch: _clearSearch,
                    emptyTitle: _emptyTitle(state.mode),
                    emptyMessage: _emptyMessage(state.mode),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _subtitle(LetterListState state) {
    if (state.mode == LetterListMode.archived) {
      return 'Letters you have tucked away';
    }
    if (state.unreadCount > 0) {
      return '${state.unreadCount} unread ${state.unreadCount == 1 ? 'letter' : 'letters'} waiting';
    }
    return 'Words kept between the two of you';
  }

  Widget _buildSegments(LetterListState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            _SegmentButton(
              label: 'Received',
              count: state.unreadCount,
              selected: state.mode == LetterListMode.received,
              onTap: () => context.read<LetterListCubit>().setMode(
                LetterListMode.received,
              ),
            ),
            _SegmentButton(
              label: 'Sent',
              selected: state.mode == LetterListMode.sent,
              onTap: () =>
                  context.read<LetterListCubit>().setMode(LetterListMode.sent),
            ),
            _SegmentButton(
              label: 'Drafts',
              selected: state.mode == LetterListMode.drafts,
              onTap: () => context.read<LetterListCubit>().setMode(
                LetterListMode.drafts,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch(LetterListState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        textInputAction: TextInputAction.search,
        onChanged: context.read<LetterListCubit>().search,
        decoration: InputDecoration(
          hintText: 'Search by name or words…',
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: state.query.isEmpty
              ? null
              : IconButton(
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
          filled: true,
          fillColor: AppColors.white,
        ),
      ),
    );
  }

  Widget _buildArchiveBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
      child: Row(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            size: 15,
            color: AppColors.rose,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Archived letters stay private. Restore one anytime.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _emptyTitle(LetterListMode mode) => switch (mode) {
    LetterListMode.received => 'No letters yet',
    LetterListMode.sent => 'Nothing sent yet',
    LetterListMode.drafts => 'No drafts',
    LetterListMode.archived => 'Your archive is empty',
  };

  String _emptyMessage(LetterListMode mode) => switch (mode) {
    LetterListMode.received =>
      'When your partner sends you a letter, it will appear here.',
    LetterListMode.sent =>
      'The first letter you send will be kept here, with its journey.',
    LetterListMode.drafts =>
      'Start a letter and save it here to finish it later.',
    LetterListMode.archived =>
      'Archive a letter when you want to keep it close but out of the way.',
  };
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? AppColors.blush : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.deepRose : AppColors.muted,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.heartRed,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
