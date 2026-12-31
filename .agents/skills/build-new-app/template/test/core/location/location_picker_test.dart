import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mason_flutter_base/core/location/location_picker_controller.dart';
import 'package:mason_flutter_base/core/location/location_picker_screen.dart';
import 'package:mason_flutter_base/core/location/location_service.dart';
import 'package:mason_flutter_base/core/location/picked_location.dart';
import 'package:mason_flutter_base/core/router/app_navigator.dart';
import 'package:mason_flutter_base/core/widgets/buttons/app_button.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/localized_app.dart';

const _start = LatLng(24, 46);
const _here = LatLng(30, 31);

void main() {
  setUpLocalization();

  group('controller', () {
    test('goes to the phone, then confirms that point', () async {
      final picker = LocationPickerController(
        start: _start,
        service: _FakeLocation(() async => _here),
      );
      addTearDown(picker.dispose);
      expect(await picker.goToCurrent(), isTrue);
      final place = await picker.confirm(const Locale('ar'));
      expect(place.position, _here);
      expect(place.address, 'ar 30.0');
    });

    test('says so when the phone has no place, and keeps the point', () async {
      final picker = LocationPickerController(
        start: _start,
        service: _FakeLocation(() async => null),
      );
      addTearDown(picker.dispose);
      expect(await picker.goToCurrent(), isFalse);
      expect(picker.point.value, _start);
    });

    test('a late answer does not move a point the user chose', () async {
      final answer = Completer<LatLng?>();
      final picker = LocationPickerController(
        start: _start,
        service: _FakeLocation(() => answer.future),
      );
      addTearDown(picker.dispose);
      final done = picker.goToCurrent();
      picker.select(const LatLng(1, 2));
      answer.complete(_here);
      expect(await done, isTrue);
      expect(picker.point.value, const LatLng(1, 2));
    });

    test('an answer after closing is ignored', () async {
      final answer = Completer<LatLng?>();
      final picker = LocationPickerController(
        start: _start,
        service: _FakeLocation(() => answer.future),
      );
      final done = picker.goToCurrent();
      picker.dispose();
      answer.complete(_here);
      expect(await done, isTrue);
    });
  });

  testWidgets('returns the point that was tapped', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final results = <PickedLocation?>[];
    await tester.pumpWidget(
      const LocalizedApp(home: Scaffold(body: Text('address'))),
    );
    await tester.pumpAndSettle();
    unawaited(
      AppNavigator.to<PickedLocation>(
        LocationPickerScreen(
          initial: _start,
          service: _FakeLocation(() async => null),
        ),
      ).then(results.add),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final map = tester.widget<GoogleMap>(find.byType(GoogleMap));
    expect(map.initialCameraPosition.target, _start);
    map.onTap!(_here);
    await tester.pump();
    expect(
      tester.widget<GoogleMap>(find.byType(GoogleMap)).markers.single.position,
      _here,
    );

    await tester.tap(find.byType(AppButton).last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(results.single?.position, _here);
    debugDefaultTargetPlatformOverride = null;
  });
}

class _FakeLocation extends LocationService {
  const _FakeLocation(this._current);

  final Future<LatLng?> Function() _current;

  @override
  Future<LatLng?> current() => _current();

  @override
  Future<String> addressOf(LatLng point, Locale locale) async =>
      '${locale.languageCode} ${point.latitude}';
}
