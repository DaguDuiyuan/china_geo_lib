enum DistrictLevel {
  country('国家'),
  province('省,自治区'),
  city('地级市'),
  district('区,县,县级市');

  const DistrictLevel(this.desc);
  final String desc;
}

class Admin implements Comparable<Admin> {
  const Admin({
    required this.id,
    required this.parentId,
    required this.name,
    required this.shortName,
    required this.centerLng,
    required this.centerLat,
    required this.level,
  });

  final int id;
  final int parentId;
  final String name;
  final String shortName;
  final double centerLng;
  final double centerLat;
  final DistrictLevel level;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'parentId': parentId,
    'name': name,
    'shortName': shortName,
    'centerLng': centerLng,
    'centerLat': centerLat,
    'level': level.name,
  };

  @override
  int compareTo(Admin other) => id.compareTo(other.id);
}

class GeoAdmin {
  const GeoAdmin({
    required this.province,
    required this.city,
    required this.district,
    required this.provinceCode,
    required this.cityCode,
    required this.districtCode,
    required this.centerLng,
    required this.centerLat,
  });

  final String province;
  final String city;
  final String district;
  final int provinceCode;
  final int cityCode;
  final int districtCode;
  final double centerLng;
  final double centerLat;

  static const GeoAdmin overseas = GeoAdmin(
    province: '海外',
    city: '海外',
    district: '海外',
    provinceCode: -1,
    cityCode: -1,
    districtCode: -1,
    centerLng: 0,
    centerLat: 0,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'province': province,
    'city': city,
    'district': district,
    'provinceCode': provinceCode,
    'cityCode': cityCode,
    'districtCode': districtCode,
    'centerLng': centerLng,
    'centerLat': centerLat,
  };
}

class BoundaryLine {
  const BoundaryLine({
    required this.adminCode,
    required this.start,
    required this.end,
  });

  final int adminCode;
  final int start;
  final int end;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is BoundaryLine &&
        other.adminCode == adminCode &&
        other.start == start &&
        other.end == end;
  }

  @override
  int get hashCode => Object.hash(adminCode, start, end);
}

class Location {
  const Location({required this.lng, required this.lat});

  final double lng;
  final double lat;
}
