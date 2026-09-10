import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors a single document inside the `services` Firestore collection.
///
/// Field names match the data structure agreed on for the project
/// (see the Firestore data-structure diagram): serviceName, categoryId,
/// status, createdBy, latitude/longitude, geohash, lastUpdated.
class ServiceModel {
  final String id;
  final String serviceName;
  final String categoryId;
  final String status; // 'Working' | 'Not Working' | 'Crowded'
  final String createdBy;
  final double latitude;
  final double longitude;
  final DateTime? lastUpdated;
  // Community-trust state set by an admin (see Chapter 3.3 Report
  // Validation in the project report): 'pending' (never reviewed,
  // still visible to everyone), 'approved' (visible, shown with a
  // verified badge), or 'rejected' (hidden from regular users —
  // still visible, clearly marked, in the admin view only).
  final String approvalStatus;
  // Only meaningful for the 'danger' category — how large a circle to
  // draw around the point on the map. Null for every other category
  // (they're rendered as plain point markers, no zone).
  final double? radiusMeters;

  ServiceModel({
    required this.id,
    required this.serviceName,
    required this.categoryId,
    required this.status,
    required this.createdBy,
    required this.latitude,
    required this.longitude,
    this.lastUpdated,
    this.approvalStatus = 'pending',
    this.radiusMeters,
  });

  bool get isApproved => approvalStatus == 'approved';
  bool get isRejected => approvalStatus == 'rejected';
  bool get isPending => approvalStatus == 'pending';

  factory ServiceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ServiceModel(
      id: doc.id,
      serviceName: data['serviceName'] ?? '',
      categoryId: data['categoryId'] ?? '',
      status: data['status'] ?? 'Unknown',
      createdBy: data['createdBy'] ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate(),
      approvalStatus: data['approvalStatus'] as String? ?? 'pending',
      radiusMeters: (data['radiusMeters'] as num?)?.toDouble(),
    );
  }

  // Two ServiceModel instances represent "the same service" whenever
  // their Firestore document id matches, even if they came from
  // different snapshots (and are therefore different Dart objects).
  // Without this, widgets that compare by value — like
  // DropdownButtonFormField matching its current value against its
  // items — fail to find a match and throw.
  @override
  bool operator ==(Object other) => other is ServiceModel && other.id == id;

  @override
  int get hashCode => id.hashCode;

  // ── Local (Hive) cache serialization ──────────────────────────
  // Separate from fromFirestore/DocumentSnapshot on purpose: the cache
  // has no concept of a Firestore document, just plain values that Hive
  // can store natively without needing a generated TypeAdapter.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'serviceName': serviceName,
      'categoryId': categoryId,
      'status': status,
      'createdBy': createdBy,
      'latitude': latitude,
      'longitude': longitude,
      'lastUpdated': lastUpdated?.millisecondsSinceEpoch,
      'approvalStatus': approvalStatus,
      'radiusMeters': radiusMeters,
    };
  }

  factory ServiceModel.fromMap(Map<dynamic, dynamic> map) {
    return ServiceModel(
      id: map['id'] as String,
      serviceName: map['serviceName'] as String,
      categoryId: map['categoryId'] as String,
      status: map['status'] as String,
      createdBy: map['createdBy'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      lastUpdated: map['lastUpdated'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(map['lastUpdated'] as int),
      approvalStatus: map['approvalStatus'] as String? ?? 'pending',
      radiusMeters: (map['radiusMeters'] as num?)?.toDouble(),
    );
  }
}
