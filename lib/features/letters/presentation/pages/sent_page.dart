import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/letters/presentation/cubit/inbox_cubit.dart';
import 'package:thoothu/features/letters/presentation/cubit/letters_list_cubit.dart';
import 'package:thoothu/features/letters/presentation/widgets/letters_list_view.dart';

class SentPage extends StatelessWidget {
  const SentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<SentLettersCubit>()..load(),
      child: const _SentView(),
    );
  }
}

class _SentView extends StatelessWidget {
  const _SentView();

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

    return BlocListener<SentLettersCubit, LettersListState>(
      listenWhen: (previous, current) =>
          current.errorMessage != null &&
          previous.errorMessage != current.errorMessage,
      listener: (context, state) {
        context.showErrorSnack(state.errorMessage!);
        context.read<SentLettersCubit>().clearError();
      },
      child: BlocBuilder<SentLettersCubit, LettersListState>(
        builder: (context, state) {
          return LettersTabScaffold(
            title: 'Sent',
            subtitle: state.items.isEmpty
                ? 'Every letter you have sent'
                : '${state.items.length} letters of your heart',
            state: state,
            currentUserId: userId,
            isSent: true,
            onRefresh: () => context.read<SentLettersCubit>().refresh(),
            onLoadMore: () => context.read<SentLettersCubit>().loadMore(),
            onOpen: (letter) => context.push('/letters/${letter.id}'),
            onWrite: writeLetter,
            onClearError: () => context.read<SentLettersCubit>().clearError(),
            emptyTitle: 'No letters sent yet',
            emptyMessage:
                'Put your heart on paper. Your first letter is only a few words away.',
          );
        },
      ),
    );
  }
}
