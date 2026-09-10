import 'package:hive_flutter/hive_flutter.dart';
import '../models/service_model.dart';

/// Thin wrapper around a Hive box that stores the last-known list of
/// services on disk. Used to implement a "stale-while-revalidate"
/// pattern: the UI can show this cached list instantly on launch,
/// before Firestore's live stream has had a chance to respond over
/// the network — critical on the slow/unreliable connections this app
/// is designed for.
class LocalCacheService {
  static const _boxName = 'servicesCache';
  static const _servicesKey = 'services';

  /// Must be called once, before any get/cache calls — see main.dart.
  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_boxName);
  }

  Box get _box => Hive.box(_boxName);

  List<ServiceModel> getCachedServices() {
    final raw = _box.get(_servicesKey) as List?;
    if (raw == null) return [];
    return raw
        .cast<Map>()
        .map((map) => ServiceModel.fromMap(Map<dynamic, dynamic>.from(map)))
        .toList();
  }

  Future<void> cacheServices(List<ServiceModel> services) async {
    await _box.put(_servicesKey, services.map((s) => s.toMap()).toList());
  }
}