import 'src/china_geo_core.dart';
import 'src/models.dart';

class ChinaGeoLib {
  static Future<ChinaGeoCore> get _core => ChinaGeoCore.instance();

  Future<Admin?> getAdmin(int code) async => (await _core).getAdmin(code);

  Future<List<Admin>> allAdminList() async => (await _core).allAdminList();

  Future<List<Admin>> getChildren(int code) async =>
      (await _core).getChildren(code);

  Future<Admin?> normalizeName(String address) async =>
      (await _core).normalizeName(address);

  Future<GeoAdmin> resolveGeoAdmin(double lng, double lat) async =>
      (await _core).resolveGeoAdmin(lng, lat);

  Future<int> resolveAdminCode(double lng, double lat) async =>
      (await _core).resolveAdminCode(lng, lat);
}
