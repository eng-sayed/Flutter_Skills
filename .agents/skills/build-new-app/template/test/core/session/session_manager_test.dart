import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mason_flutter_base/core/config/constants.dart';
import 'package:mason_flutter_base/core/network/auth/token_storage.dart';
import 'package:mason_flutter_base/core/router/app_navigator.dart';
import 'package:mason_flutter_base/core/session/session_manager.dart';
import 'package:mason_flutter_base/injection.dart';
import 'package:mason_flutter_base/shared/cubits/user_cubit.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/localized_app.dart';

void main() {
  setUpLocalization();
  var cleaned = 0;

  setUp(() async {
    cleaned = 0;
    FlutterSecureStorage.setMockInitialValues({
      AppConstants.tokenAccessKey: 'token',
      AppConstants.userCacheKey: '{"id": 7, "name": "Test"}',
    });
    getIt.registerSingleton(
      UserCubit(
        cleanUp: () async {
          cleaned++;
          return true;
        },
      ),
    );
    await getIt<UserCubit>().init();
  });
  tearDown(() async {
    await getIt<UserCubit>().close();
    await getIt.reset();
    rootBundle.clear();
  });

  Future<List<String?>> pump(WidgetTester tester) async {
    final opened = <String?>[];
    await tester.pumpWidget(
      LocalizedApp(
        onGenerateRoute: (settings) {
          opened.add(settings.name);
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(body: Text('page ${settings.name}')),
          );
        },
        initialRoute: '/',
      ),
    );
    await tester.pumpAndSettle();
    opened.clear();
    return opened;
  }

  testWidgets('two refusals end the session once and say why', (tester) async {
    final opened = await pump(tester);
    await Future.wait([
      SessionManager.instance.endSession(SessionEndReason.blocked),
      SessionManager.instance.endSession(SessionEndReason.unauthenticated),
    ]);
    // The toast needs a few frames to slide in.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(getIt<UserCubit>().isLoggedIn, isFalse);
    expect(TokenStorage.instance.hasAccessToken, isFalse);
    expect(cleaned, 1);
    expect(opened, ['/']);
    expect(find.text('blocked'.tr()), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a later session can end too', (tester) async {
    final opened = await pump(tester);
    for (var i = 0; i < 2; i++) {
      await SessionManager.instance.endSession(SessionEndReason.logout);
      await tester.pumpAndSettle();
    }

    expect(opened, ['/', '/']);
    expect(AppNavigator.navigatorKey.currentState!.canPop(), isFalse);
  });
}
