import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/features/profile/presentation/cubit/user_search_cubit.dart';
import 'package:thoothu/features/profile/presentation/widgets/user_search_view.dart';

class UserSearchPage extends StatelessWidget {
  const UserSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<UserSearchCubit>(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Find people')),
        body: SafeArea(
          child: UserSearchView(
            autofocus: true,
            onSelected: (profile) => context.push('/users/${profile.id}'),
          ),
        ),
      ),
    );
  }
}
