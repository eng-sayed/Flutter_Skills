// The same two probes run on the redesign and on a copy of the base branch;
// scripts/compare.sh runs both and shows the differences.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _probe(Shot shot, Future<void> Function(WidgetTester t) body) {
  testWidgets(shot.name, (t) async {
    final old = FlutterError.onError;
    FlutterError.onError = (_) {};
    setView(t);
    await t.runAsync(() async {
      try {
        await body(t);
      } catch (e) {
        debugPrint('PROBE-ERROR ${shot.name} ${'$e'.split('\n').first}');
      }
      await closeAll(t);
    });
    FlutterError.onError = old;
    t.takeException();
    t.view.reset();
  }, timeout: const Timeout(Duration(minutes: 9)));
}

/// What the edge swipe and the system back button do on every screen.
void runBack(List<Shot> shots, {int part = 0, int of = 1}) {
  setUpAll(boot);
  for (final shot in pick(shots, part, of).where((s) => s.isPlain)) {
    _probe(shot, (t) async {
      final key = await openShot(t, shot, material: true);
      if (key.currentContext == null) {
        debugPrint('BACK ${shot.name} | closed-itself');
        return;
      }
      final swipe = ModalRoute.of(key.currentContext!)!.popDisposition.name;
      await t.binding.handlePopRoute();
      await tick(t, 8);
      debugPrint(
        'BACK ${shot.name} | swipe=$swipe closed=${key.currentContext == null}',
      );
    });
  }
}

Finder _labels() => find.byWidgetPredicate(
  (w) => w is Text && (w.data ?? '').trim().isNotEmpty,
);

int _sheets() =>
    find.byType(BottomSheet).evaluate().length +
    find.byType(Dialog).evaluate().length;

/// Presses every label of every screen and records the requests it sends, the
/// sheet it opens and the screen it leads to. Icon-only buttons are not
/// covered: test those by hand.
void runAct(List<Shot> shots, {int part = 0, int of = 1}) {
  setUpAll(boot);
  for (final shot in pick(shots, part, of).where((s) => s.isPlain)) {
    _probe(shot, (t) async {
      await openShot(t, shot);
      final labels = <String>{};
      void collect() =>
          labels.addAll(t.widgetList<Text>(_labels()).map((w) => w.data!));
      collect();
      final p = mainScroll();
      for (var y = 300.0; p != null && y < p.maxScrollExtent + 300; y += 300) {
        if (y > 9000) break;
        p.jumpTo(y.clamp(0, p.maxScrollExtent));
        await tick(t, 2);
        collect();
      }
      for (final label in labels.where((l) => l.length < 45)) {
        final key = await openShot(t, shot);
        final target = find.text(label);
        final q = mainScroll();
        for (
          var y = 0.0;
          target.evaluate().isEmpty && q != null && y < q.maxScrollExtent + 250;
          y += 250
        ) {
          q.jumpTo(y.clamp(0, q.maxScrollExtent));
          await tick(t, 1);
        }
        final name = label.replaceAll('\n', ' ');
        if (target.evaluate().isEmpty) {
          debugPrint('ACT ${shot.name} | $name | gone');
          continue;
        }
        await Scrollable.ensureVisible(
          target.evaluate().last,
          alignment: .4,
        );
        await tick(t, 1);
        FakeAdapter.sent.clear();
        final before = _sheets();
        await t.tap(target.last, warnIfMissed: false);
        await tick(t, 9);
        final screens = find
            .byWidgetPredicate(
              (w) => RegExp(r'^[A-Z]\w*(Screen|Tab)$').hasMatch('${w.runtimeType}'),
            )
            .evaluate();
        final sent = FakeAdapter.sent.map((s) => s.replaceAll('\n', ' '));
        debugPrint(
          'ACT ${shot.name} | $name | sent=${sent.toList()} '
          'open=${key.currentContext != null} sheet=${_sheets() > before} '
          'on=${screens.isEmpty ? '' : screens.last.widget.runtimeType}',
        );
      }
    });
  }
}
