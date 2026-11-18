import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/di/injection.dart';
import 'package:thoothu/core/router/app_router.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_theme.dart';
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart';
import 'package:thoothu/features/notifications/domain/services/push_notification_gateway.dart';

import 'package:thoothu/features/notifications/presentation/cubit/notification_cubit.dart';

class ThoothuApp extends StatefulWidget {
  const ThoothuApp({super.key});

  @override
  State<ThoothuApp> createState() => _ThoothuAppState();
}

class _ThoothuAppState extends State<ThoothuApp> {
  late final SessionCubit _session;
  late final NotificationCubit _notifications;
  late final PushNotificationGateway _pushGateway;
  late final GoRouter _router;

  StreamSubscription<PushLetterTap>? _tapSubscription;
  StreamSubscription<String>? _partnerRequestTapSubscription;
  StreamSubscription<SessionState>? _sessionSubscription;
  PushLetterTap? _pendingLetterTap;
  String? _pendingPartnerRequestId;
  String? _notificationUserId;

  @override
  void initState() {
    super.initState();
    _session = getIt<SessionCubit>();
    _notifications = getIt<NotificationCubit>();
    _pushGateway = getIt<PushNotificationGateway>();
    _router = AppRouter.create(_session);

    _pendingLetterTap = _pushGateway.pendingLetterTap;
    _pendingPartnerRequestId = _pushGateway.pendingPartnerRequestId;
    _tapSubscription = _pushGateway.letterTapStream.listen(_handleLetterTap);
    _partnerRequestTapSubscription = _pushGateway.partnerRequestTapStream
        .listen(_handlePartnerRequestTap);
    _sessionSubscription = _session.stream.listen(_handleSessionChange);
    _handleSessionChange(_session.state);
  }

  void _handleSessionChange(SessionState state) {
    if (state.status == SessionStatus.unauthenticated) {
      if (_notificationUserId != null) {
        _notificationUserId = null;
        unawaited(_notifications.onSignedOut());
      }
      return;
    }

    if (state.status != SessionStatus.authenticated || state.user == null) {
      return;
    }

    if (_notificationUserId != state.user!.id) {
      _notificationUserId = state.user!.id;
      unawaited(_notifications.onAuthenticated(state.user!.id));
    }

    _flushPendingLetter();
    _flushPendingPartnerRequest();
  }

  void _handleLetterTap(PushLetterTap tap) {
    if (tap.letterId.isEmpty) return;
    if (_session.state.isAuthenticated) {
      _openLetter(tap);
    } else {
      _pendingLetterTap = tap;
    }
  }

  void _handlePartnerRequestTap(String requestId) {
    if (requestId.isEmpty) return;
    if (_session.state.isAuthenticated) {
      _openPartnerRequests(requestId);
    } else {
      _pendingPartnerRequestId = requestId;
    }
  }

  void _flushPendingLetter() {
    final tap = _pendingLetterTap ?? _pushGateway.pendingLetterTap;
    if (tap == null || tap.letterId.isEmpty) return;
    _pendingLetterTap = null;
    _pushGateway.clearPendingLetter();
    _openLetter(tap);
  }

  void _flushPendingPartnerRequest() {
    final requestId =
        _pendingPartnerRequestId ?? _pushGateway.pendingPartnerRequestId;
    if (requestId == null || requestId.isEmpty) return;
    _pendingPartnerRequestId = null;
    _pushGateway.clearPendingPartnerRequest();
    _openPartnerRequests(requestId);
  }

  void _openPartnerRequests(String requestId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _router.go('${AppRoutes.home}?requestId=$requestId');
    });
  }

  void _openLetter(PushLetterTap tap) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (tap.isReceipt) {
        _router.push(AppRoutes.sentLetter(tap.letterId));
      } else {
        _router.push(AppRoutes.letter(tap.letterId));
      }
    });
  }

  @override
  void dispose() {
    _tapSubscription?.cancel();
    _partnerRequestTapSubscription?.cancel();
    _sessionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SessionCubit>.value(value: _session),
        BlocProvider<NotificationCubit>.value(value: _notifications),
      ],
      child: MaterialApp.router(
        title: 'Thoothu',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
