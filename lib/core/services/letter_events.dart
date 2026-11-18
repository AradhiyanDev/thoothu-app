import 'dart:async';

import 'package:injectable/injectable.dart';

/// Lightweight application event bus for letter mutations.
///
/// Inbox, sent, home and profile cubits listen to this instead of polling, so
/// the UI stays consistent after sending or reading a letter.
@lazySingleton
class LetterEvents {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get changes => _controller.stream;

  void notifyChanged() {
    if (!_controller.isClosed) _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
