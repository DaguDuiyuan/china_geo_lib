import 'dart:typed_data';

class Leb128Reader {
  Leb128Reader(this._bytes);

  final Uint8List _bytes;
  int offset = 0;

  int readUnsigned() {
    var result = 0;
    var count = 0;
    while (true) {
      final cur = _bytes[offset++];
      result |= (cur & 0x7f) << (count * 7);
      count++;
      if ((cur & 0x80) == 0) {
        return result;
      }
      if (count >= 5) {
        throw StateError('invalid LEB128 sequence');
      }
    }
  }
}
