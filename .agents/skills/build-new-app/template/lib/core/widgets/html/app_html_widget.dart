import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/launcher_service.dart';

/// HTML from the backend (privacy, terms, about) in the app's font and colors.
class AppHtmlWidget extends StatelessWidget {
  const AppHtmlWidget({super.key, required this.html});

  final String html;

  /// The text comes from outside, so a link may only open these.
  static const _schemes = {'https', 'http', 'tel', 'mailto'};

  static bool canOpen(String url) =>
      _schemes.contains(Uri.tryParse(url)?.scheme);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rgb = theme.colorScheme.primary.toARGB32() & 0xFFFFFF;
    final linkColor = '#${rgb.toRadixString(16).padLeft(6, '0')}';
    return HtmlWidget(
      html,
      textStyle: theme.textTheme.bodyMedium,
      customStylesBuilder: (element) =>
          element.localName == 'a' ? {'color': linkColor} : null,
      // False lets the package handle it: a #part link scrolls there.
      onTapUrl: (url) async {
        if (url.startsWith('#')) return false;
        if (canOpen(url)) await LauncherService.openUrl(url);
        return true;
      },
    );
  }
}
