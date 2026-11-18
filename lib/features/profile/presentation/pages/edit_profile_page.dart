import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/error/failures.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/avatar_picker.dart';
import 'package:thoothu/core/utils/debouncer.dart';
import 'package:thoothu/core/utils/validators.dart';
import 'package:thoothu/core/widgets/app_button.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/core/widgets/app_text_field.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/profile/presentation/cubit/edit_profile_cubit.dart';
import 'package:thoothu/features/profile/presentation/widgets/profile_widgets.dart';

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.read<SessionCubit>().state.profile;
    if (profile == null) {
      return const Scaffold(body: Center(child: Text('Profile unavailable.')));
    }
    return BlocProvider(
      create: (_) => getIt<EditProfileCubit>()..setProfile(profile),
      child: const _EditProfileForm(),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm();

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  final _usernameDebouncer = Debouncer();
  late final TextEditingController _usernameController;
  late final TextEditingController _nameController;
  AvatarSelection? _avatar;
  bool _initialised = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    final profile = context.read<SessionCubit>().state.profile;
    _usernameController = TextEditingController(text: profile?.username ?? '');
    _nameController = TextEditingController(text: profile?.fullName ?? '');
    _initialised = true;
  }

  @override
  void dispose() {
    _usernameDebouncer.cancel();
    _usernameController.dispose();
    _nameController.dispose();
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

    final updated = await context.read<EditProfileCubit>().submit(
      userId: user.id,
      username: _usernameController.text,
      fullName: _nameController.text,
      avatarBytes: _avatar?.bytes,
      avatarExtension: _avatar?.extension,
    );
    if (!updated || !mounted) return;

    await context.read<SessionCubit>().refreshProfile();
    if (!mounted) return;
    context.showSuccessSnack('Your profile has been updated.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.read<SessionCubit>().state.profile!;
    return BlocBuilder<EditProfileCubit, EditProfileState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit profile'),
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProfileAvatarEditor(
                            initials: profile.initials,
                            currentAvatarUrl: profile.avatarUrl,
                            selectedBytes: _avatar?.bytes,
                            onPick: _pickAvatar,
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Change your photo',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 22),
                          AppTextField(
                            controller: _nameController,
                            label: 'Full name',
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            prefixIcon: Icons.person_outline_rounded,
                            validator: Validators.fullName,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _usernameController,
                            label: 'Username',
                            textInputAction: TextInputAction.done,
                            prefixIcon: Icons.alternate_email_rounded,
                            validator: Validators.username,
                            onChanged: (value) {
                              _usernameDebouncer.run(
                                () => context
                                    .read<EditProfileCubit>()
                                    .checkUsername(value),
                              );
                            },
                          ),
                          UsernameStatus(
                            isChecking: state.isCheckingUsername,
                            available: state.usernameAvailable,
                            message: state.usernameMessage,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (state.errorMessage != null) ...[
                      AppInlineError(message: state.errorMessage!),
                      const SizedBox(height: 14),
                    ],
                    AppButton(
                      label: 'Save changes',
                      icon: Icons.check_rounded,
                      onPressed: _submit,
                      isLoading: state.isSubmitting,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
