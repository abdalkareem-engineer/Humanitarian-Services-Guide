import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../map/map_screen.dart';
import '../services_list/services_screen.dart';
import '../report/report_screen.dart';
import '../../models/service_model.dart';
import '../../l10n/app_localizations.dart';

/// Root screen shown once the user is authenticated. Hosts the bottom
/// navigation bar and switches between the three main tabs described in
/// the project report: Map, Services, and Report.
///
/// Uses an IndexedStack (not a plain switch) so each tab keeps its state
/// — e.g. the map doesn't re-fetch the user's location every time you
/// switch back to it from another tab.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // Lets us call MapScreenState.focusOnLocation() directly from here,
  // e.g. when a service is tapped in the Services tab, without any
  // extra state-management package.
  final _mapScreenKey = GlobalKey<MapScreenState>();

  /// Switches to the Map tab and centers it on the given service.
  void _focusMapOnService(ServiceModel service) {
    setState(() => _currentIndex = 0);
    // IndexedStack builds all tabs up front, so MapScreenState already
    // exists at this point — no need to wait for the next frame.
    _mapScreenKey.currentState?.focusOnLocation(
      LatLng(service.latitude, service.longitude),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final tabs = [
      MapScreen(key: _mapScreenKey),
      ServicesScreen(onServiceSelected: _focusMapOnService),
      const ReportScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.map_outlined),
            activeIcon: const Icon(Icons.map),
            label: l10n.tabMap,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.list_alt_outlined),
            activeIcon: const Icon(Icons.list_alt),
            label: l10n.tabServices,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.report_outlined),
            activeIcon: const Icon(Icons.report),
            label: l10n.tabReport,
          ),
        ],
      ),
    );
  }
}