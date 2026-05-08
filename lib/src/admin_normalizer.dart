import 'models.dart';
import 'geo_db.dart';

class AdminNormalizer {
  AdminNormalizer(this._geoDb) : _adminList = _geoDb.allAdmins() {
    _buildNameCache();
  }

  final GeoDb _geoDb;
  final List<Admin> _adminList;
  final Map<String, int> _fullLevelMap = <String, int>{};
  final Map<String, int> _directNameMap = <String, int>{};

  static final Map<String, String> _renameDistrictMap = <String, String>{
    '云州区': '大同县',
    '云冈区': '南郊区',
    '光明区': '宝安区',
    '上党区': '长治县',
    '大柴旦行政委员会': '海西蒙古族藏族自治州直辖',
    '冷湖行政委员会': '海西蒙古族藏族自治州直辖',
    '茫崖行政委员会': '海西蒙古族藏族自治州直辖',
    '上饶县': '广信区',
    '色尼区': '那曲县',
    '襄樊': '襄阳',
    '大同县': '云州区',
    '南郊区': '云冈区',
    '宝安区': '光明区',
    '长治县': '上党区',
    '海西蒙古族藏族自治州直辖': '茫崖行政委员会',
    '广信区': '上饶县',
    '那曲县': '色尼区',
    '襄阳': '襄樊',
  };

  void _buildNameCache() {
    final fullNames = <String, List<Admin>>{};
    for (final admin in _adminList) {
      fullNames.putIfAbsent(admin.name, () => <Admin>[]).add(admin);
    }
    for (final entry in fullNames.entries) {
      if (entry.value.length == 1) {
        _directNameMap[entry.key] = entry.value.first.id;
      }
    }

    fullNames.clear();
    for (final admin in _adminList) {
      fullNames.putIfAbsent(admin.shortName, () => <Admin>[]).add(admin);
    }
    for (final entry in fullNames.entries) {
      if (entry.value.length == 1 && !_directNameMap.containsKey(entry.key)) {
        _directNameMap[entry.key] = entry.value.first.id;
      }
    }

    for (final admin in _adminList) {
      final lineage = <Admin>[];
      Admin? cursor = admin;
      while (cursor != null) {
        lineage.add(cursor);
        cursor = _geoDb.getAdmin(cursor.parentId);
      }
      final fullLevel = lineage.reversed.toList(growable: false);
      _fullLevelMap[fullLevel.map((item) => item.name).join()] = admin.id;
      _fullLevelMap[fullLevel.map((item) => item.shortName).join()] = admin.id;
    }
  }

  int doNormalize(String address, {bool useRename = true}) {
    final trimmed = address.trim();
    final direct = _directNameMap[trimmed];
    if (direct != null) {
      return direct;
    }

    String? hintKey;
    var maxScore = double.negativeInfinity;
    for (final candidate in _fullLevelMap.keys) {
      final score = levenshtein(trimmed, candidate);
      if (score > maxScore) {
        hintKey = candidate;
        maxScore = score;
      }
    }

    if (hintKey != null && maxScore > 0.2) {
      return _fullLevelMap[hintKey]!;
    }

    if (useRename) {
      var renamed = trimmed;
      for (final entry in _renameDistrictMap.entries) {
        renamed = renamed.replaceAll(entry.key, entry.value);
      }
      return doNormalize(renamed, useRename: false);
    }
    return -1;
  }

  static double levenshtein(String a, String b) {
    final len1 = a.length;
    final len2 = b.length;
    final dif = List<List<int>>.generate(
      len1 + 1,
      (_) => List<int>.filled(len2 + 1, 0),
    );
    for (var i = 0; i <= len1; i++) {
      dif[i][0] = i;
    }
    for (var j = 0; j <= len2; j++) {
      dif[0][j] = j;
    }
    for (var i = 1; i <= len1; i++) {
      for (var j = 1; j <= len2; j++) {
        final tmp = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        dif[i][j] = _min(
          dif[i - 1][j - 1] + tmp,
          dif[i][j - 1] + 1,
          dif[i - 1][j] + 1,
        );
      }
    }
    return 1 - dif[len1][len2] / (a.length > b.length ? a.length : b.length);
  }

  static int _min(int a, int b, int c) {
    var min = a;
    if (b < min) {
      min = b;
    }
    if (c < min) {
      min = c;
    }
    return min;
  }
}
