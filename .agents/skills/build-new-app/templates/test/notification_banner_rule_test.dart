import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:<pkg>/src/core/notifications/notification_controller.dart';

/// One banner per message on Android and iOS, in every app state.
void main() {
  bool local(TargetPlatform p, {required bool fg, required bool notif}) =>
      NotificationController.shouldShowLocal(
        platform: p,
        appInForeground: fg,
        hasNotificationBlock: notif,
      );

  group('app open (foreground)', () {
    test('Android shows local for notification and data-only messages', () {
      expect(local(TargetPlatform.android, fg: true, notif: true), isTrue);
      expect(local(TargetPlatform.android, fg: true, notif: false), isTrue);
    });
    test('iOS defers notification messages to the system banner', () {
      expect(local(TargetPlatform.iOS, fg: true, notif: true), isFalse);
    });
    test('iOS shows local for data-only messages', () {
      expect(local(TargetPlatform.iOS, fg: true, notif: false), isTrue);
    });
  });

  group('background / terminated', () {
    for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
      test('$p: OS shows notification messages, local shows data-only', () {
        expect(local(p, fg: false, notif: true), isFalse);
        expect(local(p, fg: false, notif: false), isTrue);
      });
    }
  });
}
