import 'package:material_ui/material_ui.dart';

import '../responsive/app_scaffold.dart';
import 'app_html_widget.dart';

/// Privacy, terms, and about.
class StaticPageScreen extends StatelessWidget {
  const StaticPageScreen({super.key, required this.title, required this.html});

  final String title;
  final String html;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: title,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AppHtmlWidget(html: html),
      ),
    );
  }
}
