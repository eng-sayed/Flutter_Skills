import 'package:easy_localization/easy_localization.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../router/app_navigator.dart';
import '../widgets/buttons/app_button.dart';
import '../widgets/notifier/notification_type.dart';
import '../widgets/notifier/app_notifier.dart';
import '../widgets/responsive/app_scaffold.dart';
import 'location_picker_controller.dart';
import 'location_service.dart';

/// Choose a point by a tap or by dragging the pin.
///
/// ```dart
/// final place = await AppNavigator.to<PickedLocation>(
///   LocationPickerScreen(initial: address?.position),
/// );
/// ```
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    super.key,
    this.initial,
    this.service = const LocationService(),
  });

  /// The saved point when the user edits an address.
  final LatLng? initial;
  final LocationService service;

  /// Shown before the user picks: change it to the app's city.
  static const fallback = LatLng(24.7136, 46.6753);

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  late final _picker = LocationPickerController(
    start: widget.initial ?? LocationPickerScreen.fallback,
    service: widget.service,
  );

  Future<void> _goToCurrent() async {
    if (await _picker.goToCurrent() || !mounted) return;
    AppNotifier.show(
      message: 'location_unavailable'.tr(),
      type: AppNotificationType.warning,
    );
  }

  Future<void> _confirm() async {
    final place = await _picker.confirm(context.locale);
    // The user may have left while the address was loading.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    AppNavigator.back(place);
  }

  @override
  void dispose() {
    _picker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'location_pick'.tr(),
      body: Column(
        children: [
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: _picker.point,
              builder: (_, point, _) => GoogleMap(
                initialCameraPosition: CameraPosition(target: point, zoom: 14),
                onMapCreated: _picker.onMapCreated,
                onTap: _picker.select,
                zoomControlsEnabled: false,
                myLocationButtonEnabled: false,
                markers: {
                  Marker(
                    markerId: const MarkerId('picked'),
                    position: point,
                    draggable: true,
                    onDragEnd: _picker.select,
                  ),
                },
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.all(16),
            child: Column(
              spacing: 8,
              children: [
                AppButton(
                  title: 'location_current'.tr(),
                  variant: AppButtonVariant.outlined,
                  onTap: _goToCurrent,
                ),
                AppButton(title: 'confirm'.tr(), onTap: _confirm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
