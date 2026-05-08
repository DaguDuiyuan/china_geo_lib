String bytesToHex(List<int> bytes) {
  const digits = '0123456789abcdef';
  final buffer = StringBuffer();
  for (final b in bytes) {
    buffer.write(digits[(b >> 4) & 0x0f]);
    buffer.write(digits[b & 0x0f]);
  }
  return buffer.toString();
}
