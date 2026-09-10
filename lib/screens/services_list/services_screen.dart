import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../../models/service_model.dart';
import '../../utils/category_options.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/language_toggle_button.dart';
import '../../widgets/sign_out_button.dart';
import '../../widgets/offline_banner.dart';

/// Services list screen: search, filter by category, and see every
/// service ordered with the closest ones easy to spot — the "browse"
/// counterpart to the map's visual view of the same live Firestore data.
///
/// Admins see this exact same screen — no separate admin UI — but each
/// card grows an extra row of Approve / Reject / Remove actions, and
/// rejected services (hidden from everyone else) still show up here so
/// they can be reviewed or restored. Whether the signed-in user is an
/// admin comes from the app-wide `StreamProvider<bool>` set up in
/// main.dart, so it updates live if their role ever changes mid-session.
class ServicesScreen extends StatefulWidget {
  final void Function(ServiceModel service)? onServiceSelected;

  const ServicesScreen({super.key, this.onServiceSelected});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final _firestoreService = FirestoreService();
  final _locationService = LocationService();
  final _searchController = TextEditingController();

  String _searchQuery = '';
  String? _selectedCategoryId; // null = all categories
  double? _selectedMaxDistanceMeters; // null = any distance
  Position? _userPosition;

  @override
  void initState() {
    super.initState();
    // Best-effort: if this fails (permission revoked, etc.) the list
    // still works, just without distances.
    _locationService.getCurrentPosition().then((position) {
      if (mounted) setState(() => _userPosition = position);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double? _distanceMeters(ServiceModel service) {
    if (_userPosition == null) return null;
    return Geolocator.distanceBetween(
      _userPosition!.latitude, _userPosition!.longitude, service.latitude, service.longitude,
    );
  }

  List<ServiceModel> _applyFilters(List<ServiceModel> services, bool isAdmin) {
    return services.where((service) {
      // Rejected services are only ever shown to admins reviewing them
      // — that's the whole point of rejecting one.
      if (service.isRejected && !isAdmin) return false;

      final matchesCategory =
          _selectedCategoryId == null || service.categoryId == _selectedCategoryId;
      final matchesSearch = _searchQuery.isEmpty ||
          service.serviceName.toLowerCase().contains(_searchQuery.toLowerCase());

      // If a distance range is selected but we don't know the user's
      // position yet, exclude the service rather than silently ignore
      // the filter — showing everything would be misleading about
      // what "< 1 km" actually means right now.
      final matchesDistance = _selectedMaxDistanceMeters == null ||
          ((_distanceMeters(service) ?? double.infinity) <= _selectedMaxDistanceMeters!);

      return matchesCategory && matchesSearch && matchesDistance;
    }).toList()
      ..sort((a, b) {
        final distanceA = _distanceMeters(a) ?? 0;
        final distanceB = _distanceMeters(b) ?? 0;
        return distanceA.compareTo(distanceB);
      });
  }

  String? _distanceLabel(ServiceModel service) {
    final meters = _distanceMeters(service);
    if (meters == null) return null;
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  Future<void> _setApprovalStatus(ServiceModel service, String status) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await _firestoreService.setApprovalStatus(service.id, status);
      if (!mounted) return;
      final message = switch (status) {
        'approved' => l10n.serviceApproved,
        'rejected' => l10n.serviceRejected,
        _ => l10n.serviceUnapproved,
      };
      _showSnack(message);
    } catch (_) {
      if (!mounted) return;
      _showSnack(l10n.genericError, isError: true);
    }
  }

  Future<void> _confirmAndRemove(ServiceModel service) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.confirmRemoveTitle),
        content: Text(l10n.confirmRemoveMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.remove, style: TextStyle(color: Colors.red.shade700)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await _firestoreService.deleteService(service.id);
      if (!mounted) return;
      _showSnack(l10n.serviceRemoved);
    } catch (_) {
      if (!mounted) return;
      _showSnack(l10n.genericError, isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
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
    // Live: updates immediately if this user's role ever changes while
    // they're using the app (see the StreamProvider set up in main.dart).
    final isAdmin = context.watch<bool>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabServices),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageToggleButton(),
          ),
          const SignOutButton(),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _filterChip(
                  label: l10n.filterAll,
                  isSelected: _selectedCategoryId == null,
                  onTap: () => setState(() => _selectedCategoryId = null),
                ),
                const SizedBox(width: 8),
                ...categories.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _filterChip(
                      label: category.label,
                      icon: category.icon,
                      color: category.color,
                      isSelected: _selectedCategoryId == category.id,
                      onTap: () => setState(
                        () => _selectedCategoryId =
                            _selectedCategoryId == category.id ? null : category.id,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _filterChip(
                  label: l10n.distanceAny,
                  isSelected: _selectedMaxDistanceMeters == null,
                  onTap: () => setState(() => _selectedMaxDistanceMeters = null),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  label: l10n.distanceUnder1km,
                  isSelected: _selectedMaxDistanceMeters == 1000,
                  onTap: () => setState(
                    () => _selectedMaxDistanceMeters = _selectedMaxDistanceMeters == 1000 ? null : 1000,
                  ),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  label: l10n.distanceUnder2km,
                  isSelected: _selectedMaxDistanceMeters == 2000,
                  onTap: () => setState(
                    () => _selectedMaxDistanceMeters = _selectedMaxDistanceMeters == 2000 ? null : 2000,
                  ),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  label: l10n.distanceUnder5km,
                  isSelected: _selectedMaxDistanceMeters == 5000,
                  onTap: () => setState(
                    () => _selectedMaxDistanceMeters = _selectedMaxDistanceMeters == 5000 ? null : 5000,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<ServiceModel>>(
              stream: _firestoreService.getServicesStreamWithCache(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final services = _applyFilters(snapshot.data ?? [], isAdmin);

                if (services.isEmpty) {
                  return Center(
                    child: Text(l10n.noResults, style: const TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: services.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final service = services[index];
                    final category = categories.firstWhere(
                      (c) => c.id == service.categoryId,
                      orElse: () => categories.first,
                    );
                    return _ServiceListItem(
                      service: service,
                      category: category,
                      distanceLabel: _distanceLabel(service),
                      onTap: widget.onServiceSelected == null
                          ? null
                          : () => widget.onServiceSelected!(service),
                      isAdmin: isAdmin,
                      onApprove: () => _setApprovalStatus(service, 'approved'),
                      onUnapprove: () => _setApprovalStatus(service, 'pending'),
                      onReject: () => _setApprovalStatus(service, 'rejected'),
                      onRemove: () => _confirmAndRemove(service),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
    Color? color,
  }) {
    final chipColor = color ?? const Color(0xFF1565C0);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? chipColor.withValues(alpha: 0.15) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? chipColor : Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: chipColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? chipColor : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceListItem extends StatelessWidget {
  final ServiceModel service;
  final CategoryOption category;
  final String? distanceLabel;
  final VoidCallback? onTap;
  final bool isAdmin;
  final VoidCallback onApprove;
  final VoidCallback onUnapprove;
  final VoidCallback onReject;
  final VoidCallback onRemove;

  const _ServiceListItem({
    required this.service,
    required this.category,
    required this.distanceLabel,
    required this.isAdmin,
    required this.onApprove,
    required this.onUnapprove,
    required this.onReject,
    required this.onRemove,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final statusColor = serviceStatusColor(service.status);
    final statusLabel = service.status == 'Working' ? l10n.statusWorking : l10n.statusNotWorking;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              // A rejected card (only ever visible to an admin) gets a
              // red-tinted border so it reads as "needs attention"
              // at a glance in a list otherwise full of normal cards.
              color: service.isRejected ? Colors.red.shade200 : Colors.grey.shade200,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: category.color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(category.icon, color: category.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                service.serviceName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                            ),
                            // Visible to everyone, not just admins — a
                            // small trust signal, not a gate.
                            if (service.isApproved) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.verified, size: 15, color: Colors.blue.shade600),
                            ],
                            // Only reachable by an admin — regular users
                            // never see a rejected service's card at all.
                            if (service.isRejected) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l10n.rejectedBadge,
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.red.shade700),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 6),
                            Text(statusLabel, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (distanceLabel != null)
                    Text(
                      distanceLabel!,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
                    ),
                ],
              ),
              if (isAdmin) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  children: [
                    // The primary action swaps with the current state,
                    // instead of leaving a now-meaningless "Approve"
                    // button sitting on an already-approved card.
                    Expanded(
                      child: service.isApproved
                          ? _adminActionButton(
                              icon: Icons.undo,
                              label: l10n.unapprove,
                              color: Colors.grey.shade700,
                              onPressed: onUnapprove,
                            )
                          : _adminActionButton(
                              icon: Icons.check_circle_outline,
                              label: l10n.approve,
                              color: Colors.green.shade700,
                              onPressed: onApprove,
                            ),
                    ),
                    const SizedBox(width: 6),
                    if (!service.isRejected) ...[
                      Expanded(
                        child: _adminActionButton(
                          icon: Icons.cancel_outlined,
                          label: l10n.reject,
                          color: Colors.orange.shade800,
                          onPressed: onReject,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: _adminActionButton(
                        icon: Icons.delete_outline,
                        label: l10n.remove,
                        color: Colors.red.shade700,
                        onPressed: onRemove,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _adminActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: color),
      label: Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}