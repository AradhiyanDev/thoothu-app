import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/presentation/form_status.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';
import 'package:thoothu/core/utils/date_formatter.dart';
import 'package:thoothu/core/widgets/app_empty_state.dart';
import 'package:thoothu/core/widgets/app_error_view.dart';
import 'package:thoothu/core/widgets/app_loader.dart';
import 'package:thoothu/core/widgets/app_snackbar.dart';
import 'package:thoothu/features/notifications/domain/entities/letter_notification.dart';
import 'package:thoothu/features/notifications/presentation/cubit/letter_notification_cubit.dart';

class LetterNotificationsScreen extends StatelessWidget {
  const LetterNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LetterNotificationCubit>()..load(),
      child: const _LetterNotificationsView(),
    );
  }
}

class _LetterNotificationsView extends StatelessWidget {
  const _LetterNotificationsView();

  Future<void> _openNotification(
    BuildContext context,
    LetterNotification notification,
  ) async {
    final cubit = context.read<LetterNotificationCubit>();
    await cubit.markRead(notification);
    if (!context.mounted) return;

    final letterId = notification.letterId;
    if (letterId == null || letterId.isEmpty) {
      if (notification.type.isPartner) {
        context.go(AppRoutes.partnerRequests);
      }
      return;
    }

    if (notification.type.isReceipt) {
      await context.push(AppRoutes.sentLetter(letterId));
    } else {
      await context.push(AppRoutes.letter(letterId));
    }
    if (context.mounted) await cubit.refresh(silent: true);
  }

  Future<void> _markAllRead(BuildContext context) async {
    final cubit = context.read<LetterNotificationCubit>();
    await cubit.markAllRead();
    if (!context.mounted) return;
    if (cubit.state.errorMessage != null) {
      context.showErrorSnack(cubit.state.errorMessage!);
      cubit.clearError();
    } else {
      context.showSuccessSnack('Everything is marked as read.');
    }
  }

  void _showPreferences(BuildContext context) {
    final cubit = context.read<LetterNotificationCubit>();
    if (cubit.state.preferencesStatus == FormStatus.idle) {
      cubit.loadPreferences();
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.parchment,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) =>
          BlocProvider.value(value: cubit, child: const _PreferencesSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LetterNotificationCubit, LetterNotificationState>(
      listenWhen: (previous, current) =>
          current.errorMessage != null &&
          previous.errorMessage != current.errorMessage,
      listener: (context, state) {
        context.showErrorSnack(state.errorMessage!);
        context.read<LetterNotificationCubit>().clearError();
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.parchment,
          appBar: AppBar(
            title: const Text(
              'Notifications',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Notification settings',
                onPressed: () => _showPreferences(context),
                icon: const Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: AppColors.ink,
                ),
              ),
              if (state.hasUnread)
                TextButton(
                  onPressed: () => _markAllRead(context),
                  child: const Text(
                    'Mark all read',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            child: Builder(
              builder: (context) {
                if (state.isInitialLoading) {
                  return const Center(child: AppLoader());
                }

                if (state.hasError) {
                  return Center(
                    child: AppErrorView(
                      title: 'Notifications are hiding',
                      message:
                          state.errorMessage ?? 'Please try again in a moment.',
                      onRetry: () =>
                          context.read<LetterNotificationCubit>().refresh(),
                    ),
                  );
                }

                if (state.items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () =>
                        context.read<LetterNotificationCubit>().refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 40, 20, 40),
                      children: [
                        AppEmptyState(
                          icon: Icons.notifications_none_rounded,
                          title: 'All quiet for now',
                          message:
                              'New letters, delivery updates and moments with your partner will be kept here.',
                          actionLabel: 'Back to letters',
                          onAction: () =>
                              context.go(AppRoutes.lettersTab('received')),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      context.read<LetterNotificationCubit>().refresh(),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.pixels >=
                          notification.metrics.maxScrollExtent - 200) {
                        context.read<LetterNotificationCubit>().loadMore();
                      }
                      return false;
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 34),
                      itemCount: state.items.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        if (index == state.items.length) {
                          return _NotificationFooter(
                            isLoading: state.isLoadingMore,
                            hasMore: state.hasMore,
                          );
                        }
                        final notification = state.items[index];
                        return _NotificationTile(
                          notification: notification,
                          onTap: () => _openNotification(context, notification),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final LetterNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spec = _NotificationSpec.of(notification.type);
    return Material(
      color: notification.isRead
          ? AppColors.white.withValues(alpha: 0.72)
          : AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: notification.isRead ? AppColors.border : AppColors.petal,
            ),
            boxShadow: notification.isRead
                ? null
                : const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: spec.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(spec.icon, size: 19, color: spec.foreground),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  fontSize: 13,
                                  fontWeight: notification.isRead
                                      ? FontWeight.w600
                                      : FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateFormatter.relative(notification.createdAt),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(fontSize: 10.5),
                        ),
                        if (!notification.isRead) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.heartRed,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationSpec {
  const _NotificationSpec({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final IconData icon;
  final Color foreground;
  final Color background;

  static _NotificationSpec of(LetterNotificationType type) {
    return switch (type) {
      LetterNotificationType.letter => const _NotificationSpec(
        icon: Icons.mark_email_unread_outlined,
        foreground: AppColors.deepRose,
        background: AppColors.blush,
      ),
      LetterNotificationType.reply => const _NotificationSpec(
        icon: Icons.reply_rounded,
        foreground: AppColors.burgundy,
        background: Color(0xFFF8ECE9),
      ),
      LetterNotificationType.delivered => const _NotificationSpec(
        icon: Icons.mark_email_read_outlined,
        foreground: AppColors.deepRose,
        background: AppColors.blush,
      ),
      LetterNotificationType.opened => const _NotificationSpec(
        icon: Icons.favorite_rounded,
        foreground: AppColors.success,
        background: Color(0xFFEEF5EF),
      ),
      LetterNotificationType.partnerRequest => const _NotificationSpec(
        icon: Icons.person_add_alt_1_outlined,
        foreground: AppColors.burgundy,
        background: AppColors.blush,
      ),
      LetterNotificationType.partnerConnected => const _NotificationSpec(
        icon: Icons.link_rounded,
        foreground: AppColors.success,
        background: Color(0xFFEEF5EF),
      ),
      LetterNotificationType.partnerUnlinked => const _NotificationSpec(
        icon: Icons.heart_broken_outlined,
        foreground: AppColors.muted,
        background: Color(0xFFF4F0EC),
      ),
    };
  }
}

class _NotificationFooter extends StatelessWidget {
  const _NotificationFooter({required this.isLoading, required this.hasMore});

  final bool isLoading;
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: AppLoader(size: 18),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Text(
          'You are all caught up.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    return const SizedBox(height: 20);
  }
}

class _PreferencesSheet extends StatelessWidget {
  const _PreferencesSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<LetterNotificationCubit, LetterNotificationState>(
        builder: (context, state) {
          final loading =
              state.preferencesStatus == FormStatus.idle ||
              state.preferencesStatus == FormStatus.submitting;
          final busy = state.isUpdatingPreferences;

          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Notification settings',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose which little moments reach your phone.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(child: AppLoader()),
                  )
                else ...[
                  _PreferenceSwitch(
                    title: 'New letters',
                    subtitle: 'When your partner writes to you.',
                    value: state.preferences.newLetter,
                    enabled: !busy,
                    onChanged: (value) => context
                        .read<LetterNotificationCubit>()
                        .setPreference(newLetter: value),
                  ),
                  _PreferenceSwitch(
                    title: 'Delivery updates',
                    subtitle: 'When your letter arrives in their inbox.',
                    value: state.preferences.delivery,
                    enabled: !busy,
                    onChanged: (value) => context
                        .read<LetterNotificationCubit>()
                        .setPreference(delivery: value),
                  ),
                  _PreferenceSwitch(
                    title: 'Opened & read',
                    subtitle: 'When they open and read your words.',
                    value: state.preferences.letterRead,
                    enabled: !busy,
                    onChanged: (value) => context
                        .read<LetterNotificationCubit>()
                        .setPreference(letterRead: value),
                  ),
                  _PreferenceSwitch(
                    title: 'Partner activity',
                    subtitle: 'Connection requests and account notices.',
                    value: state.preferences.partnerActivity,
                    enabled: !busy,
                    onChanged: (value) => context
                        .read<LetterNotificationCubit>()
                        .setPreference(partnerActivity: value),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'You can change these at any time. Letters stay private either way.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PreferenceSwitch extends StatelessWidget {
  const _PreferenceSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
      ),
      value: value,
      activeTrackColor: AppColors.burgundy,
      onChanged: enabled ? onChanged : null,
    );
  }
}
