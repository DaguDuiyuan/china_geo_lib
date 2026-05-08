import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const String _assetZipPath = 'packages/china_geo_lib/assets/geo-vj00.bin.zip';
const String _cacheFileName = 'china_geo_lib_geo_vj00_v1.bin';

Future<Uint8List> loadGeoDbBytesImpl() async {
  final file = await _resolveCacheFile();
  if (await file.exists()) {
    return file.readAsBytes();
  }

  final data = await rootBundle.load(_assetZipPath);
  final archive = ZipDecoder().decodeBytes(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  final assetFile = archive.findFile('geo-vj00.bin');
  if (assetFile == null) {
    throw StateError('geo-vj00.bin not found in asset zip');
  }

  final bytes = Uint8List.fromList(assetFile.content as List<int>);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes, flush: false);
  return bytes;
}

Future<File> _resolveCacheFile() async {
  final directory = await getApplicationSupportDirectory();
  return File('${directory.path}/$_cacheFileName');
}
