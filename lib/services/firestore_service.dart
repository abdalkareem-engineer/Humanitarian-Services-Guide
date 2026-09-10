import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/service_model.dart';
import 'local_cache_service.dart';

/// All direct Firestore reads/writes for the `services` collection live
/// here, kept separate from the UI so the data layer can change (e.g.
/// switch to paginated or radius-based queries later) without touching
/// any screen.
class FirestoreService {
  final _servicesRef = FirebaseFirestore.instance.collection('services');
  final _cacheService = LocalCacheService();

  /// Real-time stream of all services. Screens listen to this via
  /// StreamBuilder so any crowdsourced update (new service, status
  /// change) appears instantly for every connected user.
  Stream<List<ServiceModel>> getServicesStream() {
    return _servicesRef.snapshots().map(
      (snapshot) =>
          snapshot.docs.map((doc) => ServiceModel.fromFirestore(doc)).toList(),
    );
  }

  /// Same as [getServicesStream], but implements a
  /// "stale-while-revalidate" pattern for offline support:
  ///
  /// 1. Immediately emits whatever was cached locally on the previous
  ///    successful load (if any) — so the map/list has *something* to
  ///    show the instant the screen opens, even with no connection.
  /// 2. Then subscribes to the live Firestore stream. Every time fresh
  ///    data arrives, it's emitted to the UI *and* saved back to the
  ///    cache, so the next cold start has up-to-date data to show
  ///    immediately too.
  ///
  /// If there is no connection at all, step 2 simply never emits — the
  /// cached data from step 1 just stays on screen, which is exactly
  /// the offline behavior we want.
  Stream<List<ServiceModel>> getServicesStreamWithCache() async* {
    final cached = _cacheService.getCachedServices();
    if (cached.isNotEmpty) yield cached;

    await for (final services in getServicesStream()) {
      unawaited(_cacheService.cacheServices(services));
      yield services;
    }
  }

  /// Creates a new service document. `createdBy` should be the current
  /// user's uid, so reports can later be traced back to a contributor
  /// for the trust/verification mechanism described in the report.
  ///
  /// `approvalStatus` defaults to 'pending' for a regular user's
  /// submission, but the caller passes 'approved' when the submitter
  /// is themself an admin — there's no point making an admin's own
  /// addition wait for a review that only an admin could perform anyway.
  Future<void> addService({
    required String serviceName,
    required String categoryId,
    required String status,
    required String createdBy,
    required double latitude,
    required double longitude,
    double? radiusMeters,
    String approvalStatus = 'pending',
  }) async {
    await _servicesRef.add({
      'serviceName': serviceName,
      'categoryId': categoryId,
      'status': status,
      'createdBy': createdBy,
      'latitude': latitude,
      'longitude': longitude,
      'lastUpdated': FieldValue.serverTimestamp(),
      'approvalStatus': approvalStatus,
      'radiusMeters': ?radiusMeters,
    });
  }

  /// Admin-only: sets a service's review state to 'pending', 'approved',
  /// or 'rejected'. Enforced server-side by Firestore Security Rules,
  /// not just by hiding the buttons in the UI.
  Future<void> setApprovalStatus(
    String serviceId,
    String approvalStatus,
  ) async {
    await _servicesRef.doc(serviceId).update({
      'approvalStatus': approvalStatus,
    });
  }

  /// Admin-only: permanently removes a service. Also enforced by
  /// Security Rules — a non-admin, non-owner call to this is rejected
  /// server-side even if the UI somehow allowed it.
  Future<void> deleteService(String serviceId) async {
    await _servicesRef.doc(serviceId).delete();
  }

  /// Live updates for a single service document — used by the map's
  /// detail popup so that if an admin approves/rejects/removes a
  /// service while its card happens to be open, the card reflects the
  /// change immediately instead of showing stale buttons.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchService(
    String serviceId,
  ) {
    return _servicesRef.doc(serviceId).snapshots();
  }

  /// Submits a report against an existing service — a status update,
  /// wrong-location flag, or "does not exist" flag. Reports are stored
  /// as their own subcollection document (never overwriting the
  /// service itself), so several independent reports can accumulate
  /// as corroborating signals per the trust-mechanism design.
  Future<void> submitReport({
    required String serviceId,
    required String reportType,
    required String description,
    required String reportedBy,
  }) async {
    await _servicesRef.doc(serviceId).collection('reports').add({
      'reportType': reportType,
      'description': description,
      'reportedBy': reportedBy,
      'reportDate': FieldValue.serverTimestamp(),
    });
  }
}
