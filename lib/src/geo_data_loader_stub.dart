import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

Future<Uint8List> loadGeoDbBytesImpl() async {
  final data = await rootBundle.load(
    'packages/china_geo_lib/assets/geo-vj00.bin.zip',
  );
  final archive = ZipDecoder().decodeBytes(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  final file = archive.findFile('geo-vj00.bin');
  if (file == null) {
    throw StateError('geo-vj00.bin not found in asset zip');
  }
  return Uint8List.fromList(file.content as List<int>);
}
