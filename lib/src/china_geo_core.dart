import 'dart:async';
import 'dart:collection';

import 'package:s2geometry/s2geometry.dart';

import 'admin_normalizer.dart';
import 'geo_data_loader.dart';
import 'geo_db.dart';
import 'geo_utils.dart';
import 'models.dart';

class ChinaGeoCore {
  ChinaGeoCore._(this._geoDb, this._adminNormalizer)
    : _normalizeNames = _LruCache<String, int?>(_normalizeCacheSize);

  static ChinaGeoCore? _instance;
  static Future<ChinaGeoCore>? _loading;
  static const int _normalizeCacheSize = 256;

  final GeoDb _geoDb;
  final AdminNormalizer _adminNormalizer;
  final _LruCache<String, int?> _normalizeNames;

  static Future<ChinaGeoCore> instance() {
    final current = _instance;
    if (current != null) {
      return Future.value(current);
    }
    return _loading ??= _load();
  }

  static Future<ChinaGeoCore> _load() async {
    final bytes = await loadGeoDbBytes();
    final geoDb = GeoDb.fromBytes(bytes);
    final adminNormalizer = AdminNormalizer(geoDb);
    return _instance = ChinaGeoCore._(geoDb, adminNormalizer);
  }

  Admin? getAdmin(int code) => _geoDb.getAdmin(code);

  List<Admin> allAdminList() => _geoDb.allAdmins();

  List<Admin> getChildren(int code) => _geoDb.getChildren(code);

  Admin? normalizeName(String address) {
    final normalizedAddress = address.trim();
    if (normalizedAddress.isEmpty) {
      return null;
    }
    final key = normalizedAddress;
    final cached = _normalizeNames[key];
    if (_normalizeNames.containsKey(key)) {
      final code = cached;
      if (code == null) {
        return null;
      }
      return getAdmin(code);
    }
    final adminCode = _adminNormalizer.doNormalize(normalizedAddress);
    _normalizeNames[key] = adminCode >= 0 ? adminCode : null;
    return getAdmin(adminCode);
  }

  GeoAdmin resolveGeoAdmin(double lng, double lat) {
    final adminCode = resolveAdminCode(lng, lat);
    if (adminCode <= 0) {
      return GeoAdmin.overseas;
    }
    var admin = getAdmin(adminCode);
    if (admin == null) {
      return GeoAdmin.overseas;
    }
    Admin? province;
    Admin? city;
    Admin? district;
    while (admin != null) {
      switch (admin.level) {
        case DistrictLevel.district:
          district = admin;
          break;
        case DistrictLevel.city:
          city = admin;
          break;
        case DistrictLevel.province:
          province = admin;
          break;
        case DistrictLevel.country:
          break;
      }
      admin = getAdmin(admin.parentId);
    }
    if (province == null && city == null && district == null) {
      return GeoAdmin.overseas;
    }
    final maxDeep = district ?? city ?? province!;
    return GeoAdmin(
      province: province?.name ?? '未知',
      city: city?.name ?? '未知',
      district: district?.name ?? '未知',
      provinceCode: province?.id ?? -1,
      cityCode: city?.id ?? -1,
      districtCode: district?.id ?? -1,
      centerLng: maxDeep.centerLng,
      centerLat: maxDeep.centerLat,
    );
  }

  int resolveAdminCode(double lng, double lat) {
    if (GeoUtils.outOfChina(lng, lat)) {
      return -1;
    }
    final s2LatLng = S2LatLng.fromDegrees(lat, lng);
    final s2Id = S2CellId.fromLatLng(s2LatLng).parentAtLevel(GeoDb.s2Level).id;
    final quick = _geoDb.quickHint(s2Id);
    if (quick != null) {
      return quick;
    }
    for (
      var level = GeoDb.s2QuickCellStartLevel;
      level <= GeoDb.s2QuickCellEndLevel;
      level++
    ) {
      final testS2Id = S2CellId.fromLatLng(s2LatLng).parentAtLevel(level).id;
      final code = _geoDb.quickHint(testS2Id);
      if (code != null) {
        return code;
      }
    }

    Set<BoundaryLine> lines = <BoundaryLine>{};
    var maxRadius = 2000;
    while (lines.isEmpty && maxRadius < 200000) {
      lines = GeoUtils.cellIdsWithCapLevel(
        s2LatLng,
        maxRadius,
        GeoDb.s2Level,
      ).expand((start) => _geoDb.queryLines(start)).toSet();
      maxRadius *= 2;
    }
    if (lines.isEmpty) {
      return -1;
    }

    var minDistance = double.maxFinite;
    var minDistanceLines = <BoundaryLine>[];
    for (final boundaryLine in lines) {
      final start = S2CellId(boundaryLine.start).toLatLng();
      final end = S2CellId(boundaryLine.end).toLatLng();
      final distance = GeoUtils.pointToLineDistance(
        start.lngDegrees,
        start.latDegrees,
        end.lngDegrees,
        end.latDegrees,
        lng,
        lat,
      );
      if (distance > minDistance) {
        continue;
      }
      if (distance < minDistance) {
        minDistance = distance;
        minDistanceLines = <BoundaryLine>[];
      }
      minDistanceLines.add(boundaryLine);
    }

    minDistance = double.maxFinite;
    final minDistanceLinesLevel1 = minDistanceLines;
    minDistanceLines = <BoundaryLine>[];
    for (final boundaryLine in minDistanceLinesLevel1) {
      final start = S2CellId(boundaryLine.start).toLatLng();
      final end = S2CellId(boundaryLine.end).toLatLng();
      final distance = GeoUtils.lineDistance(
        (start.lngDegrees + end.lngDegrees) / 2,
        (start.latDegrees + end.latDegrees) / 2,
        lng,
        lat,
      );
      if (distance > minDistance) {
        continue;
      }
      if (distance < minDistance) {
        minDistance = distance;
        minDistanceLines = <BoundaryLine>[];
      }
      minDistanceLines.add(boundaryLine);
    }

    final inPylons = minDistanceLines
        .where((boundaryLine) {
          return GeoUtils.area(<int>[
                boundaryLine.start,
                boundaryLine.end,
                s2Id,
                boundaryLine.start,
              ]) >=
              0;
        })
        .toList(growable: false);
    if (inPylons.isNotEmpty) {
      return inPylons.first.adminCode;
    }

    if (minDistanceLines.length == 1) {
      final boundaryLine = minDistanceLines.first;
      final start = S2CellId(boundaryLine.start).toLatLng();
      final end = S2CellId(boundaryLine.end).toLatLng();
      final earthDistance = GeoUtils.distanceMeter(
        Location(
          lng: (start.lngDegrees + end.lngDegrees) / 2,
          lat: (start.latDegrees + end.latDegrees) / 2,
        ),
        Location(lng: lng, lat: lat),
      );
      if (earthDistance < 15000) {
        return boundaryLine.adminCode;
      }
    }
    return -1;
  }
}

class _LruCache<K, V> {
  _LruCache(this._capacity);

  final int _capacity;
  final LinkedHashMap<K, V> _cache = LinkedHashMap<K, V>();

  bool containsKey(K key) => _cache.containsKey(key);

  V? operator [](K key) {
    if (!_cache.containsKey(key)) {
      return null;
    }
    final value = _cache.remove(key);
    _cache[key] = value as V;
    return value;
  }

  void operator []=(K key, V value) {
    _cache.remove(key);
    _cache[key] = value;
    if (_cache.length > _capacity) {
      _cache.remove(_cache.keys.first);
    }
  }
}
