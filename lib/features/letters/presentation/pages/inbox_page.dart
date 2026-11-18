import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/presentation/cubit/inbox_cubit.dart';
import 'package:thoothu/features/letters/presentation/cubit/letters_list_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letters_list_view.dart';

class InboxPage extends StatelessWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<InboxCubit>()..load(),
      child: const _InboxView(),
    );
  }
}

class _InboxView extends StatelessWidget {
  const _InboxView();

  @override
  Widget build(BuildContext context) {
    final userId = context.read<SessionCubit>().state.user?.id ?? '';

    Future<void> writeLetter() async {
      final session = context.read<SessionCubit>().state;
      if (session.profile?.partnerId == null) {
        context.showErrorSnack(
          'Connect with your partner before writing a letter.',
        );
        return;
      }
      context.push(AppRoutes.write);
    }

    return Scaffold(
      backgroundColor: AppColors.parchment,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        title: const Text(
          'Our Letters',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded, color: AppColors.ink),
            onPressed: writeLetter,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<InboxCubit, LettersListState>(
          listenWhen: (previous, current) =>
              current.errorMessage != null &&
              previous.errorMessage != current.errorMessage,
          listener: (context, state) {
            context.showErrorSnack(state.errorMessage!);
            context.read<InboxCubit>().clearError();
          },
          builder: (context, state) {
            return LettersListView(
              state: state,
              currentUserId: userId,
              isSent: false,
              onRefresh: () => context.read<InboxCubit>().refresh(),
              onLoadMore: () => context.read<InboxCubit>().loadMore(),
              onOpen: (letter) => context.push(AppRoutes.letter(letter.id)),
              onWrite: writeLetter,
              emptyTitle: 'No letters yet',
              emptyMessage:
                  'When your partner sends you a letter, it will appear here.',
            );
          },
        ),
      ),
    );
  }
}
