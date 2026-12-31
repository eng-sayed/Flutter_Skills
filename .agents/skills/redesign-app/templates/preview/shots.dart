import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'data.dart';
import 'harness.dart';

/// Every screen, and every state a person can meet on it. Numbered names keep
/// the contact sheets in the order of the app.
final List<Shot> shots = [
  // Shot('01_login', () => const LoginScreen(), guest: true),
  // Shot('10_home', () => const HomeScreen()),
  // Shot('11_home_end', () => const HomeScreen(), scroll: 900),
  // Shot('12_home_empty', () => const HomeScreen(), state: PreviewState.empty),
  // Shot('13_home_error', () => const HomeScreen(), state: PreviewState.error),
  // Shot('14_home_sheet', () => const HomeScreen(), after: tapText('تصفية', 'Filter')),
];

Future<void> Function(WidgetTester) tapText(String ar, String en) =>
    (t) => t.tap(find.text(tr(ar, en)).last, warnIfMissed: false);

Future<void> Function(WidgetTester) tapIcon(IconData icon) =>
    (t) => t.tap(find.byIcon(icon).first, warnIfMissed: false);
