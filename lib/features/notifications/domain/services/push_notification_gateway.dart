enum PushPermissionStatus { granted, denied, unavailable }

/// A notification tap that targets a letter. The [kind] mirrors the backend
/// notification kind so the app can route receipts to Sent details and incoming
/// letters to the reading screen.
class PushLetterTap {
  const PushLetterTap({required this.letterId, this.kind = 'letter'});

  final String letterId;
  final String kind;

  bool get isReceipt =>
      kind == 'delivered' || kind == 'opened' || kind == 'sent';
}

/// Boundary between the presentation layer and Firebase/FCM infrastructure.
abstract interface class PushNotificationGateway {
  bool get isAvailable;

  /// Emits a letter tap, carrying the kind so receipts can be routed correctly.
  Stream<PushLetterTap> get letterTapStream;

  /// Emits the partner request id when the user taps a partner notification.
  Stream<String> get partnerRequestTapStream;

  /// Emits a refreshed FCM token.
  Stream<String> get tokenRefreshStream;

  /// A notification tap that arrived while the app was launching.
  PushLetterTap? get pendingLetterTap;

  /// Backwards-compatible accessor for the pending letter id.
  String? get pendingLetterId;

  /// A partner request tap that arrived while the app was launching.
  String? get pendingPartnerRequestId;

  void clearPendingLetter();

  void clearPendingPartnerRequest();

  Future<PushPermissionStatus> requestPermission();

  Future<String?> getToken();

  Future<void> initialize();
}
