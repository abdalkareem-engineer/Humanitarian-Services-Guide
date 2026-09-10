import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/location_service.dart';
import '../../services/firestore_service.dart';
import '../../models/service_model.dart';
import '../../l10n/app_localizations.dart';
import '../add_service/add_service_screen.dart';
import '../report/report_screen.dart';
import '../../utils/category_options.dart';
import '../../widgets/language_toggle_button.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/sign_out_button.dart';

// Used to compute the distance shown in the service detail popup.
double _metersBetween(LatLng a, LatLng b) =>
    Geolocator.distanceBetween(a.latitude, a.longitude, b.latitude, b.longitude);

String _formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

/// Main map screen: shows OpenStreetMap tiles, the user's current
/// location, and a live marker for every document in the `services`
/// Firestore collection (updates in real time via StreamBuilder — no
/// manual refresh needed).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => MapScreenState();
}

/// Public (not prefixed with `_`) so [MainShell] can hold a
/// `GlobalKey<MapScreenState>` and call [focusOnLocation] directly when
/// the user taps a service from the Services tab.
class MapScreenState extends State<MapScreen> {
  final _locationService = LocationService();
  final _firestoreService = FirestoreService();
  final _mapController = MapController();

  LatLng? _currentPosition;
  bool _isLoadingLocation = true;
  String? _locationErrorKey;

  static const _fallbackCenter = LatLng(31.5, 34.47); // Gaza, used only until GPS resolves.

  @override
  void initState() {
    super.initState();
    _resolveCurrentLocation();
  }

  /// Moves the map to a given point (e.g. a service selected from the
  /// Services tab) and zooms in close enough to see it clearly.
  /// No-ops while the map itself hasn't finished loading yet.
  void focusOnLocation(LatLng point) {
    if (_isLoadingLocation || _locationErrorKey != null) return;
    _mapController.move(point, 17);
  }

  void _zoomIn() {
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom + 1);
  }

  void _zoomOut() {
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom - 1);
  }

  Future<void> _resolveCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationErrorKey = null;
    });

    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _isLoadingLocation = false;
      });
      // No need to call _mapController.move() here: FlutterMap is built
      // for the first time right after this setState, using
      // _currentPosition as its initialCenter. Calling move() before the
      // map widget exists throws, because the controller isn't attached
      // to anything yet — that was the bug causing the false "retry"
      // error even though the position was fetched successfully.
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _locationErrorKey = e.toString();
        _isLoadingLocation = false;
      });
    }
  }

  String _errorMessage(AppLocalizations l10n) {
    if (_locationErrorKey == null) return '';
    if (_locationErrorKey!.contains('location_service_disabled')) {
      return l10n.locationServiceDisabled;
    }
    if (_locationErrorKey!.contains('location_permission_denied_forever')) {
      return l10n.locationPermissionDeniedForever;
    }
    if (_locationErrorKey!.contains('location_permission_denied')) {
      return l10n.locationPermissionDenied;
    }
    if (_locationErrorKey!.contains('location_timeout')) {
      return l10n.locationTimeout;
    }
    return l10n.genericError;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Live: updates immediately if this user's role ever changes while
    // they're using the app (see the StreamProvider set up in main.dart).
    final isAdmin = context.watch<bool>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: _isLoadingLocation
                  ? _buildLoading(l10n)
                  : _locationErrorKey != null
                      ? _buildLocationError(l10n)
                      : _buildMap(l10n, isAdmin),
            ),
          ],
        ),
      ),
      floatingActionButton: _isLoadingLocation || _locationErrorKey != null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FloatingActionButton.extended(
                  heroTag: 'addService',
                  onPressed: () async {
                    final result = await Navigator.of(context).push<String>(
                      MaterialPageRoute(builder: (_) => const AddServiceScreen()),
                    );
                    if (result != null && mounted) {
                      final isOffline = result == 'offline';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isOffline ? l10n.serviceAddedOffline : l10n.serviceAddedSuccess),
                          backgroundColor: isOffline ? Colors.orange.shade700 : Colors.green.shade700,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addService),
                ),
                const SizedBox(height: 12),
                FloatingActionButton(
                  heroTag: 'recenter',
                  tooltip: l10n.recenterMap,
                  onPressed: () {
                    if (_currentPosition != null) {
                      _mapController.move(_currentPosition!, 15);
                    }
                  },
                  child: const Icon(Icons.my_location),
                ),
              ],
            ),
    );
  }

  Widget _buildLoading(AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(l10n.loadingLocation),
        ],
      ),
    );
  }

  Widget _buildLocationError(AppLocalizations l10n) {
    final isServiceDisabled = _locationErrorKey?.contains('location_service_disabled') ?? false;
    final isPermissionDeniedForever =
        _locationErrorKey?.contains('location_permission_denied_forever') ?? false;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _errorMessage(l10n),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 20),
            // Rather than just telling the user to go turn location on
            // themselves, jump them straight to the right system screen
            // — the device's Location settings if the service itself is
            // off, or the app's own permission settings if permission
            // was permanently denied. Either way, they come straight
            // back and just tap Retry.
            //
            // Web has no such settings screen to deep-link to — the
            // browser handles the location permission prompt itself —
            // so these buttons only ever show on Android/iOS.
            if (!kIsWeb && isServiceDisabled)
              ElevatedButton.icon(
                onPressed: () async {
                  await Geolocator.openLocationSettings();
                },
                icon: const Icon(Icons.location_on),
                label: Text(l10n.enableLocation),
              )
            else if (!kIsWeb && isPermissionDeniedForever)
              ElevatedButton.icon(
                onPressed: () async {
                  await Geolocator.openAppSettings();
                },
                icon: const Icon(Icons.settings),
                label: Text(l10n.openSettings),
              ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _resolveCurrentLocation,
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMap(AppLocalizations l10n, bool isAdmin) {
    return StreamBuilder<List<ServiceModel>>(
      stream: _firestoreService.getServicesStreamWithCache(),
      builder: (context, snapshot) {
        // Rejected services are only ever shown to admins reviewing
        // them — a regular user should never see that marker at all.
        final allServices = snapshot.data ?? [];
        final services = isAdmin
            ? allServices
            : allServices.where((s) => !s.isRejected).toList();
        final categories = buildCategoryOptions(l10n);

        return Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentPosition ?? _fallbackCenter,
                initialZoom: 15,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  // Required by OpenStreetMap's usage policy to identify the app.
                  userAgentPackageName: 'com.example.hsg_app',
                  // Only pre-fetches 1 extra ring of tiles beyond the visible
                  // viewport (default is 2), trading a little panning
                  // smoothness for meaningfully less data downloaded per
                  // session — worthwhile on the slow connections this app
                  // is designed for. Combined with flutter_map v8's
                  // automatic on-disk tile caching, a tile is only ever
                  // downloaded once per device, not once per visit.
                  keepBuffer: 1,
                ),
                // Danger zones get a translucent red circle behind their
                // marker, so an unsafe area reads as a *zone* on the map
                // at a glance — not just another pin identical to a
                // bakery or water point. Placed above the tiles but
                // below the MarkerLayer, so the warning icon still sits
                // clearly on top of its own highlighted area.
                CircleLayer(
                  circles: services
                      .where((service) => service.categoryId == 'danger')
                      .map(
                        (service) => CircleMarker(
                          point: LatLng(service.latitude, service.longitude),
                          radius: service.radiusMeters ?? 120,
                          useRadiusInMeter: true,
                          color: Colors.red.withValues(alpha: 0.18),
                          borderColor: Colors.red.withValues(alpha: 0.6),
                          borderStrokeWidth: 2,
                        ),
                      )
                      .toList(),
                ),
                MarkerLayer(
                  markers: [
                    // Current user location marker.
                    if (_currentPosition != null)
                      Marker(
                        point: _currentPosition!,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    // One marker per service document. The icon shape
                    // shows *what* the service is (its category) at a
                    // glance, and the color shows *whether it's working*
                    // — so "is this a working water point?" is readable
                    // from the map without tapping anything. Danger
                    // zones are the one exception: they always render
                    // as a red warning triangle, matching the red
                    // circle drawn behind them.
                    ...services.map(
                      (service) {
                        final isDanger = service.categoryId == 'danger';
                        final category = categories.firstWhere(
                          (c) => c.id == service.categoryId,
                          orElse: () => categories.first,
                        );
                        return Marker(
                          point: LatLng(service.latitude, service.longitude),
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () => _showServiceDetails(context, l10n, service, isAdmin),
                            child: Icon(
                              isDanger ? Icons.warning : category.icon,
                              color: isDanger ? Colors.red.shade700 : serviceStatusColor(service.status),
                              size: 36,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 16,
              top: 16,
              child: _buildZoomControls(),
            ),
            const Positioned(
              left: 16,
              top: 16,
              child: LanguageToggleButton(),
            ),
            Positioned(
              left: 16,
              top: 66,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 2,
                child: SignOutButton(),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildZoomControls() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _zoomIn,
          ),
          Container(height: 1, width: 32, color: Colors.grey.shade300),
          IconButton(
            icon: const Icon(Icons.remove),
            onPressed: _zoomOut,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndRemove(
    BuildContext dialogContext,
    AppLocalizations l10n,
    ServiceModel service,
  ) async {
    final confirmed = await showDialog<bool>(
      context: dialogContext,
      builder: (confirmContext) => AlertDialog(
        title: Text(l10n.confirmRemoveTitle),
        content: Text(l10n.confirmRemoveMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(confirmContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(confirmContext).pop(true),
            child: Text(l10n.remove, style: TextStyle(color: Colors.red.shade700)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _firestoreService.deleteService(service.id);
      if (Navigator.of(dialogContext).canPop()) Navigator.of(dialogContext).pop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.serviceRemoved), backgroundColor: Colors.green.shade700),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.genericError), backgroundColor: Colors.red.shade700),
      );
    }
  }

  Future<void> _setApprovalStatus(AppLocalizations l10n, String serviceId, String status) async {
    try {
      await _firestoreService.setApprovalStatus(serviceId, status);
      if (!mounted) return;
      final message = switch (status) {
        'approved' => l10n.serviceApproved,
        'rejected' => l10n.serviceRejected,
        _ => l10n.serviceUnapproved,
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green.shade700),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.genericError), backgroundColor: Colors.red.shade700),
      );
    }
  }

  void _showServiceDetails(
    BuildContext context,
    AppLocalizations l10n,
    ServiceModel initialService,
    bool isAdmin,
  ) {
    final categories = buildCategoryOptions(l10n);

    // showDialog + Dialog centers its content both vertically and
    // horizontally by default. We switched to this from
    // showModalBottomSheet, which always sticks to the bottom edge —
    // that gave a huge gap above the card and almost none below it,
    // instead of the equal top/bottom spacing the mockup shows.
    showDialog(
      context: context,
      builder: (dialogContext) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        // Makes the card reactive to admin actions in real time: if this
        // service is approved/rejected/removed — by this admin or a
        // different one, on any device — while the card happens to be
        // open, it updates (or auto-closes, if removed) immediately
        // instead of showing stale buttons for a state that no longer
        // exists.
        stream: _firestoreService.watchService(initialService.id),
        builder: (context, snapshot) {
          if (snapshot.hasData && !snapshot.data!.exists) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.of(dialogContext).canPop()) Navigator.of(dialogContext).pop();
            });
            return const SizedBox.shrink();
          }

          final service = (snapshot.hasData && snapshot.data!.exists)
              ? ServiceModel.fromFirestore(snapshot.data!)
              : initialService;

          final category = categories.firstWhere(
            (c) => c.id == service.categoryId,
            orElse: () => categories.first,
          );
          final statusColor = serviceStatusColor(service.status);
          final statusLabel = service.status == 'Working' ? l10n.statusWorking : l10n.statusNotWorking;
          final distanceLabel = _currentPosition != null
              ? _formatDistance(_metersBetween(_currentPosition!, LatLng(service.latitude, service.longitude)))
              : null;

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 8)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    // Alignment.centerRight (not AlignmentDirectional.centerEnd):
                    // the close button is UI chrome, not text, so it should stay
                    // pinned to the physical right side on every language.
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(),
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 22, color: Colors.black54),
                      ),
                    ),
                  ),
                  Icon(category.icon, size: 48, color: category.color),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          service.serviceName,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                      ),
                      // Visible to everyone, not just admins.
                      if (service.isApproved) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.verified, size: 16, color: Colors.blue.shade600),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    category.label,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: category.color),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: statusColor),
                    ),
                  ),
                  // Only an admin ever reaches a rejected service's card
                  // (regular users don't get a marker for it at all), so
                  // this badge only ever shows up in the admin view.
                  if (service.isRejected) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        l10n.rejectedBadge,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.red.shade700),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  distanceLabel != null
                      // Distance text like "0 m" mixes Latin digits with a
                      // Latin unit — wrapping it in a forced LTR Directionality
                      // stops the surrounding Arabic (RTL) context from
                      // reversing it into "m 0". We only do this for the
                      // distance case; the plain-Arabic category fallback
                      // below is left alone since it should stay RTL.
                      ? Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                              const SizedBox(width: 4),
                              Text(
                                distanceLabel,
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                            const SizedBox(width: 4),
                            Text(
                              category.label,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        Navigator.of(this.context).push(
                          MaterialPageRoute(
                            builder: (_) => ReportScreen(preselectedService: service),
                          ),
                        );
                      },
                      icon: const Icon(Icons.flag_outlined, size: 18, color: Colors.white),
                      label: Text(
                        l10n.tabReport,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  // Admin-only controls. The primary action swaps with
                  // the service's current state (Approve <-> Unapprove)
                  // instead of leaving a stale "Approve" button visible
                  // on something that's already approved.
                  if (isAdmin) ...[
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: service.isApproved
                              ? _dialogAdminButton(
                                  icon: Icons.undo,
                                  label: l10n.unapprove,
                                  color: Colors.grey.shade700,
                                  onPressed: () => _setApprovalStatus(l10n, service.id, 'pending'),
                                )
                              : _dialogAdminButton(
                                  icon: Icons.check_circle_outline,
                                  label: l10n.approve,
                                  color: Colors.green.shade700,
                                  onPressed: () => _setApprovalStatus(l10n, service.id, 'approved'),
                                ),
                        ),
                        if (!service.isRejected)
                          Expanded(
                            child: _dialogAdminButton(
                              icon: Icons.cancel_outlined,
                              label: l10n.reject,
                              color: Colors.orange.shade800,
                              onPressed: () => _setApprovalStatus(l10n, service.id, 'rejected'),
                            ),
                          ),
                        Expanded(
                          child: _dialogAdminButton(
                            icon: Icons.delete_outline,
                            label: l10n.remove,
                            color: Colors.red.shade700,
                            onPressed: () => _confirmAndRemove(dialogContext, l10n, service),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _dialogAdminButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 15, color: color),
      label: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}