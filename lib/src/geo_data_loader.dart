import 'dart:typed_data';

import 'geo_data_loader_stub.dart'
    if (dart.library.io) 'geo_data_loader_io.dart';

Future<Uint8List> loadGeoDbBytes() => loadGeoDbBytesImpl();
