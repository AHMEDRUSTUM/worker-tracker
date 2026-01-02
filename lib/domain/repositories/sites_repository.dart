import '../entities/site.dart';

abstract class SitesRepository {
  Stream<List<Site>> watchSites();
  Future<Site?> getSite(String id);
  Future<void> createSite(Site site);
  Future<void> updateSite(Site site);
  Future<void> deleteSite(String id);
}
