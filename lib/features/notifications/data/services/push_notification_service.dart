import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:thoothu/core/config/app_config.dart';
import 'package:thoothu/core/services/letter_events.dart';
import 'package:thoothu/features/notifications/domain/services/push_notification_gateway.dart';

@LazySingleton(as: PushNotificationGateway)
class PushNotificationService implements PushNotificationGateway {
  PushNotificationService(this._localNotifications, this._letterEvents);

  final FlutterLocalNotificationsPlugin _localNotifications;
  final LetterEvents _letterEvents;

  final _letterTaps = StreamController<PushLetterTap>.broadcast();
  final _partnerRequestTaps = StreamController<String>.broadcast();
  final _tokenRefreshes = StreamController<String>.broadcast();
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _tokenSubscription;
  bool _initialized = false;
  PushLetterTap? _pendingLetterTap;
  String? _pendingPartnerRequestId;

  static const _channelId = 'love_letters';
  static const _channelName = 'Love letters';

  @override
  bool get isAvailable => _initialized && Firebase.apps.isNotEmpty;

  @override
  Stream<PushLetterTap> get letterTapStream => _letterTaps.stream;

  @override
  Stream<String> get partnerRequestTapStream => _partnerRequestTaps.stream;

  @override
  Stream<String> get tokenRefreshStream => _tokenRefreshes.stream;

  @override
  PushLetterTap? get pendingLetterTap => _pendingLetterTap;

  @override
  String? get pendingLetterId => _pendingLetterTap?.letterId;

  @override
  String? get pendingPartnerRequestId => _pendingPartnerRequestId;

  @override
  void clearPendingLetter() => _pendingLetterTap = null;

  @override
  void clearPendingPartnerRequest() => _pendingPartnerRequestId = null;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    if (!AppConfig.isFirebaseConfigured || Firebase.apps.isEmpty) {
      return;
    }

    try {
      await _localNotifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            if (payload.startsWith('partner:')) {
              _emitPartnerRequestTap(payload.substring('partner:'.length));
            } else if (payload.startsWith('sent:')) {
              _emitLetterTap(payload.substring('sent:'.length), kind: 'opened');
            } else if (payload.startsWith('letter:')) {
              _emitLetterTap(payload.substring('letter:'.length));
            } else {
              _emitLetterTap(payload);
            }
          }
        },
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'Notifications about new letters and replies',
          importance: Importance.high,
          playSound: true,
        ),
      );

      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );

      _foregroundSubscription = FirebaseMessaging.onMessage.listen(
        _handleForegroundMessage,
      );
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
        _handleRemoteMessage,
      );
      _tokenSubscription = messaging.onTokenRefresh.listen(
        // ignore: deprecated_member_use
        _tokenRefreshes.add,
      );

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleInitialMessage(initialMessage);
      }

      _initialized = true;
    } catch (error, stackTrace) {
      debugPrint('Push notifications are unavailable: $error\n$stackTrace');
    }
  }

  @override
  Future<PushPermissionStatus> requestPermission() async {
    if (!isAvailable) return PushPermissionStatus.unavailable;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      return switch (settings.authorizationStatus) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PushPermissionStatus.granted,
        AuthorizationStatus.denied => PushPermissionStatus.denied,
        _ => PushPermissionStatus.denied,
      };
    } catch (_) {
      return PushPermissionStatus.unavailable;
    }
  }

  @override
  Future<String?> getToken() async {
    if (!isAvailable) return null;
    try {
      if (Platform.isIOS) {
        // Wait for APNs registration where possible; failures fall through to
        // the standard token request.
        await FirebaseMessaging.instance.getAPNSToken();
      }
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  void _handleInitialMessage(RemoteMessage message) {
    final kind = message.data['kind']?.toString();
    final letterId = message.data['letter_id'];
    if (letterId is String && letterId.isNotEmpty) {
      _pendingLetterTap = PushLetterTap(
        letterId: letterId,
        kind: kind ?? 'letter',
      );
    }
    final requestId = message.data['request_id'];
    if (requestId is String && requestId.isNotEmpty) {
      _pendingPartnerRequestId = requestId;
    }
  }

  void _handleRemoteMessage(RemoteMessage message) {
    final kind = message.data['kind']?.toString();
    final letterId = message.data['letter_id'];
    if (letterId is String && letterId.isNotEmpty) {
      _emitLetterTap(letterId, kind: kind ?? 'letter');
    }
    final requestId = message.data['request_id'];
    if (requestId is String && requestId.isNotEmpty) {
      _emitPartnerRequestTap(requestId);
    }
  }

  void _emitLetterTap(String letterId, {String kind = 'letter'}) {
    if (_letterTaps.isClosed) return;
    _letterTaps.add(PushLetterTap(letterId: letterId, kind: kind));
  }

  void _emitPartnerRequestTap(String requestId) {
    if (_partnerRequestTaps.isClosed) return;
    _partnerRequestTaps.add(requestId);
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final kind = message.data['kind']?.toString() ?? 'letter';
    if (kind == 'partner') {
      _letterEvents.notifyChanged();
      final requestId = message.data['request_id'];
      final notification = message.notification;
      final title = notification?.title ?? 'Partner request ❤️';
      final body = notification?.body ?? 'Someone wants to connect with you.';
      try {
        await _localNotifications.show(
          id: requestId is String
              ? requestId.hashCode & 0x7fffffff
              : DateTime.now().millisecondsSinceEpoch.remainder(100000),
          title: title,
          body: body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: 'Notifications about partner requests',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          payload: requestId is String ? 'partner:$requestId' : null,
        );
      } catch (error) {
        debugPrint('Foreground notification could not be shown: $error');
      }
      return;
    }

    final isReceipt = kind == 'delivered' || kind == 'opened';
    final isIncoming = kind == 'letter' || kind == 'reply';
    if (isIncoming || isReceipt) {
      _letterEvents.notifyChanged();
    }

    final letterId = message.data['letter_id'];
    final notification = message.notification;
    final title =
        notification?.title ??
        (isReceipt
            ? 'Your letter was opened 💌'
            : (kind == 'reply' ? 'New reply 💌' : 'New letter 💌'));
    final body =
        notification?.body ??
        (isReceipt
            ? 'Tap to follow its journey.'
            : (kind == 'reply'
                  ? 'Your letter received a reply. Tap to read it.'
                  : 'Someone special sent you a letter. Tap to open it.'));

    try {
      await _localNotifications.show(
        id: letterId is String
            ? letterId.hashCode & 0x7fffffff
            : DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Notifications about letters and replies',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            tag: letterId is String ? letterId : null,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: letterId is String
            ? '${isReceipt ? 'sent' : 'letter'}:$letterId'
            : null,
      );
    } catch (error) {
      debugPrint('Foreground notification could not be shown: $error');
    }
  }

  @visibleForTesting
  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _tokenSubscription?.cancel();
    await _letterTaps.close();
    await _partnerRequestTaps.close();
    await _tokenRefreshes.close();
  }
}
