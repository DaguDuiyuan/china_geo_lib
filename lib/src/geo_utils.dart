import 'dart:math' as math;

import 'package:s2geometry/s2geometry.dart';

import 'hex.dart';
import 'models.dart';

class GeoUtils {
  static const double earthRadius = 6378137.0;

  static final Map<int, double> _capHeightMap = <int, double>{
    for (final radiusKm in <int>[2, 4, 8, 16, 32, 64, 128, 256])
      radiusKm * 1000: _capHeight(radiusKm * 1000.0),
  };

  static String toHexString(List<int> bytes) => bytesToHex(bytes);

  static double earthMetersToRadians(double meters) =>
      (2 * math.pi) * (meters / 40075017);

  static double getCapHeight(int radius) =>
      _capHeightMap[radius] ?? _capHeight(radius.toDouble());

  static double _capHeight(double radius) {
    final rad = earthMetersToRadians(radius);
    return rad * rad * 2;
  }

  static List<int> cellIdsWithCapLevel(
    S2LatLng latLng,
    int radius,
    int desiredLevel,
  ) {
    final cap = S2Cap.fromAxisHeight(latLng.toPoint(), getCapHeight(radius));
    final coverer = S2RegionCoverer(
      minLevel: desiredLevel,
      maxLevel: desiredLevel,
    );
    final covering = <S2CellId>[];
    coverer.getCoveringList(cap, covering);
    return covering
        .expand((cellId) {
          final cellLevel = cellId.level;
          if (cellLevel == desiredLevel) {
            return <int>[cellId.id];
          }
          return childrenCellIds(
            cellId,
            cellLevel,
            desiredLevel,
          ).map((item) => item.id);
        })
        .toList(growable: false);
  }

  static List<S2CellId> childrenCellIds(
    S2CellId cellId,
    int currentLevel,
    int desiredLevel,
  ) {
    if (currentLevel >= desiredLevel) {
      return <S2CellId>[cellId];
    }
    final list = <S2CellId>[];
    var child = cellId.childBegin;
    final end = cellId.childEnd;
    while (child != end) {
      list.addAll(childrenCellIds(child, currentLevel + 1, desiredLevel));
      child = child.next;
    }
    return list;
  }

  static double lineDistance(double x1, double y1, double x2, double y2) {
    return math.sqrt((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2));
  }

  static bool outOfChina(double lng, double lat) {
    return lng < 72.004 || lng > 137.8347 || lat < 0.8293 || lat > 55.8271;
  }

  static double pointToLineDistance(
    double x1,
    double y1,
    double x2,
    double y2,
    double x0,
    double y0,
  ) {
    final a = lineDistance(x1, y1, x2, y2);
    final b = lineDistance(x1, y1, x0, y0);
    final c = lineDistance(x2, y2, x0, y0);
    if (c <= 0.000001 || b <= 0.000001) {
      return 0;
    }
    if (a <= 0.000001) {
      return b;
    }
    if (c * c >= a * a + b * b) {
      return b;
    }
    if (b * b >= a * a + c * c) {
      return c;
    }
    final p = (a + b + c) / 2;
    final s = math.sqrt(p * (p - a) * (p - b) * (p - c));
    return 2 * s / a;
  }

  static double distanceMeter(Location a, Location b) {
    final f = _rad((a.lat + b.lat) / 2);
    final g = _rad((a.lat - b.lat) / 2);
    final l = _rad((a.lng - b.lng) / 2);
    if (g == 0 && l == 0) {
      return 0;
    }

    var sg = math.sin(g);
    var sl = math.sin(l);
    var sf = math.sin(f);
    final fl = 1 / 298.257;

    sg *= sg;
    sl *= sl;
    sf *= sf;
    final s = sg * (1 - sl) + (1 - sf) * sl;
    final c = (1 - sg) * (1 - sl) + sf * sl;
    final w = math.atan(math.sqrt(s / c));
    final r = math.sqrt(s * c) / w;
    final d = 2 * w * earthRadius;
    final h1 = (3 * r - 1) / 2 / c;
    final h2 = (3 * r + 1) / 2 / s;
    final dis = d * (1 + fl * (h1 * sf * (1 - sg) - h2 * (1 - sf) * sg));
    return double.parse(dis.toStringAsFixed(2));
  }

  static double distanceMeterToCell(Location location, int s2CellId) {
    final latLng = S2CellId(s2CellId).toLatLng();
    return distanceMeter(
      location,
      Location(lng: latLng.lngDegrees, lat: latLng.latDegrees),
    );
  }

  static double area(List<int> pylon) {
    var result = 0.0;
    for (var i = 0; i < pylon.length - 1; i++) {
      final p1 = S2CellId(pylon[i]).toLatLng();
      final p2 = S2CellId(pylon[i + 1]).toLatLng();
      result += p1.lngDegrees * p2.latDegrees;
      result -= p2.lngDegrees * p1.latDegrees;
    }
    return result / 2;
  }

  static double _rad(double value) => value * math.pi / 180.0;
}
