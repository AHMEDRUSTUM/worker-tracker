import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/site.dart';
import '../../domain/repositories/sites_repository.dart';

class FirebaseSitesRepository implements SitesRepository {
  final FirebaseFirestore _db;
  FirebaseSitesRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('sites');

  Site _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Site(
      id: d.id,
      name: m['name'] as String? ?? '',
      lat: (m['lat'] as num?)?.toDouble() ?? 0,
      lng: (m['lng'] as num?)?.toDouble() ?? 0,
      radiusMeters: (m['radiusMeters'] as num?)?.toDouble() ?? 100,
    );
  }

  Map<String, dynamic> _to(Site s) => {
        'name': s.name,
        'lat': s.lat,
        'lng': s.lng,
        'radiusMeters': s.radiusMeters,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  @override
  Stream<List<Site>> watchSites() {
    return _col.orderBy('name').snapshots()
      .map((qs) => qs.docs.map(_fromDoc).toList());
  }

  @override
  Future<Site?> getSite(String id) async {
    final d = await _col.doc(id).get();
    if (!d.exists || d.data() == null) return null;
    return _fromDoc(d);
  }

  @override
  Future<void> createSite(Site site) => _col.doc(site.id).set(_to(site));

  @override
  Future<void> updateSite(Site site) => _col.doc(site.id).update(_to(site));

  @override
  Future<void> deleteSite(String id) => _col.doc(id).delete();
}
