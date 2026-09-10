import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/category_options.dart';
import '../../widgets/language_toggle_button.dart';
import '../../widgets/sign_out_button.dart';
import '../../widgets/offline_banner.dart';
import '../location_picker/location_picker_screen.dart';

/// Add Service screen: lets a signed-in user submit a new humanitarian
/// service (water point, bakery, medical center, etc.) to Firestore.
///
/// The location defaults to the device's current GPS position (the
/// common case: a volunteer standing at the place they're reporting),
/// but can be switched to a point picked manually on a map — e.g. for
/// reporting a service somewhere the user isn't physically standing.
class AddServiceScreen extends StatefulWidget {
  const AddServiceScreen({super.key});

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestoreService = FirestoreService();
  final _locationService = LocationService();

  final _nameController = TextEditingController();

  String? _selectedCategoryId;
  String _selectedStatus = 'Working';
  bool _isSubmitting = false;

  // Location mode: true = use device GPS at submit time, false = use
  // _pickedLocation (chosen via LocationPickerScreen).
  bool _useCurrentLocation = true;
  LatLng? _pickedLocation;

  // Only shown/used when the 'danger' category is selected.
  double _dangerRadiusMeters = 120;

  static const _primaryBlue = Color(0xFF1565C0);

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickLocationOnMap(AppLocalizations l10n) async {
    LatLng initialCenter;
    try {
      final position = await _locationService.getCurrentPosition();
      initialCenter = LatLng(position.latitude, position.longitude);
    } catch (_) {
      // Fall back to a reasonable default (Gaza) if location can't be
      // read right now — the user can still pan anywhere on the map.
      initialCenter = const LatLng(31.5, 34.47);
    }

    if (!mounted) return;
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialCenter: _pickedLocation ?? initialCenter,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _pickedLocation = result;
        _useCurrentLocation = false;
      });
    }
  }

  Future<void> _submit(AppLocalizations l10n, bool isAdmin) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      _showMessage(l10n.pleaseSelectCategory, isError: true);
      return;
    }
    if (!_useCurrentLocation && _pickedLocation == null) {
      _showMessage(l10n.pickLocation, isError: true);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // AuthGate guarantees a signed-in user here.

    setState(() => _isSubmitting = true);
    try {
      final LatLng location;
      if (_useCurrentLocation) {
        final position = await _locationService.getCurrentPosition();
        location = LatLng(position.latitude, position.longitude);
      } else {
        location = _pickedLocation!;
      }

      await _firestoreService.addService(
        serviceName: _nameController.text.trim(),
        categoryId: _selectedCategoryId!,
        status: _selectedStatus,
        createdBy: user.uid,
        latitude: location.latitude,
        longitude: location.longitude,
        radiusMeters: _selectedCategoryId == 'danger' ? _dangerRadiusMeters : null,
        // An admin's own submission doesn't need a review only an
        // admin could perform anyway — it's approved immediately.
        // Everyone else's starts pending, per the default in
        // FirestoreService.addService.
        approvalStatus: isAdmin ? 'approved' : 'pending',
      );
      if (!mounted) return;

      // The addService() call above already succeeded from Dart's
      // point of view even if we're offline — that's Firestore's
      // built-in write queue (enabled in main.dart) at work, not a
      // bug. We only check connectivity here to decide which message
      // to show; the actual queueing/sync already happened on its own.
      final connectivity = await Connectivity().checkConnectivity();
      final isOffline = connectivity.every((r) => r == ConnectivityResult.none);
      if (!mounted) return;
      Navigator.of(context).pop(isOffline ? 'offline' : 'success');
    } on Exception catch (_) {
      if (!mounted) return;
      _showMessage(l10n.genericError, isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categories = buildCategoryOptions(l10n);
    final isAdmin = context.watch<bool>();
    final isDanger = _selectedCategoryId == 'danger';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.addService),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageToggleButton(),
          ),
          const SignOutButton(),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const OfflineBanner(),
                const SizedBox(height: 12),
                _buildLabel(l10n.serviceName),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: l10n.serviceNameHint,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty) ? l10n.pleaseEnterServiceName : null,
                ),
                const SizedBox(height: 24),
                _buildLabel(l10n.category),
                const SizedBox(height: 12),
                _buildCategoryPicker(categories),
                const SizedBox(height: 24),
                _buildLabel(l10n.status),
                const SizedBox(height: 12),
                _buildStatusToggle(l10n),
                if (isDanger) ...[
                  const SizedBox(height: 24),
                  _buildLabel(l10n.dangerRadius),
                  const SizedBox(height: 8),
                  _buildDangerRadiusSlider(l10n),
                ],
                const SizedBox(height: 24),
                _buildLabel(l10n.location),
                const SizedBox(height: 12),
                _buildLocationModeToggle(l10n),
                // The toggle chip above ("Use my current location")
                // already conveys that state clearly on its own — a
                // second box repeating "Using your current location"
                // right underneath was pure duplication. This box now
                // only appears once there's actually new information to
                // show: the coordinates of a manually picked point.
                if (!_useCurrentLocation && _pickedLocation != null) ...[
                  const SizedBox(height: 8),
                  _buildLocationInfo(l10n),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : () => _submit(l10n, isAdmin),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                          )
                        : Text(
                            l10n.submit,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0D2B4E)),
    );
  }

  Widget _buildCategoryPicker(List<CategoryOption> categories) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: categories.map((category) {
        final isSelected = _selectedCategoryId == category.id;
        return GestureDetector(
          onTap: () => setState(() => _selectedCategoryId = category.id),
          child: Container(
            width: 74,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? category.color.withValues(alpha: 0.15) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? category.color : Colors.grey.shade300,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(category.icon, color: category.color, size: 26),
                const SizedBox(height: 6),
                Text(
                  category.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatusToggle(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: _statusChip(
            label: l10n.statusWorking,
            value: 'Working',
            color: Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statusChip(
            label: l10n.statusNotWorking,
            value: 'Not Working',
            color: Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _statusChip({required String label, required String value, required Color color}) {
    final isSelected = _selectedStatus == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedStatus = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isSelected ? color : Colors.grey.shade300, width: isSelected ? 2 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              value == 'Working' ? Icons.check_circle : Icons.cancel,
              color: color,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerRadiusSlider(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(
            child: Slider(
              value: _dangerRadiusMeters,
              min: 20,
              max: 500,
              divisions: 24,
              activeColor: Colors.red.shade400,
              label: '${_dangerRadiusMeters.round()} ${l10n.meters}',
              onChanged: (value) => setState(() => _dangerRadiusMeters = value),
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              '${_dangerRadiusMeters.round()} ${l10n.meters}',
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationModeToggle(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: _locationModeChip(
            label: l10n.useCurrentLocation,
            icon: Icons.my_location,
            isSelected: _useCurrentLocation,
            onTap: () => setState(() => _useCurrentLocation = true),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _locationModeChip(
            label: l10n.pickOnMap,
            icon: Icons.map_outlined,
            isSelected: !_useCurrentLocation,
            onTap: () => _pickLocationOnMap(l10n),
          ),
        ),
      ],
    );
  }

  Widget _locationModeChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? _primaryBlue.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isSelected ? _primaryBlue : Colors.grey.shade300, width: isSelected ? 2 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _primaryBlue, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Only ever called when a custom location was picked (see the
  /// conditional in build()) — so this always shows the picked
  /// coordinates, never the "using current location" case.
  Widget _buildLocationInfo(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: _primaryBlue.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _primaryBlue.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.place, color: _primaryBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.customLocationSelected,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Directionality(
                  // Coordinates are Latin digits — force LTR so they
                  // don't get visually reordered inside the Arabic
                  // (RTL) layout, same fix as the map popup's distance.
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '${_pickedLocation!.latitude.toStringAsFixed(5)}, '
                    '${_pickedLocation!.longitude.toStringAsFixed(5)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _pickLocationOnMap(l10n),
            child: Text(l10n.changeLocation),
          ),
        ],
      ),
    );
  }
}