import 'dart:convert';
import 'dart:typed_data';

import 'leb128.dart';
import 'models.dart';

class GeoDb {
  GeoDb._internal({
    required ByteData data,
    required this.boundaryOffset,
    required this.hashItemSize,
    required Map<int, Admin> adminMap,
    required Map<int, List<Admin>> childrenMap,
    required Map<int, int> quickCache,
    required List<Admin> allAdmins,
  }) : _data = data,
       _adminMap = adminMap,
       _childrenMap = childrenMap,
       _quickCache = quickCache,
       _allAdmins = allAdmins;

  static const int s2Level = 12;
  static const int s2QuickCellStartLevel = 8;
  static const int s2QuickCellEndLevel = 10;
  static const int magic = 0x67656f2d766a3030;
  static const int itemSize = 20;

  final ByteData _data;
  final int boundaryOffset;
  final int hashItemSize;
  final Map<int, Admin> _adminMap;
  final Map<int, List<Admin>> _childrenMap;
  final Map<int, int> _quickCache;
  final List<Admin> _allAdmins;

  factory GeoDb.fromBytes(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final headerMagic = data.getUint64(0, Endian.big);
    if (headerMagic != magic) {
      throw StateError('invalid geo db binary');
    }
    final boundaryOffset = data.getUint32(8, Endian.big);
    final hashItemSize = data.getUint32(12, Endian.big);
    final reader = Leb128Reader(bytes)..offset = 16;

    final admins = _readAdmins(bytes, data, reader);
    final childrenMap = <int, List<Admin>>{};
    for (final admin in admins.values) {
      childrenMap.putIfAbsent(admin.parentId, () => <Admin>[]).add(admin);
    }
    for (final entry in childrenMap.entries) {
      entry.value.sort();
      childrenMap[entry.key] = List<Admin>.unmodifiable(entry.value);
    }

    final quickCache = _readQuickCache(data, reader);
    final allAdmins = admins.values.toList()..sort();
    return GeoDb._internal(
      data: data,
      boundaryOffset: boundaryOffset,
      hashItemSize: hashItemSize,
      adminMap: admins,
      childrenMap: childrenMap,
      quickCache: quickCache,
      allAdmins: List<Admin>.unmodifiable(allAdmins),
    );
  }

  Admin? getAdmin(int code) => _adminMap[code];

  List<Admin> getChildren(int code) => _childrenMap[code] ?? const <Admin>[];

  List<Admin> allAdmins() => _allAdmins;

  int? quickHint(int s2Id) => _quickCache[s2Id];

  List<BoundaryLine> queryLines(int point) {
    final result = <BoundaryLine>[];
    final startIndex = linePointHash(point) % hashItemSize;
    for (var i = 0; i < hashItemSize; i++) {
      final index = (startIndex + i) % hashItemSize;
      final offset = boundaryOffset + index * itemSize;
      final start = _data.getInt64(offset, Endian.big);
      if (start == 0) {
        return result;
      }
      if (start != point) {
        continue;
      }
      final end = _data.getInt64(offset + 8, Endian.big);
      final adminCode = _data.getInt32(offset + 16, Endian.big);
      result.add(BoundaryLine(adminCode: adminCode, start: start, end: end));
    }
    return result;
  }

  static int linePointHash(int startPointS2) => (startPointS2 ^ magic).abs();

  static Map<int, Admin> _readAdmins(
    Uint8List bytes,
    ByteData data,
    Leb128Reader reader,
  ) {
    final size = reader.readUnsigned();
    final map = <int, Admin>{};
    for (var i = 0; i < size; i++) {
      final id = reader.readUnsigned();
      final parentId = reader.readUnsigned();
      final name = _readString(bytes, reader);
      final shortName = _readString(bytes, reader);
      final centerLng = data.getFloat32(reader.offset, Endian.big);
      reader.offset += 4;
      final centerLat = data.getFloat32(reader.offset, Endian.big);
      reader.offset += 4;
      final levelIndex = bytes[reader.offset++];
      map[id] = Admin(
        id: id,
        parentId: parentId,
        name: name,
        shortName: shortName,
        centerLng: centerLng,
        centerLat: centerLat,
        level: DistrictLevel.values[levelIndex],
      );
    }
    return map;
  }

  static Map<int, int> _readQuickCache(ByteData data, Leb128Reader reader) {
    final size = reader.readUnsigned();
    final cache = <int, int>{};
    for (var i = 0; i < size; i++) {
      final cellId = data.getInt64(reader.offset, Endian.big);
      reader.offset += 8;
      final adminCode = data.getInt32(reader.offset, Endian.big);
      reader.offset += 4;
      cache[cellId] = adminCode;
    }
    return cache;
  }

  static String _readString(Uint8List bytes, Leb128Reader reader) {
    final len = reader.readUnsigned();
    if (len == 0) {
      return '';
    }
    final slice = Uint8List.sublistView(
      bytes,
      reader.offset,
      reader.offset + len,
    );
    reader.offset += len;
    return utf8.decode(slice);
  }
}
