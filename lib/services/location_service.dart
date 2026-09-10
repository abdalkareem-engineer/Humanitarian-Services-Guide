import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:geolocator/geolocator.dart';

/// Handles device location permission and retrieval.
///
/// Kept separate from the map screen so any other screen (e.g. Add
/// Service) can reuse the same permission-handling logic later.
class LocationService {
  /// On Android, forces the plugin to use the legacy `LocationManager`
  /// API instead of Google Play Services' FusedLocationProviderClient
  /// (the default). This is a well-documented workaround for a known
  /// geolocator/Android-emulator issue: FusedLocationProviderClient
  /// frequently just never resolves when the location was set manually
  /// via the emulator's mock-location controls, while LocationManager
  /// reads that mock location directly and reliably. Real Android
  /// devices are unaffected either way. See:
  /// github.com/Baseflow/flutter-geolocator/issues/1663
  LocationSettings _buildLocationSettings() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.medium,
        forceLocationManager: true,
        timeLimit: const Duration(seconds: 20),
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.medium);
  }

  /// Returns the current position, requesting permission first if needed.
  /// Throws a descriptive [Exception] if location cannot be obtained.
  Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('location_service_disabled');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('location_permission_denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('location_permission_denied_forever');
    }

    // Prefer a last-known position when available: it resolves instantly.
    // Once the fix below (forceLocationManager) gets a first live
    // position, Android caches it, so this path kicks in on every
    // subsequent app open — only the very first request per device/
    // emulator boot needs the slower live path below.
    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) return lastKnown;
    } catch (_) {
      // No last-known position cached yet — fall through to a live
      // request below. Not an error state, just nothing to reuse yet.
    }

    return Geolocator.getCurrentPosition(
      locationSettings: _buildLocationSettings(),
    ).timeout(
      const Duration(seconds: 20),
      onTimeout: () => throw Exception('location_timeout'),
    );
  }
}