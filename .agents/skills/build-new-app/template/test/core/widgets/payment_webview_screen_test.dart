import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mason_flutter_base/core/router/app_navigator.dart';
import 'package:mason_flutter_base/core/widgets/error/app_error_view.dart';
import 'package:mason_flutter_base/core/widgets/webview/payment_webview_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../support/localized_app.dart';

void main() {
  setUpLocalization();
  late _FakeWeb web;
  setUp(() => WebViewPlatform.instance = web = _FakeWeb());

  PaymentStatus? statusOf(Uri url) => switch (url.path) {
    '/paid' => PaymentStatus.success,
    '/refused' => PaymentStatus.failure,
    _ => null,
  };

  Future<List<PaymentStatus?>> open(WidgetTester tester) async {
    final results = <PaymentStatus?>[];
    await tester.pumpWidget(
      const LocalizedApp(home: Scaffold(body: Text('order'))),
    );
    await tester.pumpAndSettle();
    unawaited(
      AppNavigator.to<PaymentStatus>(
        PaymentWebViewScreen(
          title: 'Pay',
          url: Uri.parse('https://pay.example.com/start'),
          statusOf: statusOf,
        ),
      ).then(results.add),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return results;
  }

  testWidgets('the return address closes the page once', (tester) async {
    final results = await open(tester);
    expect(web.controller.loaded, ['https://pay.example.com/start']);

    expect(
      await web.delegate.request!(_request('https://bank.example.com/3ds')),
      NavigationDecision.navigate,
    );
    expect(results, isEmpty);

    expect(
      await web.delegate.request!(_request('https://shop.example.com/paid')),
      NavigationDecision.prevent,
    );
    web.delegate.urlChange!(
      const UrlChange(url: 'https://shop.example.com/paid'),
    );
    await tester.pumpAndSettle();

    expect(results, [PaymentStatus.success]);
    expect(find.text('order'), findsOneWidget);
  });

  testWidgets('leaving the page is not a result', (tester) async {
    final results = await open(tester);
    AppNavigator.back<PaymentStatus>();
    await tester.pumpAndSettle();
    expect(results, [null]);
  });

  testWidgets(
    'a failed page can be loaded again, a failed picture is ignored',
    (tester) async {
      await open(tester);
      web.delegate.error!(_error(mainFrame: false));
      await tester.pump();
      expect(find.byType(AppErrorView), findsNothing);

      web.delegate.error!(_error(mainFrame: true));
      await tester.pump();
      tester.widget<AppErrorView>(find.byType(AppErrorView)).onRetry!();
      await tester.pump();

      expect(web.controller.reloads, 1);
      expect(find.byType(AppErrorView), findsNothing);
    },
  );
}

NavigationRequest _request(String url) =>
    NavigationRequest(url: url, isMainFrame: true);

WebResourceError _error({required bool mainFrame}) => WebResourceError(
  errorCode: -1,
  description: 'offline',
  isForMainFrame: mainFrame,
);

class _FakeWeb extends WebViewPlatform {
  late _FakeController controller;
  late _FakeDelegate delegate;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => controller = _FakeController(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate = _FakeDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _FakeWidget(params);
}

class _FakeController extends PlatformWebViewController {
  _FakeController(super.params) : super.implementation();
  final loaded = <String>[];
  int reloads = 0;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}
  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      loaded.add('${params.uri}');
  @override
  Future<void> reload() async => reloads++;
}

class _FakeDelegate extends PlatformNavigationDelegate {
  _FakeDelegate(super.params) : super.implementation();
  NavigationRequestCallback? request;
  UrlChangeCallback? urlChange;
  WebResourceErrorCallback? error;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback value) async =>
      request = value;
  @override
  Future<void> setOnUrlChange(UrlChangeCallback value) async =>
      urlChange = value;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback value) async =>
      error = value;
  @override
  Future<void> setOnProgress(ProgressCallback value) async {}
}

class _FakeWidget extends PlatformWebViewWidget {
  _FakeWidget(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
