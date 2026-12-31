import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../network/error/failures.dart';
import '../../router/app_navigator.dart';
import '../error/app_error_view.dart';
import '../responsive/app_scaffold.dart';

enum PaymentStatus { success, failure, cancelled }

/// Opens the gateway's page and closes with what its return address says.
///
/// Null means the user left the page, which says nothing about the money. In
/// every case ask the backend for the order's state before showing it as paid:
/// an address can be typed, a server's answer cannot.
///
/// ```dart
/// final status = await AppNavigator.to<PaymentStatus>(
///   PaymentWebViewScreen(title: title, url: url, statusOf: gatewayStatus),
/// );
/// ```
class PaymentWebViewScreen extends StatefulWidget {
  const PaymentWebViewScreen({
    super.key,
    required this.title,
    required this.url,
    required this.statusOf,
  });

  final String title;
  final Uri url;

  /// The result for a return address of the gateway, or null for a page to
  /// show. Take the addresses from the backend's contract.
  final PaymentStatus? Function(Uri url) statusOf;

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  final _progress = ValueNotifier<int>(0);
  final _failed = ValueNotifier<bool>(false);
  late final WebViewController _web;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController();
    unawaited(_open());
  }

  Future<void> _open() async {
    await _web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _web.setNavigationDelegate(
      NavigationDelegate(
        onProgress: (value) {
          if (mounted) _progress.value = value;
        },
        onNavigationRequest: (request) => _finish(request.url)
            ? NavigationDecision.prevent
            : NavigationDecision.navigate,
        // For a page that changes its address without loading a new one.
        onUrlChange: (change) => _finish(change.url),
        onWebResourceError: (error) {
          // A missing picture is not a failed page.
          if (error.isForMainFrame != true || _closed || !mounted) return;
          _failed.value = true;
        },
      ),
    );
    if (mounted) await _web.loadRequest(widget.url);
  }

  /// Both callbacks can report the same address: close once, or the screen
  /// below would close too.
  bool _finish(String? url) {
    if (_closed) return true;
    final uri = Uri.tryParse(url ?? '');
    final status = uri == null ? null : widget.statusOf(uri);
    if (status == null || !mounted) return false;
    _closed = true;
    AppNavigator.back(status);
    return true;
  }

  /// The failed page, not the first one: that could start a second payment.
  void _retry() {
    _failed.value = false;
    unawaited(_web.reload());
  }

  @override
  void dispose() {
    _progress.dispose();
    _failed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: widget.title,
      body: Stack(
        children: [
          WebViewWidget(controller: _web),
          ValueListenableBuilder(
            valueListenable: _progress,
            builder: (_, value, _) => value < 100
                ? LinearProgressIndicator(value: value / 100)
                : const SizedBox.shrink(),
          ),
          ValueListenableBuilder(
            valueListenable: _failed,
            builder: (context, failed, _) => failed
                ? ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: SizedBox.expand(
                      child: AppErrorView(
                        failure: const NetworkFailure(),
                        onRetry: _retry,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
