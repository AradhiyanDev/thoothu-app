import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/avatar_picker.dart';
import 'package:thoothu/core/utils/debouncer.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/core/widgets/app_text_field.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:thoothu/features/profile/presentation/cubit/profile_setup_cubit.dart';
import 'package:thoothu/features/profile/presentation/widgets/profile_widgets.dart';

class ProfileSetupPage extends StatelessWidget {
  const ProfileSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ProfileSetupCubit>(),
      child: const _ProfileSetupForm(),
    );
  }
}

class _ProfileSetupForm extends StatefulWidget {
  const _ProfileSetupForm();

  @override
  State<_ProfileSetupForm> createState() => _ProfileSetupFormState();
}

class _ProfileSetupFormState extends State<_ProfileSetupForm> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  final _usernameDebouncer = Debouncer();
  AvatarSelection? _avatar;

  @override
  void initState() {
    super.initState();
    final user = context.read<SessionCubit>().state.user;
    if (user?.fullName != null && user!.fullName!.isNotEmpty) {
      _nameController.text = user.fullName!;
    }
  }

  @override
  void dispose() {
    _usernameDebouncer.cancel();
    _usernameController.dispose();
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final selection = await AvatarPicker.pick();
      if (selection != null && mounted) {
        setState(() => _avatar = selection);
      }
    } on AppFailure catch (failure) {
      if (mounted) context.showErrorSnack(failure.message);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final user = context.read<SessionCubit>().state.user;
    if (user == null) return;

    final created = await context.read<ProfileSetupCubit>().submit(
      userId: user.id,
      username: _usernameController.text,
      fullName: _nameController.text,
      bio: _bioController.text.trim(),
      avatarBytes: _avatar?.bytes,
      avatarExtension: _avatar?.extension,
    );
    if (created && mounted) {
      await context.read<SessionCubit>().refreshProfile();
      if (mounted) context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileSetupCubit, ProfileSetupState>(
      listener: (context, state) {
        if (state.status.isFailure && state.errorMessage != null) {
          context.showErrorSnack(state.errorMessage!);
        }
      },
      builder: (context, state) {
        return AuthScaffold(
          title: 'One last thing',
          subtitle:
              'Choose the name your letters will carry, and how friends will find you.',
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileAvatarEditor(
                    initials: _nameController.text.trim().isEmpty
                        ? '?'
                        : _nameController.text
                            .trim()
                            .substring(0, 1)
                            .toUpperCase(),
                    currentAvatarUrl: null,
                    selectedBytes: _avatar?.bytes,
                    onPick: _pickAvatar,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Add a photo',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 22),
                  AppTextField(
                    controller: _nameController,
                    label: 'Full name',
                    hint: 'How you sign your letters',
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: Validators.fullName,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: _usernameController,
                    label: 'Username',
                    hint: 'e.g. rose_writer',
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icons.alternate_email_rounded,
                    validator: Validators.username,
                    onChanged: (value) {
                      _usernameDebouncer.run(
                        () => context.read<ProfileSetupCubit>().checkUsername(
                          value,
                        ),
                      );
                    },
                  ),
                  UsernameStatus(
                    isChecking: state.isCheckingUsername,
                    available: state.usernameAvailable,
                    message: state.usernameMessage,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: _bioController,
                    label: 'Bio (optional)',
                    hint: 'A little thought about you',
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.favorite_border_rounded,
                    maxLines: 2,
                    maxLength: 200,
                  ),
                  const SizedBox(height: 18),
                  if (state.errorMessage != null) ...[
                    AppInlineError(message: state.errorMessage!),
                    const SizedBox(height: 14),
                  ],
                  AppButton(
                    label: 'Begin writing',
                    icon: Icons.edit_outlined,
                    onPressed: _submit,
                    isLoading: state.isSubmitting,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Your username is unique. Letters already sent to you will stay private.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        );
      },
    );
  }
}
