import 'package:flutter_test/flutter_test.dart';
import 'package:mason_flutter_base/core/widgets/html/app_html_widget.dart';
import 'package:mason_flutter_base/core/widgets/html/static_page_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/localized_app.dart';

void main() {
  setUpLocalization();

  for (final (locale, direction) in [
    (const Locale('ar'), TextDirection.rtl),
    (const Locale('en'), TextDirection.ltr),
  ]) {
    testWidgets('the page follows $locale', (tester) async {
      await tester.pumpWidget(
        LocalizedApp(
          locale: locale,
          home: const StaticPageScreen(
            title: 'Terms',
            html: '<h1>One</h1><p>Two <a href="https://x.com">link</a></p>',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final text = find.textContaining('Two', findRichText: true);
      expect(text, findsWidgets);
      expect(Directionality.of(tester.element(text.first)), direction);
      expect(tester.takeException(), isNull);
    });
  }

  test('only web, phone, and mail links open', () {
    expect(AppHtmlWidget.canOpen('https://x.com'), isTrue);
    expect(AppHtmlWidget.canOpen('tel:920000000'), isTrue);
    expect(AppHtmlWidget.canOpen('mailto:a@x.com'), isTrue);
    expect(AppHtmlWidget.canOpen('#part'), isFalse);
    expect(AppHtmlWidget.canOpen('intent://x'), isFalse);
    expect(AppHtmlWidget.canOpen(''), isFalse);
  });
}
