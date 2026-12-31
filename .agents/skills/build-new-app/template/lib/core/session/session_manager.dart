import 'dart:async';

import 'package:easy_localization/easy_localization.dart';

import '../../injection.dart';
import '../../shared/cubits/user_cubit.dart';
import '../router/app_navigator.dart';
import '../router/app_routes.dart';
import '../widgets/notifier/app_notifier.dart';

enum SessionEndReason { logout, deleteAccount, unauthenticated, blocked }

/// The only way out of a session. `UserCubit.logout` clears the data; this also
/// leaves the guarded screens and says why.
final class SessionManager {
  SessionManager._();
  static final SessionManager instance = SessionManager._();

  Future<void>? _ending;

  /// Several requests can be refused at once: they share one ending. Call the
  /// backend's logout or delete-account before this, while there is a token.
  Future<void> endSession(SessionEndReason reason) =>
      _ending ??= _end(reason).whenComplete(() => _ending = null);

  Future<void> _end(SessionEndReason reason) async {
    try {
      await getIt<UserCubit>().logout();
    } finally {
      // Not awaited: a pushed route's future completes when it is popped, and
      // the next session could then never end.
      unawaited(AppNavigator.offAllNamed(AppRoutes.splash));
      switch (reason) {
        case SessionEndReason.logout:
          break;
        case SessionEndReason.deleteAccount:
          AppNotifier.success('account_deleted'.tr());
        case SessionEndReason.unauthenticated:
          AppNotifier.error('failure_unauthorized'.tr());
        case SessionEndReason.blocked:
          AppNotifier.error('blocked'.tr());
      }
    }
  }
}
