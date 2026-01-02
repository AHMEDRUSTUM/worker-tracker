import 'dart:async';
import '../../../domain/entities/site.dart';
import '../../../domain/repositories/sites_repository.dart';
import 'id_gen.dart';

class InMemorySitesRepository implements SitesRepository {
  final _sites = <String, Site>{};
  final _ctrl = StreamController<List<Site>>.broadcast();

  InMemorySitesRepository() {
    final s1 = Site(
      id: 'site-1',
      name: 'الموقع الرئيسي',
      lat: 33.510,
      lng: 36.280,
      radiusMeters: 150,
    );
    final s2 = Site(
      id: 'site-2',
      name: 'مستودع الشمال',
      lat: 33.520,
      lng: 36.290,
      radiusMeters: 120,
    );
    _sites[s1.id] = s1;
    _sites[s2.id] = s2;
    _emit();
  }

  void _emit() {
    _ctrl.add(_sites.values.toList(growable: false));
  }

  @override
  Stream<List<Site>> watchSites() async* {
    // لقطة أولية
    yield _sites.values.toList(growable: false);
    // ثم البث
    yield* _ctrl.stream;
  }

  @override
  Future<Site?> getSite(String id) async => _sites[id];

  @override
  Future<String> createSite(Site site) async {
    final id = (site.id.isEmpty) ? IdGen.make('site') : site.id;
    _sites[id] = Site(
      id: id,
      name: site.name,
      lat: site.lat,
      lng: site.lng,
      radiusMeters: site.radiusMeters,
    );
    _emit();
    return id;
  }

  @override
  Future<void> updateSite(Site site) async {
    if (!_sites.containsKey(site.id)) return;
    _sites[site.id] = site;
    _emit();
  }

  @override
  Future<void> deleteSite(String id) async {
    _sites.remove(id);
    _emit();
  }
}
